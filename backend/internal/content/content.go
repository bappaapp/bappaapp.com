// Package content serves the reading library (M1): aartis, stotras, mantras,
// home remedies and more. Each item has a type (its shelf), an optional
// category within the shelf and deity, and text per language and kind; only
// published text is public.
package content

import (
	"context"
	"errors"
	"net/http"
	"regexp"
	"slices"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"bappaapp.com/backend/internal/audit"
	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/platform/database"
	"bappaapp.com/backend/internal/platform/httpx"
)

var (
	ErrNotFound  = errors.New("not found")
	slugRe       = regexp.MustCompile(`^[a-z0-9]+(-[a-z0-9]+)*$`)
	textKinds    = []string{"title", "original", "transliteration", "meaning"}
	reviewStates = []string{"draft", "reviewed", "published"}
	itemStates   = []string{"draft", "published", "archived"}
)

type Summary struct {
	Slug     string `json:"slug"`
	Type     string `json:"type"`
	Category string `json:"category,omitempty"`
	Deity    string `json:"deity,omitempty"`
	Title    string `json:"title"`
	AudioURL string `json:"audio_url,omitempty"`
	Status   string `json:"status,omitempty"`
}

// Item is one piece of content as the app shows it in one language.
type Item struct {
	Slug            string `json:"slug"`
	Type            string `json:"type"`
	Category        string `json:"category,omitempty"`
	Deity           string `json:"deity,omitempty"`
	Lang            string `json:"lang"`
	OriginalLang    string `json:"original_lang"`
	Title           string `json:"title"`
	Original        string `json:"original"`
	Transliteration string `json:"transliteration,omitempty"`
	Meaning         string `json:"meaning,omitempty"`
	AudioURL        string `json:"audio_url,omitempty"`
}

type Text struct {
	Lang         string `json:"lang"`
	Kind         string `json:"kind"`
	Body         string `json:"body"`
	ReviewStatus string `json:"review_status"`
}

// Record is the full, editable form of an item, used by the admin panel.
type Record struct {
	Slug         string `json:"slug"`
	Type         string `json:"type"`
	Category     string `json:"category"`
	Deity        string `json:"deity"`
	OriginalLang string `json:"original_lang"`
	AudioURL     string `json:"audio_url"`
	Status       string `json:"status"`
	SortOrder    int    `json:"sort_order"`
	Texts        []Text `json:"texts"`
}

type Store struct{ db *pgxpool.Pool }

func NewStore(db *pgxpool.Pool) *Store { return &Store{db: db} }

type Filter struct {
	Type, Category, Deity, Lang string
	Limit                       int
	IncludeUnpublished          bool
}

func (s *Store) List(ctx context.Context, f Filter) ([]Summary, error) {
	rows, err := s.db.Query(ctx, `
		SELECT c.slug, c.type, c.category, c.deity, coalesce(tl.body, tor.body, c.slug), coalesce(c.audio_url, ''), c.status
		FROM content_items c
		LEFT JOIN content_texts tl ON tl.content_id = c.id AND tl.kind = 'title' AND tl.lang = $3
			AND (tl.review_status = 'published' OR $5)
		LEFT JOIN content_texts tor ON tor.content_id = c.id AND tor.kind = 'title' AND tor.lang = c.original_lang
			AND (tor.review_status = 'published' OR $5)
		WHERE (c.status = 'published' OR $5)
			AND ($1::text = '' OR c.type = $1) AND ($2::text = '' OR c.deity = $2)
			AND ($6::text = '' OR c.category = $6)
		ORDER BY c.sort_order, c.slug LIMIT $4`, f.Type, f.Deity, f.Lang, f.Limit, f.IncludeUnpublished, f.Category)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Summary{}
	for rows.Next() {
		var sm Summary
		if err := rows.Scan(&sm.Slug, &sm.Type, &sm.Category, &sm.Deity, &sm.Title, &sm.AudioURL, &sm.Status); err != nil {
			return nil, err
		}
		if !f.IncludeUnpublished {
			sm.Status = ""
		}
		out = append(out, sm)
	}
	return out, rows.Err()
}

