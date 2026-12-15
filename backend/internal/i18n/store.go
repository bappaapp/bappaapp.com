// Package i18n serves UI string bundles per language with a fallback chain
// (CFG-2), and lets admins edit languages and strings.
package i18n

import (
	"context"
	"errors"
	"slices"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"bappaapp.com/backend/internal/audit"
	"bappaapp.com/backend/internal/platform/database"
)

var ErrNotFound = errors.New("not found")

// DefaultFallback is the last language in every fallback chain.
const DefaultFallback = "en"

type Language struct {
	Code       string `json:"code"`
	Name       string `json:"name"`
	NativeName string `json:"native_name"`
	Script     string `json:"script"`
	Status     string `json:"status"` // draft, beta or live
	SortOrder  int    `json:"sort_order"`
	Fallback   string `json:"fallback,omitempty"`
}

type Store struct{ db *pgxpool.Pool }

func NewStore(db *pgxpool.Pool) *Store { return &Store{db: db} }

const langCols = `code, name, native_name, script, status, sort_order, coalesce(fallback, '')`

func scanLang(row pgx.Row) (Language, error) {
	var l Language
	err := row.Scan(&l.Code, &l.Name, &l.NativeName, &l.Script, &l.Status, &l.SortOrder, &l.Fallback)
	return l, err
}

// Languages lists languages, filtered to the given statuses if any are given.
func (s *Store) Languages(ctx context.Context, statuses ...string) ([]Language, error) {
	var filter []string
	if len(statuses) > 0 {
		filter = statuses
	}
	rows, err := s.db.Query(ctx, `SELECT `+langCols+` FROM languages
		WHERE $1::text[] IS NULL OR status = ANY ($1) ORDER BY sort_order, code`, filter)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Language{}
	for rows.Next() {
		l, err := scanLang(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, l)
	}
	return out, rows.Err()
}

func (s *Store) Language(ctx context.Context, code string) (Language, error) {
	l, err := scanLang(s.db.QueryRow(ctx, `SELECT `+langCols+` FROM languages WHERE code = $1`, code))
	if errors.Is(err, pgx.ErrNoRows) {
		return l, ErrNotFound
	}
	return l, err
}

// FallbackChain returns code followed by its fallbacks, ending with DefaultFallback.
func (s *Store) FallbackChain(ctx context.Context, code string) ([]string, error) {
	chain := []string{}
	for cur := code; cur != "" && !slices.Contains(chain, cur) && len(chain) < 8; {
		l, err := s.Language(ctx, cur)
		if err != nil {
			return nil, err
		}
		chain = append(chain, cur)
		cur = l.Fallback
	}
	if !slices.Contains(chain, DefaultFallback) {
		chain = append(chain, DefaultFallback)
	}
	return chain, nil
}

// Strings returns strings for langs, grouped by language, plus a version
// that changes whenever any of those strings change.
func (s *Store) Strings(ctx context.Context, langs []string) (map[string]map[string]string, string, error) {
	rows, err := s.db.Query(ctx, `SELECT lang, key, value, updated_at FROM i18n_strings WHERE lang = ANY ($1)`, langs)
	if err != nil {
		return nil, "", err
	}
	defer rows.Close()
	byLang := map[string]map[string]string{}
	var latest time.Time
	n := 0
	for rows.Next() {
		var lang, key, value string
		var at time.Time
		if err := rows.Scan(&lang, &key, &value, &at); err != nil {
			return nil, "", err
		}
		if byLang[lang] == nil {
			byLang[lang] = map[string]string{}
		}
		byLang[lang][key] = value
		if at.After(latest) {
			latest = at
		}
		n++
	}
	return byLang, versionOf(latest, n), rows.Err()
}

// Merge flattens strings so each key takes its value from the first language
// in chain that has it.
func Merge(chain []string, byLang map[string]map[string]string) map[string]string {
	out := map[string]string{}
	for i := len(chain) - 1; i >= 0; i-- {
		for k, v := range byLang[chain[i]] {
			out[k] = v
		}
	}
	return out
}

// SetString sets a string, or deletes it when value is empty.
func (s *Store) SetString(ctx context.Context, key, lang, value, actor string) error {
	return database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		var err error
		if value == "" {
			_, err = tx.Exec(ctx, `DELETE FROM i18n_strings WHERE key = $1 AND lang = $2`, key, lang)
		} else {
			_, err = tx.Exec(ctx, `INSERT INTO i18n_strings (key, lang, value, updated_by) VALUES ($1, $2, $3, $4)
				ON CONFLICT (key, lang) DO UPDATE SET value = EXCLUDED.value, updated_at = now(), updated_by = EXCLUDED.updated_by`,
				key, lang, value, actor)
		}
		if err != nil {
			return err
		}
		return audit.Log(ctx, tx, actor, "i18n.set", "i18n_string", lang+":"+key, map[string]string{"value": value})
	})
}

func (s *Store) UpsertLanguage(ctx context.Context, l Language, actor string) error {
	return database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		var fallback any
		if l.Fallback != "" {
			fallback = l.Fallback
		}
		if _, err := tx.Exec(ctx, `INSERT INTO languages (code, name, native_name, script, status, sort_order, fallback)
			VALUES ($1, $2, $3, $4, $5, $6, $7)
			ON CONFLICT (code) DO UPDATE SET name = EXCLUDED.name, native_name = EXCLUDED.native_name,
				script = EXCLUDED.script, status = EXCLUDED.status, sort_order = EXCLUDED.sort_order,
				fallback = EXCLUDED.fallback`,
			l.Code, l.Name, l.NativeName, l.Script, l.Status, l.SortOrder, fallback); err != nil {
			return err
		}
		return audit.Log(ctx, tx, actor, "language.upsert", "language", l.Code, l)
	})
}
