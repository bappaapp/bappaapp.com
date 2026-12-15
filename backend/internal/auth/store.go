package auth

import (
	"context"
	"errors"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

var ErrNotFound = errors.New("not found")

type User struct {
	ID     string   `json:"id"`
	Phone  string   `json:"phone"`
	Name   string   `json:"name"`
	Lang   string   `json:"lang"`
	Region string   `json:"region"`
	Roles  []string `json:"roles"`
}

type Store struct{ db *pgxpool.Pool }

func NewStore(db *pgxpool.Pool) *Store { return &Store{db: db} }

const userCols = `id::text, phone, coalesce(name, ''), coalesce(lang, ''), coalesce(region, ''), roles`

func scanUser(row pgx.Row) (User, error) {
	var u User
	err := row.Scan(&u.ID, &u.Phone, &u.Name, &u.Lang, &u.Region, &u.Roles)
	if errors.Is(err, pgx.ErrNoRows) {
		return u, ErrNotFound
	}
	return u, err
}

func (s *Store) UpsertByPhone(ctx context.Context, phone string) (User, error) {
	return scanUser(s.db.QueryRow(ctx, `INSERT INTO users (phone) VALUES ($1)
		ON CONFLICT (phone) DO UPDATE SET phone = EXCLUDED.phone RETURNING `+userCols, phone))
}

func (s *Store) Get(ctx context.Context, id string) (User, error) {
	return scanUser(s.db.QueryRow(ctx, `SELECT `+userCols+` FROM users WHERE id = $1`, id))
}

// GrantRole adds role to the user with phone, creating the user if needed.
func (s *Store) GrantRole(ctx context.Context, phone, role string) error {
	_, err := s.db.Exec(ctx, `INSERT INTO users (phone, roles) VALUES ($1, ARRAY[$2::text])
		ON CONFLICT (phone) DO UPDATE SET roles = CASE
			WHEN $2::text = ANY (users.roles) THEN users.roles
			ELSE array_append(users.roles, $2::text) END`, phone, role)
	return err
}

type otpRecord struct {
	Hash      string
	ExpiresAt time.Time
	Attempts  int
	CreatedAt time.Time
}

func (s *Store) SaveOTP(ctx context.Context, phone, hash string, expires time.Time) error {
	_, err := s.db.Exec(ctx, `INSERT INTO otp_codes (phone, code_hash, expires_at) VALUES ($1, $2, $3)
		ON CONFLICT (phone) DO UPDATE SET code_hash = EXCLUDED.code_hash,
			expires_at = EXCLUDED.expires_at, attempts = 0, created_at = now()`, phone, hash, expires)
	return err
}

func (s *Store) GetOTP(ctx context.Context, phone string) (otpRecord, error) {
	var o otpRecord
	err := s.db.QueryRow(ctx, `SELECT code_hash, expires_at, attempts, created_at FROM otp_codes WHERE phone = $1`, phone).
		Scan(&o.Hash, &o.ExpiresAt, &o.Attempts, &o.CreatedAt)
	if errors.Is(err, pgx.ErrNoRows) {
		return o, ErrNotFound
	}
	return o, err
}

func (s *Store) BumpOTPAttempts(ctx context.Context, phone string) error {
	_, err := s.db.Exec(ctx, `UPDATE otp_codes SET attempts = attempts + 1 WHERE phone = $1`, phone)
	return err
}

func (s *Store) DeleteOTP(ctx context.Context, phone string) error {
	_, err := s.db.Exec(ctx, `DELETE FROM otp_codes WHERE phone = $1`, phone)
	return err
}
