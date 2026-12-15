package i18n

import (
	"errors"
	"net/http"
	"regexp"
	"slices"
	"sort"
	"strings"

	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/platform/httpx"
)

var (
	keyRe  = regexp.MustCompile(`^[a-z0-9_]+(\.[a-z0-9_]+)*$`)
	codeRe = regexp.MustCompile(`^[a-z]{2,3}(-[A-Za-z0-9]{2,8})?$`)
)

type Handler struct{ store *Store }

func NewHandler(s *Store) *Handler { return &Handler{store: s} }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/languages", httpx.HandlerFunc(h.languages))
	mux.Handle("GET /v1/i18n/{lang}", httpx.HandlerFunc(h.bundle))

	mux.Handle("GET /admin/v1/languages", auth.RequireRole(h.adminLanguages, auth.RoleEditor, auth.RoleTranslator))
	mux.Handle("PUT /admin/v1/languages/{code}", auth.RequireRole(h.adminPutLanguage, auth.RoleEditor))
	mux.Handle("GET /admin/v1/i18n", auth.RequireRole(h.adminStrings, auth.RoleEditor, auth.RoleTranslator))
	mux.Handle("PUT /admin/v1/i18n/{lang}/{key}", auth.RequireRole(h.adminPutString, auth.RoleEditor, auth.RoleTranslator))
}

func (h *Handler) languages(w http.ResponseWriter, r *http.Request) error {
	langs, err := h.store.Languages(r.Context(), "live")
	if err != nil {
		return err
	}
	w.Header().Set("Cache-Control", "public, max-age=300")
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"languages": langs})
}

// bundle returns the merged strings for a language (CFG-2). It supports ETag
// so the app downloads the bundle only when it changed.
func (h *Handler) bundle(w http.ResponseWriter, r *http.Request) error {
	ctx := r.Context()
	lang, err := h.store.Language(ctx, r.PathValue("lang"))
	if errors.Is(err, ErrNotFound) || (err == nil && lang.Status == "draft") {
		return httpx.NotFound("language not available")
	} else if err != nil {
		return err
	}
	chain, err := h.store.FallbackChain(ctx, lang.Code)
	if err != nil {
		return err
	}
	byLang, version, err := h.store.Strings(ctx, chain)
	if err != nil {
		return err
	}
	etag := `"` + lang.Code + "-" + version + `"`
	w.Header().Set("ETag", etag)
	w.Header().Set("Cache-Control", "public, max-age=60")
	if r.Header.Get("If-None-Match") == etag {
		w.WriteHeader(http.StatusNotModified)
		return nil
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"lang":    lang.Code,
		"chain":   chain,
		"version": version,
		"strings": Merge(chain, byLang),
	})
}

func (h *Handler) adminLanguages(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	langs, err := h.store.Languages(r.Context())
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"languages": langs})
}

func (h *Handler) adminPutLanguage(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	var l Language
	if err := httpx.DecodeJSON(w, r, &l); err != nil {
		return err
	}
	l.Code = r.PathValue("code")
	switch {
	case !codeRe.MatchString(l.Code):
		return httpx.BadRequest("invalid language code")
	case l.Name == "" || l.NativeName == "" || l.Script == "":
		return httpx.BadRequest("name, native_name and script are required")
	case !slices.Contains([]string{"draft", "beta", "live"}, l.Status):
		return httpx.BadRequest("status must be draft, beta or live")
	case l.Fallback == l.Code:
		return httpx.BadRequest("a language cannot fall back to itself")
	}
	if l.Fallback != "" {
		if _, err := h.store.Language(r.Context(), l.Fallback); errors.Is(err, ErrNotFound) {
			return httpx.BadRequest("fallback language does not exist")
		} else if err != nil {
			return err
		}
	}
	if err := h.store.UpsertLanguage(r.Context(), l, c.UserID); err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, l)
}

// adminStrings returns every key with its value in each requested language,
// for the side-by-side translation editor. ?langs=en,mr&prefix=home.
func (h *Handler) adminStrings(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
	langs := strings.Split(r.URL.Query().Get("langs"), ",")
	langs = slices.DeleteFunc(langs, func(s string) bool { return s == "" })
	if len(langs) == 0 {
		langs = []string{DefaultFallback}
	}
	prefix := r.URL.Query().Get("prefix")
	byLang, _, err := h.store.Strings(r.Context(), langs)
	if err != nil {
		return err
	}
	values := map[string]map[string]string{}
	for lang, kv := range byLang {
		for k, v := range kv {
			if !strings.HasPrefix(k, prefix) {
				continue
			}
			if values[k] == nil {
				values[k] = map[string]string{}
			}
			values[k][lang] = v
		}
	}
	keys := make([]string, 0, len(values))
	for k := range values {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"langs": langs, "keys": keys, "values": values})
}

func (h *Handler) adminPutString(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	var in struct {
		Value string `json:"value"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	key, lang := r.PathValue("key"), r.PathValue("lang")
	if !keyRe.MatchString(key) {
		return httpx.BadRequest("keys use lowercase letters, digits, _ and dots, like home.title")
	}
	if _, err := h.store.Language(r.Context(), lang); errors.Is(err, ErrNotFound) {
		return httpx.BadRequest("unknown language")
	} else if err != nil {
		return err
	}
	if err := h.store.SetString(r.Context(), key, lang, in.Value, c.UserID); err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]string{"key": key, "lang": lang, "value": in.Value})
}
