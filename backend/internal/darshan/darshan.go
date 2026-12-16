// Package darshan serves the home screen's daily darshan: the deity of the
// day, chosen by festival or weekday from the "master.darshan" document.
package darshan

import (
	"context"
	"encoding/json"
	"net/http"
	"strings"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"bappaapp.com/backend/internal/appconfig"
	"bappaapp.com/backend/internal/platform/httpx"
)

const dateLayout = "2006-01-02"

// india is where "today" is counted unless the app sends its own date.
var india = time.FixedZone("IST", 5*60*60+30*60)

type ConfigResolver interface {
	Resolve(ctx context.Context, key string, rc appconfig.RequestContext) (appconfig.Document, bool, error)
}

type Handler struct {
	db     *pgxpool.Pool
	config ConfigResolver
}

func NewHandler(db *pgxpool.Pool, config ConfigResolver) *Handler {
	return &Handler{db: db, config: config}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/darshan", httpx.HandlerFunc(h.today))
}

// Today is the response: the date it is for, and the deity to show.
type Today struct {
	Date    string `json:"date"`
	Weekday string `json:"weekday"`
	// Festival is set when a festival chose the deity; its name is the
	// i18n key "festival.<key>".
	Festival string                 `json:"festival,omitempty"`
	Deity    appconfig.DarshanDeity `json:"deity"`
}

// today answers GET /v1/darshan?date=YYYY-MM-DD&region=MH&lang=mr. The app
// sends its own date so the darshan turns over at the user's midnight.
func (h *Handler) today(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	date := time.Now().In(india)
	if v := q.Get("date"); v != "" {
		d, err := time.Parse(dateLayout, v)
		if err != nil {
			return httpx.BadRequest("date must be YYYY-MM-DD")
		}
		date = d
	}
	region := strings.ToUpper(q.Get("region"))
	rc := appconfig.RequestContext{Lang: q.Get("lang"), Region: region, Now: time.Now()}
	doc, ok, err := h.config.Resolve(r.Context(), "master.darshan", rc)
	if err != nil {
		return err
	}
	if !ok {
		return httpx.NewError(http.StatusServiceUnavailable, "not_configured", "darshan is not configured")
	}
	var cat appconfig.DarshanCatalog
	if err := json.Unmarshal(doc.Body, &cat); err != nil {
		return err
	}
	festivals, err := h.festivals(r.Context(), date, region)
	if err != nil {
		return err
	}
	deity, festival := cat.Pick(date, festivals)
	if deity.Aarti != "" {
		// Link only an aarti people can open: one still in review stays hidden.
		if ok, err := h.published(r.Context(), deity.Aarti); err != nil {
			return err
		} else if !ok {
			deity.Aarti = ""
		}
	}
	w.Header().Set("Cache-Control", "public, max-age=300")
	return httpx.WriteJSON(w, http.StatusOK, Today{
		Date:     date.Format(dateLayout),
		Weekday:  appconfig.WeekdayKey(date),
		Festival: festival,
		Deity:    deity,
	})
}

// festivals lists the festival keys on a date for a region, including those
// for all regions, in a fixed order.
func (h *Handler) festivals(ctx context.Context, date time.Time, region string) ([]string, error) {
	rows, err := h.db.Query(ctx, `SELECT festival_key FROM festival_dates
		WHERE date = $1 AND (region = 'ALL' OR region = $2) ORDER BY festival_key`,
		date.Format(dateLayout), region)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []string
	for rows.Next() {
		var k string
		if err := rows.Scan(&k); err != nil {
			return nil, err
		}
		out = append(out, k)
	}
	return out, rows.Err()
}

// published reports whether the content item slug is live.
func (h *Handler) published(ctx context.Context, slug string) (bool, error) {
	var ok bool
	err := h.db.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM content_items
		WHERE slug = $1 AND status = 'published')`, slug).Scan(&ok)
	return ok, err
}
