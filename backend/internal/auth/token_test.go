package auth

import (
	"testing"
	"time"
)

func TestSignVerifyRoundTrip(t *testing.T) {
	s := NewSigner("secret")
	tok, err := s.Sign(Claims{UserID: "u1", Roles: []string{RoleEditor}, Expiry: time.Now().Add(time.Hour).Unix()})
	if err != nil {
		t.Fatal(err)
	}
	c, err := s.Verify(tok)
	if err != nil {
		t.Fatalf("verify: %v", err)
	}
	if c.UserID != "u1" || !c.HasRole(RoleEditor) {
		t.Fatalf("unexpected claims %+v", c)
	}
}

func TestVerifyRejects(t *testing.T) {
	s := NewSigner("secret")
	good, _ := s.Sign(Claims{UserID: "u1", Expiry: time.Now().Add(time.Hour).Unix()})
	expired, _ := s.Sign(Claims{UserID: "u1", Expiry: time.Now().Add(-time.Minute).Unix()})
	otherKey, _ := NewSigner("other").Sign(Claims{UserID: "u1", Expiry: time.Now().Add(time.Hour).Unix()})

	for name, tok := range map[string]string{
		"expired":   expired,
		"wrong key": otherKey,
		"tampered":  "x" + good,
		"no dot":    "abc",
		"empty":     "",
	} {
		if _, err := s.Verify(tok); err == nil {
			t.Errorf("%s: expected error", name)
		}
	}
}

func TestHasRole(t *testing.T) {
	if !(Claims{Roles: []string{RoleAdmin}}).HasRole(RoleFinance) {
		t.Error("admin should pass every role check")
	}
	if (Claims{Roles: []string{RoleTranslator}}).HasRole(RoleEditor) {
		t.Error("translator is not an editor")
	}
	if (Claims{}).HasRole() {
		t.Error("no roles should not pass")
	}
}