// Get returns a published item in lang: the original text, plus title,
// transliteration and meaning in lang where they exist.
func (s *Store) Get(ctx context.Context, slug, lang string) (Item, error) {
	it := Item{Slug: slug, Lang: lang}
	var id string
	err := s.db.QueryRow(ctx, `SELECT id::text, type, category, deity, original_lang, coalesce(audio_url, '')
		FROM content_items WHERE slug = $1 AND status = 'published'`, slug).
		Scan(&id, &it.Type, &it.Category, &it.Deity, &it.OriginalLang, &it.AudioURL)
	if errors.Is(err, pgx.ErrNoRows) {
		return it, ErrNotFound
	} else if err != nil {
		return it, err
	}
	rows, err := s.db.Query(ctx, `SELECT lang, kind, body FROM content_texts
		WHERE content_id = $1 AND review_status = 'published' AND lang IN ($2, $3)`, id, lang, it.OriginalLang)
	if err != nil {
		return it, err
	}
	defer rows.Close()
	texts := map[string]string{}
	for rows.Next() {
		var l, kind, body string
		if err := rows.Scan(&l, &kind, &body); err != nil {
			return it, err
		}
		texts[l+":"+kind] = body
	}
	if err := rows.Err(); err != nil {
		return it, err
	}
	it.Title = firstNonEmpty(texts[lang+":title"], texts[it.OriginalLang+":title"], slug)
	it.Original = texts[it.OriginalLang+":original"]
	if lang != it.OriginalLang {
		it.Transliteration = texts[lang+":transliteration"]
	}
	it.Meaning = texts[lang+":meaning"]
	return it, nil
}

func (s *Store) Record(ctx context.Context, slug string) (Record, error) {
	rec := Record{Slug: slug, Texts: []Text{}}
	var id string
	err := s.db.QueryRow(ctx, `SELECT id::text, type, category, deity, original_lang, coalesce(audio_url, ''), status, sort_order
		FROM content_items WHERE slug = $1`, slug).
		Scan(&id, &rec.Type, &rec.Category, &rec.Deity, &rec.OriginalLang, &rec.AudioURL, &rec.Status, &rec.SortOrder)
	if errors.Is(err, pgx.ErrNoRows) {
		return rec, ErrNotFound
	} else if err != nil {
		return rec, err
	}
	rows, err := s.db.Query(ctx, `SELECT lang, kind, body, review_status FROM content_texts
		WHERE content_id = $1 ORDER BY lang, kind`, id)
	if err != nil {
		return rec, err
	}
	defer rows.Close()
	for rows.Next() {
		var t Text
		if err := rows.Scan(&t.Lang, &t.Kind, &t.Body, &t.ReviewStatus); err != nil {
			return rec, err
		}
		rec.Texts = append(rec.Texts, t)
	}
	return rec, rows.Err()
}

// Save creates or replaces an item and all of its texts.
func (s *Store) Save(ctx context.Context, rec Record, actor string) error {
	return database.InTx(ctx, s.db, func(tx pgx.Tx) error {
		var audio any
		if rec.AudioURL != "" {
			audio = rec.AudioURL
		}
		var id string
		if err := tx.QueryRow(ctx, `INSERT INTO content_items (slug, type, deity, original_lang, audio_url, status, sort_order, category)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
			ON CONFLICT (slug) DO UPDATE SET type = EXCLUDED.type, deity = EXCLUDED.deity, category = EXCLUDED.category,
				original_lang = EXCLUDED.original_lang, audio_url = EXCLUDED.audio_url,
				status = EXCLUDED.status, sort_order = EXCLUDED.sort_order, updated_at = now()
			RETURNING id::text`,
			rec.Slug, rec.Type, rec.Deity, rec.OriginalLang, audio, rec.Status, rec.SortOrder, rec.Category).Scan(&id); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `DELETE FROM content_texts WHERE content_id = $1`, id); err != nil {
			return err
		}
		for _, t := range rec.Texts {
			if _, err := tx.Exec(ctx, `INSERT INTO content_texts (content_id, lang, kind, body, review_status)
				VALUES ($1, $2, $3, $4, $5)`, id, t.Lang, t.Kind, t.Body, t.ReviewStatus); err != nil {
				return err
			}
		}
		return audit.Log(ctx, tx, actor, "content.save", "content_item", rec.Slug,
			map[string]any{"status": rec.Status, "texts": len(rec.Texts)})
	})
}

