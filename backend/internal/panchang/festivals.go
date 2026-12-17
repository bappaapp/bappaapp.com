// Package panchang serves festival and vrat dates (M2).
//
// TODO(M2): daily Panchang (tithi, nakshatra, yoga, karana, sunrise, Rahu
// kaal) per location, computed with a Swiss Ephemeris based engine and
// checked against regional panchangs (NFR-7).
package panchang

import (
	"net/http"
	"regexp"
	"strings"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"bappaapp.com/backend/internal/audit"
	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/platform/httpx"
)

const dateLayout = "2006-01-02"

var keyRe = regexp.MustCompile(`^[a-z0-9_]+$`)

type Festival struct {
	Key     string `json:"key"`
	NameKey string `json:"name_key"`
	Date    string `json:"date"`
	Region  string `json:"region"`
}

type Handler struct{ db *pgxpool.Pool }

func NewHandler(db *pgxpool.Pool) *Handler { return &Handler{db: db} }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/festivals", httpx.HandlerFunc(h.list))
	mux.Handle("GET /v1/panchang", httpx.HandlerFunc(h.panchang))
	mux.Handle("PUT /admin/v1/festivals/{key}/{date}", auth.RequireRole(h.put, auth.RoleEditor))
	mux.Handle("DELETE /admin/v1/festivals/{key}/{date}", auth.RequireRole(h.delete, auth.RoleEditor))
}

// list returns festivals between from and to (default: the next 60 days)
// for a region, including those marked for all regions.
func (h *Handler) list(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	from, to := time.Now().UTC().Truncate(24*time.Hour), time.Time{}
	var err error
	if v := q.Get("from"); v != "" {
		if from, err = time.Parse(dateLayout, v); err != nil {
			return httpx.BadRequest("from must be YYYY-MM-DD")
		}
	}
	to = from.AddDate(0, 0, 60)
	if v := q.Get("to"); v != "" {
		if to, err = time.Parse(dateLayout, v); err != nil {
			return httpx.BadRequest("to must be YYYY-MM-DD")
		}
	}
	if to.Before(from) || to.Sub(from) > 400*24*time.Hour {
		return httpx.BadRequest("the range must run forward and cover at most 400 days")
	}
	rows, err := h.db.Query(r.Context(), `SELECT festival_key, to_char(date, 'YYYY-MM-DD'), region
		FROM festival_dates WHERE date BETWEEN $1 AND $2 AND (region = 'ALL' OR region = $3)
		ORDER BY date, festival_key`, from, to, strings.ToUpper(q.Get("region")))
	if err != nil {
		return err
	}
	defer rows.Close()
	out := []Festival{}
	for rows.Next() {
		var f Festival
		if err := rows.Scan(&f.Key, &f.Date, &f.Region); err != nil {
			return err
		}
		f.NameKey = "festival." + f.Key
		out = append(out, f)
	}
	if err := rows.Err(); err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"festivals": out})
}

func (h *Handler) parse(r *http.Request) (key string, date time.Time, region string, err error) {
	key = r.PathValue("key")
	if !keyRe.MatchString(key) {
		return "", date, "", httpx.BadRequest("festival key uses lowercase letters, digits and _")
	}
	if date, err = time.Parse(dateLayout, r.PathValue("date")); err != nil {
		return "", date, "", httpx.BadRequest("date must be YYYY-MM-DD")
	}
	region = strings.ToUpper(r.URL.Query().Get("region"))
	if region == "" {
		region = "ALL"
	}
	return key, date, region, nil
}

func (h *Handler) put(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	key, date, region, err := h.parse(r)
	if err != nil {
		return err
	}
	ctx := r.Context()
	if _, err := h.db.Exec(ctx, `INSERT INTO festival_dates (festival_key, date, region) VALUES ($1, $2, $3)
		ON CONFLICT DO NOTHING`, key, date, region); err != nil {
		return err
	}
	if err := audit.Log(ctx, h.db, c.UserID, "festival.put", "festival_date", key+"/"+date.Format(dateLayout)+"/"+region, nil); err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, Festival{Key: key, NameKey: "festival." + key, Date: date.Format(dateLayout), Region: region})
}

func (h *Handler) delete(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	key, date, region, err := h.parse(r)
	if err != nil {
		return err
	}
	ctx := r.Context()
	tag, err := h.db.Exec(ctx, `DELETE FROM festival_dates WHERE festival_key = $1 AND date = $2 AND region = $3`, key, date, region)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return httpx.NotFound("no such festival date")
	}
	if err := audit.Log(ctx, h.db, c.UserID, "festival.delete", "festival_date", key+"/"+date.Format(dateLayout)+"/"+region, nil); err != nil {
		return err
	}
	w.WriteHeader(http.StatusNoContent)
	return nil
}
