// Package httpx holds JSON helpers, typed API errors and middleware.
package httpx

import (
	"encoding/json"
	"errors"
	"log/slog"
	"net/http"
	"strconv"
)

// Error is an API error with an HTTP status and a stable machine-readable code.
type Error struct {
	Status  int    `json:"-"`
	Code    string `json:"code"`
	Message string `json:"message"`
}

func (e *Error) Error() string { return e.Code + ": " + e.Message }

func NewError(status int, code, msg string) *Error {
	return &Error{Status: status, Code: code, Message: msg}
}

func BadRequest(msg string) *Error { return NewError(http.StatusBadRequest, "bad_request", msg) }
func NotFound(msg string) *Error   { return NewError(http.StatusNotFound, "not_found", msg) }
func Unauthorized() *Error {
	return NewError(http.StatusUnauthorized, "unauthorized", "login required")
}
func Forbidden() *Error {
	return NewError(http.StatusForbidden, "forbidden", "you do not have access to this")
}
func Conflict(msg string) *Error { return NewError(http.StatusConflict, "conflict", msg) }

// HandlerFunc is an http handler that returns an error. *Error values are
// written as their status; anything else is logged and becomes a 500.
type HandlerFunc func(w http.ResponseWriter, r *http.Request) error

func (h HandlerFunc) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	err := h(w, r)
	if err == nil {
		return
	}
	var apiErr *Error
	if errors.As(err, &apiErr) {
		_ = WriteJSON(w, apiErr.Status, map[string]any{"error": apiErr})
		return
	}
	slog.ErrorContext(r.Context(), "request failed", "method", r.Method, "path", r.URL.Path, "err", err)
	_ = WriteJSON(w, http.StatusInternalServerError,
		map[string]any{"error": &Error{Code: "internal", Message: "internal error"}})
}

func WriteJSON(w http.ResponseWriter, status int, v any) error {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	return json.NewEncoder(w).Encode(v)
}

// DecodeJSON reads a JSON body of at most 1 MiB and rejects unknown fields.
func DecodeJSON(w http.ResponseWriter, r *http.Request, v any) error {
	dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 1<<20))
	dec.DisallowUnknownFields()
	if err := dec.Decode(v); err != nil {
		return BadRequest("invalid JSON body: " + err.Error())
	}
	return nil
}

// QueryInt parses an integer query parameter, clamped to [min, max].
func QueryInt(r *http.Request, name string, def, min, max int) int {
	v, err := strconv.Atoi(r.URL.Query().Get(name))
	if err != nil {
		return def
	}
	return clamp(v, min, max)
}

func clamp(v, lo, hi int) int {
	if v < lo {
		return lo
	}
	if v > hi {
		return hi
	}
	return v
}
