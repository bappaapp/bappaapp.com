// Package biodata stores marriage biodatas (M4). A biodata is private to the
// user who made it (FR-4.6): every query is scoped to its owner, and another
// user's biodata looks the same as one that does not exist.
package biodata

import (
	"context"
	"encoding/json"
	"errors"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// MaxPerUser limits how many biodatas one account keeps.
const MaxPerUser = 20

var (
	ErrNotFound = errors.New("not found")
	ErrLimit    = errors.New("biodata limit reached")
)

type Biodata struct {
	ID         string         `json:"id"`
	FieldSet   string         `json:"field_set"`
	Template   string         `json:"template"`
	Header     string         `json:"header"`
	Lang       string         `json:"lang"`
	SecondLang string         `json:"second_lang,omitempty"`
	Data       map[string]any `json:"data"`
	// Status is "draft" while details are being filled in, and "ready" once
	// the user has finished and chosen a design.
	Status    string    `json:"status"`
	HasPhoto  bool      `json:"has_photo"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

// Input is what the app sends to create or update a biodata.
type Input struct {
	FieldSet   string         `json:"field_set"`
	Template   string         `json:"template"`
	Header     string         `json:"header"`
	Lang       string         `json:"lang"`
	SecondLang string         `json:"second_lang"`
	Data       map[string]any `json:"data"`
	// Status is "draft" or "ready"; empty means ready, as older apps send.
	Status string `json:"status"`
}

const (
	StatusDraft = "draft"
	StatusReady = "ready"
)

type Store struct{ db *pgxpool.Pool }

func NewStore(db *pgxpool.Pool) *Store { return &Store{db: db} }

const cols = `b.id::text, b.field_set, b.template_key, b.header, b.lang, coalesce(b.second_lang, ''), b.data, b.status,
	EXISTS (SELECT 1 FROM biodata_photos p WHERE p.biodata_id = b.id), b.created_at, b.updated_at`

func scan(row pgx.Row) (Biodata, error) {
	var b Biodata
	var data []byte
	err := row.Scan(&b.ID, &b.FieldSet, &b.Template, &b.Header, &b.Lang, &b.SecondLang, &data, &b.Status, &b.HasPhoto, &b.CreatedAt, &b.UpdatedAt)
	if errors.Is(err, pgx.ErrNoRows) {
		return b, ErrNotFound
	} else if err != nil {
		return b, err
	}
	return b, json.Unmarshal(data, &b.Data)
}

func nullable(s string) any {
	if s == "" {
		return nil
	}
	return s
}

func (s *Store) List(ctx context.Context, userID string) ([]Biodata, error) {
	rows, err := s.db.Query(ctx, `SELECT `+cols+` FROM biodatas b WHERE b.user_id = $1 ORDER BY b.updated_at DESC`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Biodata{}
	for rows.Next() {
		b, err := scan(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, b)
	}
	return out, rows.Err()
}

func (s *Store) Get(ctx context.Context, userID, id string) (Biodata, error) {
	return scan(s.db.QueryRow(ctx, `SELECT `+cols+` FROM biodatas b WHERE b.id = $1 AND b.user_id = $2`, id, userID))
}

// Create inserts a biodata unless the user already has MaxPerUser.
func (s *Store) Create(ctx context.Context, userID string, in Input) (Biodata, error) {
	data, err := json.Marshal(in.Data)
	if err != nil {
		return Biodata{}, err
	}
	var id string
	err = s.db.QueryRow(ctx, `INSERT INTO biodatas (user_id, field_set, template_key, header, lang, second_lang, data, status)
		SELECT $1, $2, $3, $4, $5, $6, $7, $9
		WHERE (SELECT count(*) FROM biodatas WHERE user_id = $1) < $8
		RETURNING id::text`,
		userID, in.FieldSet, in.Template, in.Header, in.Lang, nullable(in.SecondLang), data, MaxPerUser, in.Status).Scan(&id)
	if errors.Is(err, pgx.ErrNoRows) {
		return Biodata{}, ErrLimit
	} else if err != nil {
		return Biodata{}, err
	}
	return s.Get(ctx, userID, id)
}

func (s *Store) Update(ctx context.Context, userID, id string, in Input) (Biodata, error) {
	data, err := json.Marshal(in.Data)
	if err != nil {
		return Biodata{}, err
	}
	tag, err := s.db.Exec(ctx, `UPDATE biodatas SET field_set = $3, template_key = $4, header = $5, lang = $6,
		second_lang = $7, data = $8, status = $9, updated_at = now() WHERE id = $1 AND user_id = $2`,
		id, userID, in.FieldSet, in.Template, in.Header, in.Lang, nullable(in.SecondLang), data, in.Status)
	if err != nil {
		return Biodata{}, err
	}
	if tag.RowsAffected() == 0 {
		return Biodata{}, ErrNotFound
	}
	return s.Get(ctx, userID, id)
}

func (s *Store) Delete(ctx context.Context, userID, id string) error {
	tag, err := s.db.Exec(ctx, `DELETE FROM biodatas WHERE id = $1 AND user_id = $2`, id, userID)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	return nil
}

// SetPhoto stores the photo of a biodata the user owns.
func (s *Store) SetPhoto(ctx context.Context, userID, id, contentType string, b []byte) error {
	tag, err := s.db.Exec(ctx, `INSERT INTO biodata_photos (biodata_id, content_type, bytes)
		SELECT b.id, $3, $4 FROM biodatas b WHERE b.id = $1 AND b.user_id = $2
		ON CONFLICT (biodata_id) DO UPDATE SET content_type = EXCLUDED.content_type,
			bytes = EXCLUDED.bytes, updated_at = now()`, id, userID, contentType, b)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	_, err = s.db.Exec(ctx, `UPDATE biodatas SET updated_at = now() WHERE id = $1`, id)
	return err
}

func (s *Store) Photo(ctx context.Context, userID, id string) (contentType string, b []byte, updated time.Time, err error) {
	err = s.db.QueryRow(ctx, `SELECT p.content_type, p.bytes, p.updated_at FROM biodata_photos p
		JOIN biodatas b ON b.id = p.biodata_id WHERE b.id = $1 AND b.user_id = $2`, id, userID).
		Scan(&contentType, &b, &updated)
	if errors.Is(err, pgx.ErrNoRows) {
		err = ErrNotFound
	}
	return
}

func (s *Store) DeletePhoto(ctx context.Context, userID, id string) error {
	tag, err := s.db.Exec(ctx, `DELETE FROM biodata_photos p USING biodatas b
		WHERE p.biodata_id = b.id AND b.id = $1 AND b.user_id = $2`, id, userID)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	return nil
}
