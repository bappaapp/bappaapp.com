// Package community runs mandal pages, members, collection receipts,
// expenses and the ledger summary (M6). BappaApp records money; it never
// holds it. Donations go straight to the mandal's UPI ID.
package community

import (
	"context"
	"errors"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"bappaapp.com/backend/internal/audit"
	"bappaapp.com/backend/internal/platform/database"
)

var ErrNotFound = errors.New("not found")

// Mandal roles, from most to least access.
const (
	RoleAdmin     = "admin"
	RoleTreasurer = "treasurer"
	RoleVolunteer = "volunteer"
	RoleMember    = "member"
	RoleFollower  = "follower"
)

var mandalKinds = []string{"ganeshotsav", "navratri", "bhajan", "dindi", "satsang", "temple", "other"}

type Mandal struct {
	ID           string    `json:"id"`
	Name         string    `json:"name"`
	Kind         string    `json:"kind"`
	City         string    `json:"city"`
	Region       string    `json:"region"`
	UPIID        string    `json:"upi_id,omitempty"`
	Verified     bool      `json:"verified"`
	PublicLedger bool      `json:"public_ledger"`
	Followers    int       `json:"followers"`
	CreatedAt    time.Time `json:"created_at"`
	MyRole       string    `json:"my_role,omitempty"`
}

type Receipt struct {
	ID          string    `json:"id"`
	ReceiptNo   int64     `json:"receipt_no"`
	DonorName   string    `json:"donor_name"`
	DonorPhone  string    `json:"donor_phone,omitempty"`
	AmountPaise int64     `json:"amount_paise"`
	Method      string    `json:"method"`
	Note        string    `json:"note,omitempty"`
	RecordedBy  string    `json:"recorded_by"`
	CreatedAt   time.Time `json:"created_at"`
}

type Expense struct {
	ID          string    `json:"id"`
	AmountPaise int64     `json:"amount_paise"`
	Category    string    `json:"category"`
	Note        string    `json:"note,omitempty"`
	RecordedBy  string    `json:"recorded_by"`
	CreatedAt   time.Time `json:"created_at"`
}

type Ledger struct {
	IncomePaise  int64            `json:"income_paise"`
	ExpensePaise int64            `json:"expense_paise"`
	BalancePaise int64            `json:"balance_paise"`
	Receipts     int              `json:"receipts"`
	ByMethod     map[string]int64 `json:"income_by_method"`
	ByCategory   map[string]int64 `json:"expense_by_category"`
}

type Store struct{ db *pgxpool.Pool }

func NewStore(db *pgxpool.Pool) *Store { return &Store{db: db} }

const mandalCols = `m.id::text, m.name, m.kind, m.city, m.region, coalesce(m.upi_id, ''), m.verified, m.public_ledger,
	(SELECT count(*) FROM mandal_members f WHERE f.mandal_id = m.id), m.created_at`

func scanMandal(row pgx.Row) (Mandal, error) {
	var m Mandal
	err := row.Scan(&m.ID, &m.Name, &m.Kind, &m.City, &m.Region, &m.UPIID, &m.Verified, &m.PublicLedger, &m.Followers, &m.CreatedAt)
	if errors.Is(err, pgx.ErrNoRows) {
		return m, ErrNotFound
	}
	return m, err
}

func (s *Store) Create(ctx context.Context, m Mandal, userID string) (Mandal, error) {
	var out Mandal
	err := database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		var upi any
		if m.UPIID != "" {
			upi = m.UPIID
		}
		var id string
		if err := tx.QueryRow(ctx, `INSERT INTO mandals (name, kind, city, region, upi_id, public_ledger, created_by)
			VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING id::text`,
			m.Name, m.Kind, m.City, m.Region, upi, m.PublicLedger, userID).Scan(&id); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `INSERT INTO mandal_members (mandal_id, user_id, role) VALUES ($1, $2, 'admin')`, id, userID); err != nil {
			return err
		}
		if err := audit.Log(ctx, tx, userID, "mandal.create", "mandal", id, map[string]string{"name": m.Name}); err != nil {
			return err
		}
		var err error
		out, err = scanMandal(tx.QueryRow(ctx, `SELECT `+mandalCols+` FROM mandals m WHERE m.id = $1`, id))
		return err
	})
	out.MyRole = RoleAdmin
	return out, err
}

func (s *Store) Get(ctx context.Context, id string) (Mandal, error) {
	return scanMandal(s.db.QueryRow(ctx, `SELECT `+mandalCols+` FROM mandals m WHERE m.id = $1`, id))
}

// List returns mandals, optionally in one city or region, verified first.
func (s *Store) List(ctx context.Context, city, region string, limit int) ([]Mandal, error) {
	rows, err := s.db.Query(ctx, `SELECT `+mandalCols+` FROM mandals m
		WHERE ($1::text = '' OR lower(m.city) = lower($1)) AND ($2::text = '' OR m.region = $2)
		ORDER BY m.verified DESC, m.created_at DESC LIMIT $3`, city, region, limit)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Mandal{}
	for rows.Next() {
		m, err := scanMandal(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, m)
	}
	return out, rows.Err()
}

// Role returns the user's role in the mandal, or "" if they are not in it.
func (s *Store) Role(ctx context.Context, mandalID, userID string) (string, error) {
	var role string
	err := s.db.QueryRow(ctx, `SELECT role FROM mandal_members WHERE mandal_id = $1 AND user_id = $2`, mandalID, userID).Scan(&role)
	if errors.Is(err, pgx.ErrNoRows) {
		return "", nil
	}
	return role, err
}

