package auth

import (
	"context"
	"errors"

	"bappaapp.com/backend/internal/platform/database"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

var ErrNotFound = errors.New("not found")

type User struct {
	ID     string   `json:"id"`
	Email  string   `json:"email"`
	Name   string   `json:"name"`
	Lang   string   `json:"lang"`
	Region string   `json:"region"`
	Roles  []string `json:"roles"`
}

type Store struct{ db *pgxpool.Pool }

func NewStore(db *pgxpool.Pool) *Store { return &Store{db: db} }

const userCols = `id::text, coalesce(email, ''), coalesce(name, ''), coalesce(lang, ''), coalesce(region, ''), roles`

func scanUser(row pgx.Row) (User, error) {
	var u User
	err := row.Scan(&u.ID, &u.Email, &u.Name, &u.Lang, &u.Region, &u.Roles)
	if errors.Is(err, pgx.ErrNoRows) {
		return u, ErrNotFound
	}
	return u, err
}

// UpsertGoogle finds the user for a Google account: by the account's ID,
// then by email (an account made by "api admin-token" before its first
// login), else creates one. The email follows the Google account.
func (s *Store) UpsertGoogle(ctx context.Context, id GoogleIdentity) (User, error) {
	var u User
	err := database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		var err error
		u, err = scanUser(tx.QueryRow(ctx, `UPDATE users SET email = $2, name = coalesce(nullif(name, ''), $3)
			WHERE google_sub = $1 RETURNING `+userCols, id.Sub, id.Email, id.Name))
		if !errors.Is(err, ErrNotFound) {
			return err
		}
		u, err = scanUser(tx.QueryRow(ctx, `UPDATE users SET google_sub = $1, name = coalesce(nullif(name, ''), $3)
			WHERE lower(email) = lower($2) AND google_sub IS NULL RETURNING `+userCols, id.Sub, id.Email, id.Name))
		if !errors.Is(err, ErrNotFound) {
			return err
		}
		u, err = scanUser(tx.QueryRow(ctx, `INSERT INTO users (google_sub, email, name) VALUES ($1, $2, nullif($3, ''))
			RETURNING `+userCols, id.Sub, id.Email, id.Name))
		return err
	})
	return u, err
}

// UpsertByEmail finds or creates the user with email.
func (s *Store) UpsertByEmail(ctx context.Context, email string) (User, error) {
	return scanUser(s.db.QueryRow(ctx, `INSERT INTO users (email) VALUES (lower($1))
		ON CONFLICT ((lower(email))) WHERE email IS NOT NULL DO UPDATE SET email = users.email
		RETURNING `+userCols, email))
}

func (s *Store) Get(ctx context.Context, id string) (User, error) {
	return scanUser(s.db.QueryRow(ctx, `SELECT `+userCols+` FROM users WHERE id = $1`, id))
}

// GrantRole adds role to the user with email, creating the user if needed.
func (s *Store) GrantRole(ctx context.Context, email, role string) error {
	_, err := s.db.Exec(ctx, `INSERT INTO users (email, roles) VALUES (lower($1), ARRAY[$2::text])
		ON CONFLICT ((lower(email))) WHERE email IS NOT NULL DO UPDATE SET roles = CASE
			WHEN $2::text = ANY (users.roles) THEN users.roles
			ELSE array_append(users.roles, $2::text) END`, email, role)
	return err
}
