package auth

import (
	"context"
	"crypto"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"math/big"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

func TestGoogleVerifier(t *testing.T) {
	key, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatal(err)
	}
	other, _ := rsa.GenerateKey(rand.Reader, 2048)
	b64 := base64.RawURLEncoding.EncodeToString
	fetches := 0
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		fetches++
		_ = json.NewEncoder(w).Encode(map[string]any{"keys": []map[string]string{{
			"kid": "k1", "kty": "RSA", "alg": "RS256",
			"n": b64(key.N.Bytes()), "e": b64(big.NewInt(int64(key.E)).Bytes()),
		}}})
	}))
	defer srv.Close()

	now := time.Unix(1_800_000_000, 0)
	v := NewGoogleVerifier([]string{"web.apps.googleusercontent.com"})
	v.certsURL, v.now = srv.URL, func() time.Time { return now }

	sign := func(signer *rsa.PrivateKey, kid string, claims map[string]any) string {
		h, _ := json.Marshal(map[string]string{"alg": "RS256", "kid": kid, "typ": "JWT"})
		c, _ := json.Marshal(claims)
		in := b64(h) + "." + b64(c)
		sum := sha256.Sum256([]byte(in))
		sig, err := rsa.SignPKCS1v15(rand.Reader, signer, crypto.SHA256, sum[:])
		if err != nil {
			t.Fatal(err)
		}
		return in + "." + b64(sig)
	}
	good := func() map[string]any {
		return map[string]any{
			"iss": "https://accounts.google.com", "aud": "web.apps.googleusercontent.com",
			"sub": "1234", "email": "Bhakt@Gmail.com", "email_verified": true, "name": "Bhakt",
			"exp": now.Add(time.Hour).Unix(),
		}
	}

	id, err := v.Verify(context.Background(), sign(key, "k1", good()))
	if err != nil {
		t.Fatal(err)
	}
	if id != (GoogleIdentity{Sub: "1234", Email: "bhakt@gmail.com", Name: "Bhakt"}) {
		t.Errorf("identity %+v", id)
	}

	for name, tc := range map[string]struct {
		signer *rsa.PrivateKey
		kid    string
		edit   func(map[string]any)
	}{
		"other client":     {key, "k1", func(c map[string]any) { c["aud"] = "someone-else" }},
		"other issuer":     {key, "k1", func(c map[string]any) { c["iss"] = "https://evil.example" }},
		"expired":          {key, "k1", func(c map[string]any) { c["exp"] = now.Add(-time.Second).Unix() }},
		"unverified email": {key, "k1", func(c map[string]any) { c["email_verified"] = false }},
		"forged signature": {other, "k1", func(map[string]any) {}},
		"unknown key":      {key, "k2", func(map[string]any) {}},
	} {
		c := good()
		tc.edit(c)
		if _, err := v.Verify(context.Background(), sign(tc.signer, tc.kid, c)); err != errBadGoogleToken {
			t.Errorf("%s: got %v", name, err)
		}
	}
	if _, err := v.Verify(context.Background(), "not.a-token"); err != errBadGoogleToken {
		t.Errorf("garbage: got %v", err)
	}
	if fetches != 1 {
		t.Errorf("fetched the keys %d times; an unknown kid should refetch at most once a minute", fetches)
	}
}