// Follow adds the user as a follower unless they already have a role.
func (s *Store) Follow(ctx context.Context, mandalID, userID string) error {
	_, err := s.db.Exec(ctx, `INSERT INTO mandal_members (mandal_id, user_id, role) VALUES ($1, $2, 'follower')
		ON CONFLICT DO NOTHING`, mandalID, userID)
	return err
}

// SetMember gives the user with phone a role, creating the user if needed.
func (s *Store) SetMember(ctx context.Context, mandalID, phone, role, actor string) error {
	return database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		var userID string
		if err := tx.QueryRow(ctx, `INSERT INTO users (phone) VALUES ($1)
			ON CONFLICT (phone) DO UPDATE SET phone = EXCLUDED.phone RETURNING id::text`, phone).Scan(&userID); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `INSERT INTO mandal_members (mandal_id, user_id, role) VALUES ($1, $2, $3)
			ON CONFLICT (mandal_id, user_id) DO UPDATE SET role = EXCLUDED.role`, mandalID, userID, role); err != nil {
			return err
		}
		return audit.Log(ctx, tx, actor, "mandal.member", "mandal", mandalID, map[string]string{"user": userID, "role": role})
	})
}

// AddReceipt records a donation with the mandal's next receipt number.
func (s *Store) AddReceipt(ctx context.Context, mandalID string, r Receipt, actor string) (Receipt, error) {
	err := database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `UPDATE mandals SET next_receipt = next_receipt + 1 WHERE id = $1
			RETURNING next_receipt - 1`, mandalID).Scan(&r.ReceiptNo); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				return ErrNotFound
			}
			return err
		}
		if err := tx.QueryRow(ctx, `INSERT INTO receipts (mandal_id, receipt_no, donor_name, donor_phone, amount_paise, method, note, recorded_by)
			VALUES ($1, $2, $3, nullif($4, ''), $5, $6, nullif($7, ''), $8) RETURNING id::text, created_at`,
			mandalID, r.ReceiptNo, r.DonorName, r.DonorPhone, r.AmountPaise, r.Method, r.Note, actor).Scan(&r.ID, &r.CreatedAt); err != nil {
			return err
		}
		r.RecordedBy = actor
		return audit.Log(ctx, tx, actor, "mandal.receipt", "receipt", r.ID,
			map[string]any{"mandal": mandalID, "receipt_no": r.ReceiptNo, "amount_paise": r.AmountPaise})
	})
	return r, err
}

func (s *Store) Receipts(ctx context.Context, mandalID string, limit int) ([]Receipt, error) {
	rows, err := s.db.Query(ctx, `SELECT id::text, receipt_no, donor_name, coalesce(donor_phone, ''), amount_paise,
		method, coalesce(note, ''), recorded_by::text, created_at
		FROM receipts WHERE mandal_id = $1 ORDER BY receipt_no DESC LIMIT $2`, mandalID, limit)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Receipt{}
	for rows.Next() {
		var r Receipt
		if err := rows.Scan(&r.ID, &r.ReceiptNo, &r.DonorName, &r.DonorPhone, &r.AmountPaise, &r.Method, &r.Note, &r.RecordedBy, &r.CreatedAt); err != nil {
			return nil, err
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

func (s *Store) AddExpense(ctx context.Context, mandalID string, e Expense, actor string) (Expense, error) {
	err := database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		if err := tx.QueryRow(ctx, `INSERT INTO expenses (mandal_id, amount_paise, category, note, recorded_by)
			VALUES ($1, $2, $3, nullif($4, ''), $5) RETURNING id::text, created_at`,
			mandalID, e.AmountPaise, e.Category, e.Note, actor).Scan(&e.ID, &e.CreatedAt); err != nil {
			return err
		}
		e.RecordedBy = actor
		return audit.Log(ctx, tx, actor, "mandal.expense", "expense", e.ID,
			map[string]any{"mandal": mandalID, "amount_paise": e.AmountPaise, "category": e.Category})
	})
	return e, err
}

func (s *Store) Ledger(ctx context.Context, mandalID string) (Ledger, error) {
	l := Ledger{ByMethod: map[string]int64{}, ByCategory: map[string]int64{}}
	rows, err := s.db.Query(ctx, `SELECT method, sum(amount_paise), count(*) FROM receipts WHERE mandal_id = $1 GROUP BY method`, mandalID)
	if err != nil {
		return l, err
	}
	for rows.Next() {
		var method string
		var sum int64
		var n int
		if err := rows.Scan(&method, &sum, &n); err != nil {
			rows.Close()
			return l, err
		}
		l.ByMethod[method] = sum
		l.IncomePaise += sum
		l.Receipts += n
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return l, err
	}
	rows, err = s.db.Query(ctx, `SELECT category, sum(amount_paise) FROM expenses WHERE mandal_id = $1 GROUP BY category`, mandalID)
	if err != nil {
		return l, err
	}
	defer rows.Close()
	for rows.Next() {
		var cat string
		var sum int64
		if err := rows.Scan(&cat, &sum); err != nil {
			return l, err
		}
		l.ByCategory[cat] = sum
		l.ExpensePaise += sum
	}
	l.BalancePaise = l.IncomePaise - l.ExpensePaise
	return l, rows.Err()
}
