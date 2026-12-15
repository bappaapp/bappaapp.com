// Package auth handles phone OTP login, signed access tokens and roles.
package auth

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"slices"
	"strings"
	"time"
)

// Roles. RoleAdmin passes every role check.
const (
	RoleAdmin      = "admin"
	RoleEditor     = "editor"
	RoleTranslator = "translator"
	RoleModerator  = "moderator"
	RoleFinance    = "finance"
)

var ErrInvalidToken = errors.New("invalid token")

type Claims struct {
	UserID string   `json:"sub"`
	Roles  []string `json:"roles,omitempty"`
	Expiry int64    `json:"exp"`
}

// HasRole reports whether the claims hold any of roles, or the admin role.
func (c Claims) HasRole(roles ...string) bool {
	if slices.Contains(c.Roles, RoleAdmin) {
		return true
	}
	for _, r := range roles {
		if slices.Contains(c.Roles, r) {
			return true
		}
	}
	return false
}

var b64 = base64.RawURLEncoding

// Signer issues and checks HMAC-SHA256 signed tokens: base64(payload).base64(mac).
type Signer struct {
	secret []byte
	now    func() time.Time
}

func NewSigner(secret string) *Signer {
	return &Signer{secret: []byte(secret), now: time.Now}
}

func (s *Signer) Sign(c Claims) (string, error) {
	payload, err := json.Marshal(c)
	if err != nil {
		return "", err
	}
	p := b64.EncodeToString(payload)
	return p + "." + s.mac(p), nil
}

func (s *Signer) Verify(token string) (Claims, error) {
	p, sig, ok := strings.Cut(token, ".")
	if !ok || !hmac.Equal([]byte(sig), []byte(s.mac(p))) {
		return Claims{}, ErrInvalidToken
	}
	payload, err := b64.DecodeString(p)
	if err != nil {
		return Claims{}, ErrInvalidToken
	}
	var c Claims
	if err := json.Unmarshal(payload, &c); err != nil || c.UserID == "" {
		return Claims{}, ErrInvalidToken
	}
	if s.now().Unix() >= c.Expiry {
		return Claims{}, ErrInvalidToken
	}
	return c, nil
}

func (s *Signer) mac(p string) string {
	m := hmac.New(sha256.New, s.secret)
	m.Write([]byte(p))
	return b64.EncodeToString(m.Sum(nil))
}

type ctxKey struct{}

func WithClaims(ctx context.Context, c Claims) context.Context {
	return context.WithValue(ctx, ctxKey{}, c)
}

func FromContext(ctx context.Context) (Claims, bool) {
	c, ok := ctx.Value(ctxKey{}).(Claims)
	return c, ok
}
