// Package library serves the reading tab's shelves: the "master.library"
// document with the number of published items on each shelf and in each
// category, so the app can hide what is still empty.
package library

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
	mux.Handle("GET /v1/library", httpx.HandlerFunc(h.shelves))
}

type Shelf struct {
	appconfig.LibraryShelf
	Count      int        `json:"count"`
	Categories []Category `json:"categories"`
}

type Category struct {
	appconfig.LibraryCategory
	Count int `json:"count"`
}

func (h *Handler) shelves(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	rc := appconfig.RequestContext{Lang: q.Get("lang"), Region: strings.ToUpper(q.Get("region")), Now: time.Now()}
	doc, ok, err := h.config.Resolve(r.Context(), "master.library", rc)
	if err != nil {
		return err
	}
	if !ok {
		return httpx.NewError(http.StatusServiceUnavailable, "not_configured", "the library is not configured")
	}
	var cat appconfig.LibraryCatalog
	if err := json.Unmarshal(doc.Body, &cat); err != nil {
		return err
	}
	counts, err := h.counts(r.Context())
	if err != nil {
		return err
	}
	out := make([]Shelf, 0, len(cat.Shelves))
	for _, s := range cat.Shelves {
		shelf := Shelf{LibraryShelf: s, Categories: []Category{}}
		for _, n := range counts[s.Type] {
			shelf.Count += n
		}
		for _, c := range s.Categories {
			shelf.Categories = append(shelf.Categories, Category{LibraryCategory: c, Count: counts[s.Type][c.Key]})
		}
		shelf.LibraryShelf.Categories = nil
		out = append(out, shelf)
	}
	w.Header().Set("Cache-Control", "public, max-age=300")
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"shelves": out})
}

// counts is the number of published items per type and category.
func (h *Handler) counts(ctx context.Context) (map[string]map[string]int, error) {
	rows, err := h.db.Query(ctx, `SELECT type, category, count(*) FROM content_items
		WHERE status = 'published' GROUP BY type, category`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[string]map[string]int{}
	for rows.Next() {
		var t, c string
		var n int
		if err := rows.Scan(&t, &c, &n); err != nil {
			return nil, err
		}
		if out[t] == nil {
			out[t] = map[string]int{}
		}
		out[t][c] = n
	}
	return out, rows.Err()
}
