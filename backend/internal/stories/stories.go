// Package stories serves the home screen's daily stories: what makes the
// day special in history (dinvishesh), a katha from the Puranas and epics,
// a suvichar, a motivational thought and a sant's abhang for each calendar
// day (MM-DD),
// so the same set comes round each year. Today's darshan, the first story
// in the app, comes from the darshan endpoint.
package stories

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/url"
	"regexp"
	"slices"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"bappaapp.com/backend/internal/audit"
	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/platform/database"
	"bappaapp.com/backend/internal/platform/httpx"
)

// Kinds are the stories a day can have, in the order the app plays them.
var Kinds = []string{"dinvishesh", "katha", "suvichar", "motivation", "abhang"}

var (
	dayRe  = regexp.MustCompile(`^(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$`)
	langRe = regexp.MustCompile(`^[a-z]{2,3}$`)
	keyRe  = regexp.MustCompile(`^[a-z0-9]+(_[a-z0-9]+)*$`)
	india  = time.FixedZone("IST", 5*60*60+30*60)
)

// Story is one story, with its text in each language it has.
type Story struct {
	Kind string `json:"kind"`
	// Title names what a dinvishesh marks, such as "राष्ट्रीय गणित दिवस",
	// or a katha, such as "एकलव्याची गुरुभक्ती".
	Title map[string]string `json:"title,omitempty"`
	// Year is when a dinvishesh happened, if it was one year.
	Year int `json:"year,omitempty"`
	// Sant is the saint the words are by (a key in master.sants); required
	// for an abhang, optional for a suvichar.
	Sant string            `json:"sant,omitempty"`
	Text map[string]string `json:"text"`
	// Meaning explains an abhang in other languages; the text stays as the
	// sant wrote it.
	Meaning map[string]string `json:"meaning,omitempty"`
	// Image is an https picture of who the story is about, a cut-out with a
	// transparent background (such as https://bappaapp.com/art/karna-bow.webp);
	// required for a katha.
	Image string `json:"image,omitempty"`
	// Scene is an https backdrop for the story, such as scene-kurukshetra.
	Scene string `json:"scene,omitempty"`
}

// Day is the stories of one calendar day.
type Day struct {
	Day     string  `json:"day"`
	Status  string  `json:"status"`
	Stories []Story `json:"stories"`
}

func (d Day) validate() error {
	if !dayRe.MatchString(d.Day) {
		return fmt.Errorf("day must be MM-DD")
	}
	if d.Status != "draft" && d.Status != "published" {
		return fmt.Errorf("status must be draft or published")
	}
	if len(d.Stories) == 0 || len(d.Stories) > 10 {
		return fmt.Errorf("a day has 1 to 10 stories")
	}
	for i, s := range d.Stories {
		switch {
		case !slices.Contains(Kinds, s.Kind):
			return fmt.Errorf("story %d: kind must be one of %s", i+1, strings.Join(Kinds, ", "))
		case s.Kind == "abhang" && s.Sant == "":
			return fmt.Errorf("story %d: an abhang needs its sant", i+1)
		case s.Sant != "" && !keyRe.MatchString(s.Sant):
			return fmt.Errorf("story %d: sant must be a key like tukaram", i+1)
		case (s.Kind == "dinvishesh" || s.Kind == "katha") && len(s.Title) == 0:
			return fmt.Errorf("story %d: a %s needs a title", i+1, s.Kind)
		case s.Kind == "katha" && s.Image == "":
			return fmt.Errorf("story %d: a katha needs an image", i+1)
		case !isHTTPS(s.Image) || !isHTTPS(s.Scene):
			return fmt.Errorf("story %d: image and scene must be https URLs", i+1)
		case s.Year < 0 || s.Year > 2200:
			return fmt.Errorf("story %d: year must be a year like 1887", i+1)
		case len(s.Text) == 0:
			return fmt.Errorf("story %d: text is required", i+1)
		}
		for _, m := range []map[string]string{s.Text, s.Meaning, s.Title} {
			for lang, t := range m {
				if !langRe.MatchString(lang) || strings.TrimSpace(t) == "" {
					return fmt.Errorf("story %d: texts are {\"<lang>\": \"<text>\"} with no empty text", i+1)
				}
			}
		}
	}
	return nil
}

