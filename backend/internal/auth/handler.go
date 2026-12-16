package auth

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"regexp"
	"strings"
	"time"

	"bappaapp.com/backend/internal/platform/httpx"
)

const tokenTTL = 30 * 24 * time.Hour

// EmailRe is a light check that a string looks like an email address.
var EmailRe = regexp.MustCompile(`^[^@\s]+@[^@\s]+\.[^@\s]+$`)

// Verifier checks a Google ID token.
type Verifier interface {
	Verify(ctx context.Context, idToken string) (GoogleIdentity, error)
}

type Handler struct {
	store    *Store
	signer   *Signer
	google   Verifier // nil when no Google client ID is configured
	clientID string   // the web client ID the apps sign in with
	dev      bool
	now      func() time.Time
}

func NewHandler(store *Store, signer *Signer, google Verifier, clientID string, dev bool) *Handler {
	return &Handler{store: store, signer: signer, google: google, clientID: clientID, dev: dev, now: time.Now}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /v1/auth/providers", httpx.HandlerFunc(h.providers))
	mux.Handle("POST /v1/auth/google", httpx.HandlerFunc(h.googleLogin))
	if h.dev {
		mux.Handle("POST /v1/auth/dev", httpx.HandlerFunc(h.devLogin))
	}
	mux.Handle("GET /v1/me", RequireUser(h.me))
}

// providers tells the apps how to log in: the Google client ID to start
// Google Sign-In with (empty when it is not set up), and whether the dev
// email login is there.
func (h *Handler) providers(w http.ResponseWriter, r *http.Request) error {
	id := ""
	if h.google != nil {
		id = h.clientID
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"google_client_id": id, "dev_login": h.dev})
}

func (h *Handler) googleLogin(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		IDToken string `json:"id_token"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	if h.google == nil {
		return httpx.NewError(http.StatusServiceUnavailable, "google_unavailable", "Google login is not configured")
	}
	id, err := h.google.Verify(r.Context(), in.IDToken)
	if errors.Is(err, errBadGoogleToken) {
		return httpx.NewError(http.StatusUnauthorized, "invalid_token", "the Google sign-in could not be verified")
	} else if err != nil {
		return err
	}
	user, err := h.store.UpsertGoogle(r.Context(), id)
	if err != nil {
		return err
	}
	return h.session(w, user)
}

// devLogin logs in by email without Google, for local development and the
// smoke test. It exists only when APP_ENV=dev.
func (h *Handler) devLogin(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Email string `json:"email"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	if !EmailRe.MatchString(in.Email) {
		return httpx.BadRequest("email is not valid")
	}
	user, err := h.store.UpsertByEmail(r.Context(), strings.ToLower(in.Email))
	if err != nil {
		return err
	}
	slog.InfoContext(r.Context(), "dev login", "email", user.Email)
	return h.session(w, user)
}

func (h *Handler) session(w http.ResponseWriter, user User) error {
	token, err := h.signer.Sign(Claims{UserID: user.ID, Roles: user.Roles, Expiry: h.now().Add(tokenTTL).Unix()})
	if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, map[string]any{"token": token, "user": user})
}

func (h *Handler) me(w http.ResponseWriter, r *http.Request, c Claims) error {
	u, err := h.store.Get(r.Context(), c.UserID)
	if errors.Is(err, ErrNotFound) {
		return httpx.Unauthorized()
	} else if err != nil {
		return err
	}
	return httpx.WriteJSON(w, http.StatusOK, u)
}
