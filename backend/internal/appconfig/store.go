package appconfig

import (
	"context"
	"encoding/json"
	"errors"
	"sync"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"bappaapp.com/backend/internal/audit"
	"bappaapp.com/backend/internal/platform/database"
)

var ErrNotFound = errors.New("not found")

// Store reads and writes config documents. Published documents are cached in
// memory for a short time because every app launch reads them.
type Store struct {
	db  *pgxpool.Pool
	ttl time.Duration

	mu    sync.Mutex
	cache map[string]cached
}

type cached struct {
	docs []Document
	at   time.Time
}

func NewStore(db *pgxpool.Pool, cacheTTL time.Duration) *Store {
	return &Store{db: db, ttl: cacheTTL, cache: map[string]cached{}}
}

const docCols = `id, key, variant, version, scope, body, status, created_at, coalesce(created_by::text, '')`

func scanDoc(row pgx.Row) (Document, error) {
	var d Document
	var scope, body []byte
	if err := row.Scan(&d.ID, &d.Key, &d.Variant, &d.Version, &scope, &body, &d.Status, &d.CreatedAt, &d.CreatedBy); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return d, ErrNotFound
		}
		return d, err
	}
	d.Body = body
	return d, json.Unmarshal(scope, &d.Scope)
}

func (s *Store) queryDocs(ctx context.Context, sql string, args ...any) ([]Document, error) {
	rows, err := s.db.Query(ctx, sql, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Document{}
	for rows.Next() {
		d, err := scanDoc(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, d)
	}
	return out, rows.Err()
}

// Published returns the published variants of key.
func (s *Store) Published(ctx context.Context, key string) ([]Document, error) {
	s.mu.Lock()
	c, ok := s.cache[key]
	s.mu.Unlock()
	if ok && time.Since(c.at) < s.ttl {
		return c.docs, nil
	}
	docs, err := s.queryDocs(ctx, `SELECT `+docCols+` FROM config_documents WHERE key = $1 AND status = 'published'`, key)
	if err != nil {
		return nil, err
	}
	s.mu.Lock()
	s.cache[key] = cached{docs: docs, at: time.Now()}
	s.mu.Unlock()
	return docs, nil
}

// Resolve returns the published variant of key that applies to rc.
func (s *Store) Resolve(ctx context.Context, key string, rc RequestContext) (Document, bool, error) {
	docs, err := s.Published(ctx, key)
	if err != nil {
		return Document{}, false, err
	}
	d, ok := Resolve(docs, rc)
	return d, ok, nil
}

// CheckPublished validates every published document and returns the problems
// found, so a bad seed or a hand-edited row shows up at startup.
func (s *Store) CheckPublished(ctx context.Context) ([]string, error) {
	docs, err := s.queryDocs(ctx, `SELECT `+docCols+` FROM config_documents WHERE status = 'published' ORDER BY key, variant`)
	if err != nil {
		return nil, err
	}
	var problems []string
	for _, d := range docs {
		if err := ValidateDocument(d.Key, d.Body); err != nil {
			problems = append(problems, docRef(d.Key, d.Variant, d.Version)+": "+err.Error())
		}
	}
	return problems, nil
}

func (s *Store) invalidate(key string) {
	s.mu.Lock()
	delete(s.cache, key)
	s.mu.Unlock()
}

type Summary struct {
	Key              string    `json:"key"`
	Variant          string    `json:"variant"`
	LatestVersion    int       `json:"latest_version"`
	PublishedVersion *int      `json:"published_version"`
	UpdatedAt        time.Time `json:"updated_at"`
}

func (s *Store) Summaries(ctx context.Context) ([]Summary, error) {
	rows, err := s.db.Query(ctx, `SELECT key, variant, max(version),
		max(version) FILTER (WHERE status = 'published'), max(created_at)
		FROM config_documents GROUP BY key, variant ORDER BY key, variant`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Summary{}
	for rows.Next() {
		var sm Summary
		if err := rows.Scan(&sm.Key, &sm.Variant, &sm.LatestVersion, &sm.PublishedVersion, &sm.UpdatedAt); err != nil {
			return nil, err
		}
		out = append(out, sm)
	}
	return out, rows.Err()
}

// Versions lists every version of a variant, newest first.
func (s *Store) Versions(ctx context.Context, key, variant string) ([]Document, error) {
	return s.queryDocs(ctx, `SELECT `+docCols+` FROM config_documents
		WHERE key = $1 AND variant = $2 ORDER BY version DESC`, key, variant)
}

// CreateDraft saves a new draft version of a variant.
func (s *Store) CreateDraft(ctx context.Context, key, variant string, scope Scope, body json.RawMessage, actor string) (Document, error) {
	scopeJSON, err := json.Marshal(scope)
	if err != nil {
		return Document{}, err
	}
	var doc Document
	err = database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		if _, err := tx.Exec(ctx, `SELECT pg_advisory_xact_lock(hashtext($1))`, key+"/"+variant); err != nil {
			return err
		}
		var err error
		doc, err = scanDoc(tx.QueryRow(ctx, `INSERT INTO config_documents (key, variant, version, scope, body, created_by)
			SELECT $1, $2, coalesce(max(version), 0) + 1, $3, $4, $5
			FROM config_documents WHERE key = $1 AND variant = $2
			RETURNING `+docCols, key, variant, scopeJSON, []byte(body), actor))
		if err != nil {
			return err
		}
		return audit.Log(ctx, tx, actor, "config.draft", "config_document", docRef(key, variant, doc.Version), nil)
	})
	return doc, err
}

// Publish makes version the live one for its variant and archives the
// previous live version. Publishing an older version is a rollback.
func (s *Store) Publish(ctx context.Context, key, variant string, version int, actor string) error {
	err := database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		if _, err := tx.Exec(ctx, `SELECT pg_advisory_xact_lock(hashtext($1))`, key+"/"+variant); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `UPDATE config_documents SET status = 'archived'
			WHERE key = $1 AND variant = $2 AND status = 'published'`, key, variant); err != nil {
			return err
		}
		tag, err := tx.Exec(ctx, `UPDATE config_documents SET status = 'published', published_at = now()
			WHERE key = $1 AND variant = $2 AND version = $3`, key, variant, version)
		if err != nil {
			return err
		}
		if tag.RowsAffected() == 0 {
			return ErrNotFound
		}
		return audit.Log(ctx, tx, actor, "config.publish", "config_document", docRef(key, variant, version), nil)
	})
	if err == nil {
		s.invalidate(key)
	}
	return err
}

// Unpublish takes a variant off the air, for example to end a campaign early.
func (s *Store) Unpublish(ctx context.Context, key, variant, actor string) error {
	err := database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		tag, err := tx.Exec(ctx, `UPDATE config_documents SET status = 'archived'
			WHERE key = $1 AND variant = $2 AND status = 'published'`, key, variant)
		if err != nil {
			return err
		}
		if tag.RowsAffected() == 0 {
			return ErrNotFound
		}
		return audit.Log(ctx, tx, actor, "config.unpublish", "config_document", key+"/"+variant, nil)
	})
	if err == nil {
		s.invalidate(key)
	}
	return err
}

func docRef(key, variant string, version int) string {
	return key + "/" + variant + "@" + itoa(version)
}