// isHTTPS reports whether v is empty or an absolute https URL.
func isHTTPS(v string) bool {
	if v == "" {
		return true
	}
	u, err := url.Parse(v)
	return err == nil && u.Scheme == "https" && u.Host != ""
}

type Handler struct{ db *pgxpool.Pool }

func NewHandler(db *pgxpool.Pool) *Handler { return &Handler{db: db} }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/stories", httpx.HandlerFunc(h.today))
	editor := []string{auth.RoleEditor}
	mux.Handle("GET /admin/v1/stories", auth.RequireRole(h.adminList, editor...))
	mux.Handle("GET /admin/v1/stories/{day}", auth.RequireRole(h.adminGet, editor...))
	mux.Handle("PUT /admin/v1/stories/{day}", auth.RequireRole(h.adminPut, editor...))
}

// today returns the published stories for ?date=YYYY-MM-DD (the phone's own
// day), or today in India. The app picks the language to show.
func (h *Handler) today(w http.ResponseWriter, r *http.Request) error {
	date := time.Now().In(india)
	if v := r.URL.Query().Get("date"); v != "" {
		d, err := time.Parse("2006-01-02", v)
		if err != nil {
			return httpx.BadRequest("date must be YYYY-MM-DD")
		}
		date = d
	}
	day, err := h.get(r.Context(), date.Format("01-02"))
	if errors.Is(err, pgx.ErrNoRows) || (err == nil && day.Status != "published") {
		day.Stories = []Story{}
	} else if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"date": date.Format("2006-01-02"), "stories": day.Stories,
	})
}

func (h *Handler) get(ctx context.Context, day string) (Day, error) {
	d := Day{Day: day}
	var raw []byte
	err := h.db.QueryRow(ctx, `SELECT stories, status FROM daily_stories WHERE day = $1`, day).Scan(&raw, &d.Status)
	if err != nil {
		return d, err
	}
	return d, json.Unmarshal(raw, &d.Stories)
}

func (h *Handler) adminList(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	rows, err := h.db.Query(r.Context(), `SELECT day FROM daily_stories ORDER BY day`)
	if err != nil {
		return err
	}
	days, err := pgx.CollectRows(rows, pgx.RowTo[string])
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"days": days})
}

func (h *Handler) adminGet(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	d, err := h.get(r.Context(), r.PathValue("day"))
	if errors.Is(err, pgx.ErrNoRows) {
		return httpx.NotFound("no stories for this day")
	} else if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, d)
}

func (h *Handler) adminPut(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	var d Day
	if err := httpx.DecodeJSON(w, r, &d); err != nil {
		return err
	}
	d.Day = r.PathValue("day")
	if err := d.validate(); err != nil {
		return httpx.NewError(http.StatusUnprocessableEntity, "invalid_stories", err.Error())
	}
	raw, err := json.Marshal(d.Stories)
	if err != nil {
		return err
	}
	err = database.InTx(r.Context(), h.db, func(tx pgx.Tx) error {
		if _, err := tx.Exec(r.Context(), `INSERT INTO daily_stories (day, stories, status, updated_by)
			VALUES ($1, $2, $3, $4)
			ON CONFLICT (day) DO UPDATE SET stories = EXCLUDED.stories, status = EXCLUDED.status,
				updated_at = now(), updated_by = EXCLUDED.updated_by`, d.Day, raw, d.Status, c.UserID); err != nil {
			return err
		}
		return audit.Log(r.Context(), tx, c.UserID, "stories.save", "daily_stories", d.Day, nil)
	})
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, d)
}