func (rec Record) validate() error {
	switch {
	case !slugRe.MatchString(rec.Slug):
		return httpx.BadRequest("slug uses lowercase letters, digits and hyphens")
	case rec.Type == "" || rec.OriginalLang == "":
		return httpx.BadRequest("type and original_lang are required")
	case !slices.Contains(itemStates, rec.Status):
		return httpx.BadRequest("status must be draft, published or archived")
	}
	seen := map[string]bool{}
	hasOriginal := false
	for _, t := range rec.Texts {
		if !slices.Contains(textKinds, t.Kind) {
			return httpx.BadRequest("text kind must be title, original, transliteration or meaning")
		}
		if !slices.Contains(reviewStates, t.ReviewStatus) {
			return httpx.BadRequest("review_status must be draft, reviewed or published")
		}
		if t.Body == "" {
			return httpx.BadRequest("text body cannot be empty")
		}
		k := t.Lang + ":" + t.Kind
		if seen[k] {
			return httpx.BadRequest("duplicate text " + k)
		}
		seen[k] = true
		if t.Kind == "original" && t.Lang == rec.OriginalLang {
			hasOriginal = true
		}
	}
	if rec.Status == "published" && !hasOriginal {
		return httpx.BadRequest("a published item needs its original text")
	}
	return nil
}

type Handler struct{ store *Store }

func NewHandler(s *Store) *Handler { return &Handler{store: s} }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/content", httpx.HandlerFunc(h.list))
	mux.Handle("GET /v1/content/{slug}", httpx.HandlerFunc(h.get))

	roles := []string{auth.RoleEditor, auth.RoleTranslator}
	mux.Handle("GET /admin/v1/content", auth.RequireRole(h.adminList, roles...))
	mux.Handle("GET /admin/v1/content/{slug}", auth.RequireRole(h.adminGet, roles...))
	mux.Handle("PUT /admin/v1/content/{slug}", auth.RequireRole(h.adminSave, roles...))
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	items, err := h.store.List(r.Context(), Filter{
		Type: q.Get("type"), Category: q.Get("category"), Deity: q.Get("deity"), Lang: q.Get("lang"),
		Limit: httpx.QueryInt(r, "limit", 50, 1, 200),
	})
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"items": items})
}

func (h *Handler) get(w http.ResponseWriter, r *http.Request) error {
	lang := r.URL.Query().Get("lang")
	if lang == "" {
		lang = "en"
	}
	it, err := h.store.Get(r.Context(), r.PathValue("slug"), lang)
	if errors.Is(err, ErrNotFound) {
		return httpx.NotFound("content not found")
	} else if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, it)
}

func (h *Handler) adminList(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	q := r.URL.Query()
	items, err := h.store.List(r.Context(), Filter{
		Type: q.Get("type"), Category: q.Get("category"), Deity: q.Get("deity"), Lang: q.Get("lang"),
		Limit: httpx.QueryInt(r, "limit", 200, 1, 1000), IncludeUnpublished: true,
	})
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"items": items})
}

func (h *Handler) adminGet(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	rec, err := h.store.Record(r.Context(), r.PathValue("slug"))
	if errors.Is(err, ErrNotFound) {
		return httpx.NotFound("content not found")
	} else if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, rec)
}

func (h *Handler) adminSave(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	var rec Record
	if err := httpx.DecodeJSON(w, r, &rec); err != nil {
		return err
	}
	rec.Slug = r.PathValue("slug")
	// Publishing text is a reviewer decision; translators can only save drafts (CFG-14).
	if !c.HasRole(auth.RoleEditor) {
		if rec.Status == "published" {
			return httpx.Forbidden()
		}
		for _, t := range rec.Texts {
			if t.ReviewStatus == "published" {
				return httpx.Forbidden()
			}
		}
	}
	if err := rec.validate(); err != nil {
		return err
	}
	if err := h.store.Save(r.Context(), rec, c.UserID); err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, rec)
}

func firstNonEmpty(vals ...string) string {
	for _, v := range vals {
		if v != "" {
			return v
		}
	}
	return ""
}
