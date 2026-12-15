package biodata

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"regexp"
	"time"

	"bappaapp.com/backend/internal/appconfig"
	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/i18n"
	"bappaapp.com/backend/internal/platform/httpx"
)

// MaxPhotoBytes is the largest photo accepted. The app shrinks photos before upload.
const MaxPhotoBytes = 2 << 20

var (
	idRe        = regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`)
	photoTypes  = map[string]bool{"image/jpeg": true, "image/png": true}
	notFoundErr = httpx.NotFound("biodata not found")
)

type ConfigResolver interface {
	Resolve(ctx context.Context, key string, rc appconfig.RequestContext) (appconfig.Document, bool, error)
}

type LanguageLookup interface {
	Language(ctx context.Context, code string) (i18n.Language, error)
}

type Handler struct {
	store  *Store
	config ConfigResolver
	langs  LanguageLookup
}

func NewHandler(s *Store, config ConfigResolver, langs LanguageLookup) *Handler {
	return &Handler{store: s, config: config, langs: langs}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/biodatas", auth.RequireUser(h.list))
	mux.Handle("POST /v1/biodatas", auth.RequireUser(h.create))
	mux.Handle("GET /v1/biodatas/{id}", auth.RequireUser(h.get))
	mux.Handle("PUT /v1/biodatas/{id}", auth.RequireUser(h.update))
	mux.Handle("DELETE /v1/biodatas/{id}", auth.RequireUser(h.delete))
	mux.Handle("GET /v1/biodatas/{id}/photo", auth.RequireUser(h.photo))
	mux.Handle("PUT /v1/biodatas/{id}/photo", auth.RequireUser(h.putPhoto))
	mux.Handle("DELETE /v1/biodatas/{id}/photo", auth.RequireUser(h.deletePhoto))
}

func pathID(r *http.Request) (string, error) {
	id := r.PathValue("id")
	if !idRe.MatchString(id) {
		return "", notFoundErr
	}
	return id, nil
}

func mapErr(err error) error {
	switch {
	case errors.Is(err, ErrNotFound):
		return notFoundErr
	case errors.Is(err, ErrLimit):
		return httpx.NewError(http.StatusConflict, "limit_reached",
			fmt.Sprintf("you can keep up to %d biodatas; delete one to make another", MaxPerUser))
	}
	return err
}

// fieldErrors is a 422 with an error code per form field, for the app to
// show next to each input.
type fieldErrors map[string]string

func (fe fieldErrors) Error() string { return "invalid fields" }

// check validates the input against the published biodata catalog and the
// form of the chosen field set.
func (h *Handler) check(ctx context.Context, in *Input) error {
	if in.Data == nil {
		in.Data = map[string]any{}
	}
	if in.SecondLang == in.Lang {
		in.SecondLang = ""
	}
	switch in.Status {
	case "":
		in.Status = StatusReady
	case StatusDraft, StatusReady:
	default:
		return httpx.BadRequest("unknown status")
	}
	for _, code := range []string{in.Lang, in.SecondLang} {
		if code == "" {
			continue
		}
		l, err := h.langs.Language(ctx, code)
		if errors.Is(err, i18n.ErrNotFound) || (err == nil && l.Status == "draft") {
			return httpx.BadRequest("unknown language " + code)
		} else if err != nil {
			return err
		}
	}

	rc := appconfig.RequestContext{Lang: in.Lang, Now: time.Now()}
	doc, ok, err := h.config.Resolve(ctx, "master.biodata", rc)
	if err != nil {
		return err
	}
	if !ok {
		return httpx.NewError(http.StatusServiceUnavailable, "not_configured", "biodata maker is not configured")
	}
	var cat appconfig.BiodataCatalog
	if err := json.Unmarshal(doc.Body, &cat); err != nil {
		return err
	}
	fs, ok := cat.FieldSet(in.FieldSet)
	if !ok {
		return httpx.BadRequest("unknown field_set")
	}
	t, ok := cat.Template(in.Template)
	if !ok {
		return httpx.BadRequest("unknown template")
	}
	if t.Premium {
		// TODO(monetization): allow premium designs for paying users.
		return httpx.NewError(http.StatusForbidden, "premium_required", "this design is part of BappaApp Plus")
	}
	if !cat.HasHeader(in.Header) {
		return httpx.BadRequest("unknown header")
	}

	form, ok, err := h.config.Resolve(ctx, "form."+fs.Form, rc)
	if err != nil {
		return err
	}
	if !ok {
		return httpx.NewError(http.StatusServiceUnavailable, "not_configured", "form "+fs.Form+" is not configured")
	}
	var schema appconfig.FormSchema
	if err := json.Unmarshal(form.Body, &schema); err != nil {
		return err
	}
	// A draft may be saved half filled; a ready biodata needs every
	// required field.
	errs := schema.Validate(in.Data)
	if in.Status == StatusDraft {
		errs = schema.ValidateDraft(in.Data)
	}
	if len(errs) > 0 {
		return fieldErrors(errs)
	}
	return nil
}

// write sends fieldErrors as a 422 and passes other errors on.
func write(w http.ResponseWriter, err error) error {
	var fe fieldErrors
	if errors.As(err, &fe) {
		return httpx.WriteJSON(w, http.StatusUnprocessableEntity, map[string]any{
			"error":  &httpx.Error{Code: "invalid_fields", Message: "some fields need attention"},
			"fields": fe,
		})
	}
	return mapErr(err)
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	bs, err := h.store.List(r.Context(), c.UserID)
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"biodatas": bs, "max": MaxPerUser})
}

func (h *Handler) create(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	var in Input
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := h.check(r.Context(), &in); err != nil {
		return write(w, err)
	}
	b, err := h.store.Create(r.Context(), c.UserID, in)
	if err != nil {
		return mapErr(err)
	}
	return httpx.WriteJSON(w, http.StatusCreated, b)
}

func (h *Handler) get(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	id, err := pathID(r)
	if err != nil {
		return err
	}
	b, err := h.store.Get(r.Context(), c.UserID, id)
	if err != nil {
		return mapErr(err)
	}
	return httpx.WriteJSON(w, http.StatusOK, b)
}

func (h *Handler) update(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	id, err := pathID(r)
	if err != nil {
		return err
	}
	var in Input
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := h.check(r.Context(), &in); err != nil {
		return write(w, err)
	}
	b, err := h.store.Update(r.Context(), c.UserID, id, in)
	if err != nil {
		return mapErr(err)
	}
	return httpx.WriteJSON(w, http.StatusOK, b)
}

func (h *Handler) delete(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	id, err := pathID(r)
	if err != nil {
		return err
	}
	if err := h.store.Delete(r.Context(), c.UserID, id); err != nil {
		return mapErr(err)
	}
	w.WriteHeader(http.StatusNoContent)
	return nil
}

func (h *Handler) photo(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	id, err := pathID(r)
	if err != nil {
		return err
	}
	ct, b, updated, err := h.store.Photo(r.Context(), c.UserID, id)
	if err != nil {
		return mapErr(err)
	}
	etag := fmt.Sprintf(`"%d"`, updated.UnixMicro())
	w.Header().Set("ETag", etag)
	w.Header().Set("Cache-Control", "private, no-cache")
	if r.Header.Get("If-None-Match") == etag {
		w.WriteHeader(http.StatusNotModified)
		return nil
	}
	w.Header().Set("Content-Type", ct)
	_, err = w.Write(b)
	return err
}

// putPhoto takes the raw image as the request body (JPEG or PNG, at most 2 MiB).
func (h *Handler) putPhoto(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	id, err := pathID(r)
	if err != nil {
		return err
	}
	b, err := io.ReadAll(http.MaxBytesReader(w, r.Body, MaxPhotoBytes))
	var tooBig *http.MaxBytesError
	if errors.As(err, &tooBig) {
		return httpx.NewError(http.StatusRequestEntityTooLarge, "too_large", "photo must be at most 2 MB")
	} else if err != nil {
		return err
	}
	ct := http.DetectContentType(b)
	if !photoTypes[ct] {
		return httpx.NewError(http.StatusUnsupportedMediaType, "unsupported_type", "photo must be JPEG or PNG")
	}
	if err := h.store.SetPhoto(r.Context(), c.UserID, id, ct, b); err != nil {
		return mapErr(err)
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"has_photo": true})
}

func (h *Handler) deletePhoto(w http.ResponseWriter, r *http.Request, c auth.Claims) error {
	id, err := pathID(r)
	if err != nil {
		return err
	}
	if err := h.store.DeletePhoto(r.Context(), c.UserID, id); err != nil {
		return mapErr(err)
	}
	w.WriteHeader(http.StatusNoContent)
	return nil
}
