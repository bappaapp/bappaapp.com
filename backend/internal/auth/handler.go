package auth

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"log/slog"
	"math/big"
	"net/http"
	"regexp"
	"time"

	"bappaapp.com/backend/internal/platform/httpx"
)

const (
	otpTTL         = 5 * time.Minute
	otpResendAfter = 30 * time.Second
	otpMaxAttempts = 5
	tokenTTL       = 30 * 24 * time.Hour
)

var phoneRe = regexp.MustCompile(`^\+[1-9][0-9]{7,14}$`)

// Sender delivers an OTP by SMS or WhatsApp.
type Sender interface {
	SendOTP(ctx context.Context, phone, code string) error
}

// LogSender writes the OTP to the log. For local development only.
type LogSender struct{}

func (LogSender) SendOTP(ctx context.Context, phone, code string) error {
	slog.InfoContext(ctx, "dev OTP", "phone", phone, "code", code)
	return nil
}

type Handler struct {
	store  *Store
	signer *Signer
	sender Sender // nil means OTP delivery is not configured
	secret []byte
	dev    bool
	now    func() time.Time
}

func NewHandler(store *Store, signer *Signer, sender Sender, secret string, dev bool) *Handler {
	return &Handler{store: store, signer: signer, sender: sender, secret: []byte(secret), dev: dev, now: time.Now}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("POST /v1/auth/otp/request", httpx.HandlerFunc(h.requestOTP))
	mux.Handle("POST /v1/auth/otp/verify", httpx.HandlerFunc(h.verifyOTP))
	mux.Handle("GET /v1/me", RequireUser(h.me))
}

func (h *Handler) requestOTP(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Phone string `json:"phone"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	if !phoneRe.MatchString(in.Phone) {
		return httpx.BadRequest("phone must be in international format, for example +919800000000")
	}
	if h.sender == nil {
		return httpx.NewError(http.StatusServiceUnavailable, "otp_unavailable", "OTP delivery is not configured")
	}
	ctx := r.Context()
	if prev, err := h.store.GetOTP(ctx, in.Phone); err == nil && h.now().Sub(prev.CreatedAt) < otpResendAfter {
		return httpx.NewError(http.StatusTooManyRequests, "too_soon", "wait a few seconds before asking for a new code")
	} else if err != nil && !errors.Is(err, ErrNotFound) {
		return err
	}

	n, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return err
	}
	code := fmt.Sprintf("%06d", n.Int64())
	if err := h.store.SaveOTP(ctx, in.Phone, h.hash(in.Phone, code), h.now().Add(otpTTL)); err != nil {
		return err
	}
	if err := h.sender.SendOTP(ctx, in.Phone, code); err != nil {
		return fmt.Errorf("send otp: %w", err)
	}
	resp := map[string]any{"sent": true, "expires_in": int(otpTTL.Seconds())}
	if h.dev {
		resp["dev_code"] = code // lets local clients log in without SMS
	}
	return httpx.WriteJSON(w, http.StatusOK, resp)
}

func (h *Handler) verifyOTP(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Phone string `json:"phone"`
		Code  string `json:"code"`
	}
	if err := httpx.DecodeJSON(w, r, &in); err != nil {
		return err
	}
	ctx := r.Context()
	invalid := httpx.NewError(http.StatusBadRequest, "invalid_code", "the code is wrong or has expired")

	rec, err := h.store.GetOTP(ctx, in.Phone)
	if errors.Is(err, ErrNotFound) {
		return invalid
	} else if err != nil {
		return err
	}
	if !h.now().Before(rec.ExpiresAt) {
		_ = h.store.DeleteOTP(ctx, in.Phone)
		return invalid
	}
	if rec.Attempts >= otpMaxAttempts {
		return httpx.NewError(http.StatusTooManyRequests, "too_many_attempts", "ask for a new code")
	}
	if !hmac.Equal([]byte(rec.Hash), []byte(h.hash(in.Phone, in.Code))) {
		if err := h.store.BumpOTPAttempts(ctx, in.Phone); err != nil {
			return err
		}
		return invalid
	}
	if err := h.store.DeleteOTP(ctx, in.Phone); err != nil {
		return err
	}

	user, err := h.store.UpsertByPhone(ctx, in.Phone)
	if err != nil {
		return err
	}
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

func (h *Handler) hash(phone, code string) string {
	m := hmac.New(sha256.New, h.secret)
	m.Write([]byte(phone + ":" + code))
	return hex.EncodeToString(m.Sum(nil))
}
