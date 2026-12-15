package community

import (
	"errors"
	"net/http"
	"regexp"
	"slices"
	"strings"

	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/platform/httpx"
)

const maxAmountPaise = 1_00_00_000_00 // ₹1 crore per entry

var (
	phoneRe = regexp.MustCompile(`^\+[1-9][0-9]{7,14}$`)
	upiRe   = regexp.MustCompile(`^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z]{2,64}$`)
	uuidRe  = regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`)
)

type Handler struct{ store *Store }

func NewHandler(s *Store) *Handler { return &Handler{store: s} }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/mandals", httpx.HandlerFunc(h.list))
	mux.Handle("GET /v1/mandals/{id}", httpx.HandlerFunc(h.get))
	mux.Handle("POST /v1/mandals", auth.RequireUser(h.create))
	mux.Handle("POST /v1/mandals/{id}/follow", auth.RequireUser(h.follow))
	mux.Handle("PUT /v1/mandals/{id}/members", auth.RequireUser(h.setMember))
	mux.Handle("POST /v1/mandals/{id}/receipts", auth.RequireUser(h.addReceipt))
	mux.Handle("GET /v1/mandals/{id}/receipts", auth.RequireUser(h.receipts))
	mux.Handle("POST /v1/mandals/{id}/expenses", auth.RequireUser(h.addExpense))
	mux.Handle("GET /v1/mandals/{id}/ledger", httpx.HandlerFunc(h.ledger))
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	ms, err := h.store.List(r.Context(), q.Get("city"), strings.ToUpper(q.Get("region")), httpx.QueryInt(r, "limit", 20, 1, 100))
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"mandals": ms})
}

// mandal loads the mandal in the path and the caller's role in it.
func (h *Handler) mandal(r *http.Request) (Mandal, error) {
	id := r.PathValue("id")
	if !uuidRe.MatchString(id) {
		return Mandal{}, httpx.NotFound("mandal not found")
	}
	m, err := h.store.Get(r.Context(), id)
	if errors.Is(err, ErrNotFound) {
		return m, httpx.NotFound("mandal not found")
	} else if err != nil {
		return m, err
	}
	if c, ok := auth.FromContext(r.Context()); ok {
		if m.MyRole, err = h.store.Role(r.Context(), m.ID, c.UserID); err != nil {
			return m, err
		}
	}
	return m, nil
}

func (h *Handler) get(w http.ResponseWriter, r *http.Request) error {
	m, err := h.mandal(r)
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, m)
}

func (h *Handler) create(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	var in struct {
		Name         string `json:"name"`
		Kind         string `json:"kind"`
		City         string `json:"city"`
		Region       string `json:"region"`
		UPIID        string `json:"upi_id"`
		PublicLedger bool   `json:"public_ledger"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	in.Name, in.City = strings.TrimSpace(in.Name), strings.TrimSpace(in.City)
	switch {
	case len(in.Name) < 3 || len(in.Name) > 120:
		return httpx.BadRequest("name must be 3 to 120 characters")
	case !slices.Contains(mandalKinds, in.Kind):
		return httpx.BadRequest("kind must be one of " + strings.Join(mandalKinds, ", "))
	case in.City == "" || in.Region == "":
		return httpx.BadRequest("city and region are required")
	case in.UPIID != "" && !upiRe.MatchString(in.UPIID):
		return httpx.BadRequest("upi_id looks wrong; it should look like name@bank")
	}
	m, err := h.store.Create(r.Context(), Mandal{
		Name: in.Name, Kind: in.Kind, City: in.City, Region: strings.ToUpper(in.Region),
		UPIID: in.UPIID, PublicLedger: in.PublicLedger,
	}, c.UserID)
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusCreated, m)
}

func (h *Handler) follow(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	m, err := h.mandal(r)
	if err != nil {
		return err
	}
	if err := h.store.Follow(r.Context(), m.ID, c.UserID); err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"following": true})
}

func (h *Handler) setMember(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	m, err := h.mandal(r)
	if err != nil {
		return err
	}
	if m.MyRole != RoleAdmin {
		return httpx.Forbidden()
	}
	var in struct {
		Phone string `json:"phone"`
		Role  string `json:"role"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	if !phoneRe.MatchString(in.Phone) {
		return httpx.BadRequest("phone must be in international format, for example +919800000000")
	}
	if !slices.Contains([]string{RoleAdmin, RoleTreasurer, RoleVolunteer, RoleMember}, in.Role) {
		return httpx.BadRequest("role must be admin, treasurer, volunteer or member")
	}
	if err := h.store.SetMember(r.Context(), m.ID, in.Phone, in.Role, c.UserID); err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]string{"phone": in.Phone, "role": in.Role})
}

// canHandleMoney: only the mandal's admins and treasurers record money (FR-6.5).
func canHandleMoney(role string) bool { return role == RoleAdmin || role == RoleTreasurer }

func validAmount(p int64) bool { return p > 0 && p <= maxAmountPaise }

func (h *Handler) addReceipt(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	m, err := h.mandal(r)
	if err != nil {
		return err
	}
	if !canHandleMoney(m.MyRole) {
		return httpx.Forbidden()
	}
	var in Receipt
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	in.DonorName = strings.TrimSpace(in.DonorName)
	switch {
	case in.DonorName == "":
		return httpx.BadRequest("donor_name is required")
	case !validAmount(in.AmountPaise):
		return httpx.BadRequest("amount_paise must be between 1 and 1,00,00,000 rupees in paise")
	case in.Method != "cash" && in.Method != "upi":
		return httpx.BadRequest("method must be cash or upi")
	case in.DonorPhone != "" && !phoneRe.MatchString(in.DonorPhone):
		return httpx.BadRequest("donor_phone must be in international format")
	}
	rec, err := h.store.AddReceipt(r.Context(), m.ID, in, c.UserID)
	if err != nil {
		return err
	}
	// TODO(FR-6.5): send the donor a receipt by SMS or WhatsApp.
	return httpx.WriteJSON(w, http.StatusCreated, rec)
}

func (h *Handler) receipts(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	m, err := h.mandal(r)
	if err != nil {
		return err
	}
	if !canHandleMoney(m.MyRole) {
		return httpx.Forbidden()
	}
	rs, err := h.store.Receipts(r.Context(), m.ID, httpx.QueryInt(r, "limit", 100, 1, 1000))
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"receipts": rs})
}

func (h *Handler) addExpense(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	m, err := h.mandal(r)
	if err != nil {
		return err
	}
	if !canHandleMoney(m.MyRole) {
		return httpx.Forbidden()
	}
	var in Expense
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	in.Category = strings.TrimSpace(in.Category)
	if in.Category == "" || !validAmount(in.AmountPaise) {
		return httpx.BadRequest("category and a valid amount_paise are required")
	}
	e, err := h.store.AddExpense(r.Context(), m.ID, in, c.UserID)
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusCreated, e)
}

// ledger is public when the mandal chooses (FR-6.6); otherwise members only.
func (h *Handler) ledger(w http.ResponseWriter, r *http.Request) error {
	m, err := h.mandal(r)
	if err != nil {
		return err
	}
	if !m.PublicLedger && (m.MyRole == "" || m.MyRole == RoleFollower) {
		if _, ok := auth.FromContext(r.Context()); !ok {
			return httpx.Unauthorized()
		}
		return httpx.Forbidden()
	}
	l, err := h.store.Ledger(r.Context(), m.ID)
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, l)
}
