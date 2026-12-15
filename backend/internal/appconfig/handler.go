package appconfig

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"strconv"
	"strings"
	"time"

	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/i18n"
	"bappaapp.com/backend/internal/platform/httpx"
)

// masterKeys are master-data documents sent in every bootstrap response.
var masterKeys = []string{"master.deities"}

type LanguageLister interface {
	Languages(ctx context.Context, statuses ...string) ([]i18n.Language, error)
}

type Handler struct {
	store *Store
	langs LanguageLister
	now   func() time.Time
}

func NewHandler(s *Store, langs LanguageLister) *Handler {
	return &Handler{store: s, langs: langs, now: time.Now}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/bootstrap", httpx.HandlerFunc(h.bootstrap))
	mux.Handle("GET /v1/forms/{key}", httpx.HandlerFunc(h.form))

	editor := []string{auth.RoleEditor}
	mux.Handle("GET /admin/v1/config", auth.RequireRole(h.adminList, editor...))
	mux.Handle("GET /admin/v1/config/{key}/preview", auth.RequireRole(h.adminPreview, editor...))
	mux.Handle("GET /admin/v1/config/{key}/{variant}", auth.RequireRole(h.adminVersions, editor...))
	mux.Handle("POST /admin/v1/config/{key}/{variant}", auth.RequireRole(h.adminCreateDraft, editor...))
	mux.Handle("POST /admin/v1/config/{key}/{variant}/versions/{version}/publish", auth.RequireRole(h.adminPublish, editor...))
	mux.Handle("POST /admin/v1/config/{key}/{variant}/unpublish", auth.RequireRole(h.adminUnpublish, editor...))
}

func (h *Handler) requestContext(r *http.Request) RequestContext {
	q := r.URL.Query()
	lang := q.Get("lang")
	if lang == "" {
		lang = i18n.DefaultFallback
	}
	return RequestContext{
		Lang:       lang,
		Region:     strings.ToUpper(q.Get("region")),
		AppVersion: q.Get("app_version"),
		DeviceID:   r.Header.Get("X-Device-ID"),
		Now:        h.now(),
	}
}

func (h *Handler) resolve(ctx context.Context, key string, rc RequestContext) (Document, bool, error) {
	docs, err := h.store.Published(ctx, key)
	if err != nil {
		return Document{}, false, err
	}
	d, ok := Resolve(docs, rc)
	return d, ok, nil
}

// bootstrap is the first call the app makes. It returns everything needed to
// draw the app for this client: languages, flags, home layout and master data.
func (h *Handler) bootstrap(w http.ResponseWriter, r *http.Request) error {
	ctx := r.Context()
	rc := h.requestContext(r)
	versions := map[string]string{}

	langs, err := h.langs.Languages(ctx, "live")
	if err != nil {
		return err
	}

	flags := map[string]bool{}
	if d, ok, err := h.resolve(ctx, "feature_flags", rc); err != nil {
		return err
	} else if ok {
		var fs FlagSet
		if err := json.Unmarshal(d.Body, &fs); err != nil {
			return err
		}
		flags = fs.Evaluate(rc)
		versions[d.Key] = d.Variant + "@" + itoa(d.Version)
	}

	sections := []Section{}
	if d, ok, err := h.resolve(ctx, "home_layout", rc); err != nil {
		return err
	} else if ok {
		var hl HomeLayout
		if err := json.Unmarshal(d.Body, &hl); err != nil {
			return err
		}
		for _, s := range hl.Sections {
			if s.Flag == "" || flags[s.Flag] {
				sections = append(sections, s)
			}
		}
		versions[d.Key] = d.Variant + "@" + itoa(d.Version)
	}

	master := map[string]json.RawMessage{}
	for _, key := range masterKeys {
		d, ok, err := h.resolve(ctx, key, rc)
		if err != nil {
			return err
		}
		if ok {
			master[strings.TrimPrefix(key, "master.")] = d.Body
			versions[d.Key] = d.Variant + "@" + itoa(d.Version)
		}
	}

	return httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"lang":      rc.Lang,
		"region":    rc.Region,
		"languages": langs,
		"flags":     flags,
		"home":      map[string]any{"sections": sections},
		"master":    master,
		"versions":  versions,
	})
}

func (h *Handler) form(w http.ResponseWriter, r *http.Request) error {
	d, ok, err := h.resolve(r.Context(), "form."+r.PathValue("key"), h.requestContext(r))
	if err != nil {
		return err
	}
	if !ok {
		return httpx.NotFound("form not found")
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"key": r.PathValue("key"), "version": d.Variant + "@" + itoa(d.Version), "schema": d.Body,
	})
}

func (h *Handler) adminList(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	s, err := h.store.Summaries(r.Context())
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"documents": s})
}

// adminPreview shows which published variant a client with the given
// lang, region and app_version would get (CFG-12).
func (h *Handler) adminPreview(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	rc := h.requestContext(r)
	if at := r.URL.Query().Get("at"); at != "" {
		t, err := time.Parse(time.RFC3339, at)
		if err != nil {
			return httpx.BadRequest("at must be an RFC 3339 time")
		}
		rc.Now = t
	}
	d, ok, err := h.resolve(r.Context(), r.PathValue("key"), rc)
	if err != nil {
		return err
	}
	if !ok {
		return httpx.NotFound("no published variant matches")
	}
	return httpx.WriteJSON(w, http.StatusOK, d)
}

func (h *Handler) adminVersions(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	docs, err := h.store.Versions(r.Context(), r.PathValue("key"), r.PathValue("variant"))
	if err != nil {
		return err
	}
	if len(docs) == 0 {
		return httpx.NotFound("no such config document")
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"versions": docs})
}

func (h *Handler) adminCreateDraft(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	key, variant := r.PathValue("key"), r.PathValue("variant")
	if !keyRe.MatchString(key) || !variantRe.MatchString(variant) {
		return httpx.BadRequest("invalid key or variant name")
	}
	var in struct {
		Scope Scope           `json:"scope"`
		Body  json.RawMessage `json:"body"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := ValidateDocument(key, in.Body); err != nil {
		return httpx.NewError(http.StatusUnprocessableEntity, "invalid_document", err.Error())
	}
	doc, err := h.store.CreateDraft(r.Context(), key, variant, in.Scope, in.Body, c.UserID)
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusCreated, doc)
}

func (h *Handler) adminPublish(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	version, err := strconv.Atoi(r.PathValue("version"))
	if err != nil {
		return httpx.BadRequest("version must be a number")
	}
	err = h.store.Publish(r.Context(), r.PathValue("key"), r.PathValue("variant"), version, c.UserID)
	if errors.Is(err, ErrNotFound) {
		return httpx.NotFound("no such version")
	} else if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"published": version})
}

func (h *Handler) adminUnpublish(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	err := h.store.Unpublish(r.Context(), r.PathValue("key"), r.PathValue("variant"), c.UserID)
	if errors.Is(err, ErrNotFound) {
		return httpx.NotFound("nothing published for this variant")
	} else if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"unpublished": true})
}

func itoa(n int) string { return strconv.Itoa(n) }
