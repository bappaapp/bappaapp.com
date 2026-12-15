package auth

import (
	"net/http"
	"strings"

	"bappaapp.com/backend/internal/platform/httpx"
)

// Authenticate attaches claims from a valid "Authorization: Bearer" token.
// Requests without a token pass through; an invalid token is rejected.
func Authenticate(s *Signer) httpx.Middleware {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			h := r.Header.Get("Authorization")
			if h == "" {
				next.ServeHTTP(w, r)
				return
			}
			token, ok := strings.CutPrefix(h, "Bearer ")
			if !ok {
				httpx.HandlerFunc(func(http.ResponseWriter, *http.Request) error { return httpx.Unauthorized() }).ServeHTTP(w, r)
				return
			}
			c, err := s.Verify(token)
			if err != nil {
				httpx.HandlerFunc(func(http.ResponseWriter, *http.Request) error {
					return httpx.NewError(http.StatusUnauthorized, "invalid_token", "token is invalid or expired")
				}).ServeHTTP(w, r)
				return
			}
			next.ServeHTTP(w, r.WithContext(WithClaims(r.Context(), c)))
		})
	}
}

// UserHandler is a handler that runs only for logged-in users.
type UserHandler func(w http.ResponseWriter, r *http.Request, c Claims) error

// RequireUser rejects requests without a logged-in user.
func RequireUser(h UserHandler) httpx.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) error {
		c, ok := FromContext(r.Context())
		if !ok {
			return httpx.Unauthorized()
		}
		return h(w, r, c)
	}
}

// RequireRole rejects requests unless the user has one of roles (or is admin).
func RequireRole(h UserHandler, roles ...string) httpx.HandlerFunc {
	return RequireUser(func(w http.ResponseWriter, r *http.Request, c Claims) error {
		if !c.HasRole(roles...) {
			return httpx.Forbidden()
		}
		return h(w, r, c)
	})
}
