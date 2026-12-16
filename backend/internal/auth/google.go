package auth

import (
	"context"
	"crypto"
	"crypto/rsa"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"math/big"
	"net/http"
	"slices"
	"strings"
	"sync"
	"time"
)

// GoogleIdentity is who a verified Google ID token says the user is.
type GoogleIdentity struct {
	Sub, Email, Name string
}

var errBadGoogleToken = errors.New("invalid Google ID token")

// GoogleVerifier checks Google Sign-In ID tokens: an RS256 signature by one
// of Google's published keys, issued by Google, for one of our client IDs,
// not expired, with a verified email.
type GoogleVerifier struct {
	clientIDs []string
	certsURL  string
	http      *http.Client
	now       func() time.Time

	mu      sync.Mutex
	keys    map[string]*rsa.PublicKey
	fetched time.Time
}

const googleCertsURL = "https://www.googleapis.com/oauth2/v3/certs"

func NewGoogleVerifier(clientIDs []string) *GoogleVerifier {
	return &GoogleVerifier{
		clientIDs: clientIDs, certsURL: googleCertsURL,
		http: &http.Client{Timeout: 10 * time.Second}, now: time.Now,
	}
}

func (v *GoogleVerifier) Verify(ctx context.Context, token string) (GoogleIdentity, error) {
	parts := strings.Split(token, ".")
	if len(parts) != 3 {
		return GoogleIdentity{}, errBadGoogleToken
	}
	var header struct {
		Alg string `json:"alg"`
		Kid string `json:"kid"`
	}
	if err := decodeSegment(parts[0], &header); err != nil || header.Alg != "RS256" {
		return GoogleIdentity{}, errBadGoogleToken
	}
	key, err := v.key(ctx, header.Kid)
	if err != nil {
		return GoogleIdentity{}, err
	}
	sig, err := base64.RawURLEncoding.DecodeString(parts[2])
	if err != nil {
		return GoogleIdentity{}, errBadGoogleToken
	}
	sum := sha256.Sum256([]byte(parts[0] + "." + parts[1]))
	if rsa.VerifyPKCS1v15(key, crypto.SHA256, sum[:], sig) != nil {
		return GoogleIdentity{}, errBadGoogleToken
	}
	var c struct {
		Iss           string `json:"iss"`
		Aud           string `json:"aud"`
		Sub           string `json:"sub"`
		Exp           int64  `json:"exp"`
		Email         string `json:"email"`
		EmailVerified bool   `json:"email_verified"`
		Name          string `json:"name"`
	}
	if err := decodeSegment(parts[1], &c); err != nil {
		return GoogleIdentity{}, errBadGoogleToken
	}
	switch {
	case c.Iss != "accounts.google.com" && c.Iss != "https://accounts.google.com",
		!slices.Contains(v.clientIDs, c.Aud),
		v.now().Unix() >= c.Exp,
		c.Sub == "", c.Email == "", !c.EmailVerified:
		return GoogleIdentity{}, errBadGoogleToken
	}
	return GoogleIdentity{Sub: c.Sub, Email: strings.ToLower(c.Email), Name: c.Name}, nil
}

func decodeSegment(seg string, v any) error {
	b, err := base64.RawURLEncoding.DecodeString(seg)
	if err != nil {
		return err
	}
	return json.Unmarshal(b, v)
}

// key returns Google's signing key kid, refetching the key set at most once
// a minute when kid is unknown (Google rotates keys every few weeks).
func (v *GoogleVerifier) key(ctx context.Context, kid string) (*rsa.PublicKey, error) {
	v.mu.Lock()
	defer v.mu.Unlock()
	if k, ok := v.keys[kid]; ok {
		return k, nil
	}
	if v.now().Sub(v.fetched) < time.Minute {
		return nil, errBadGoogleToken
	}
	keys, err := v.fetchKeys(ctx)
	if err != nil {
		return nil, fmt.Errorf("google keys: %w", err)
	}
	v.keys, v.fetched = keys, v.now()
	if k, ok := keys[kid]; ok {
		return k, nil
	}
	return nil, errBadGoogleToken
}

func (v *GoogleVerifier) fetchKeys(ctx context.Context) (map[string]*rsa.PublicKey, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, v.certsURL, nil)
	if err != nil {
		return nil, err
	}
	res, err := v.http.Do(req)
	if err != nil {
		return nil, err
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("status %d", res.StatusCode)
	}
	var set struct {
		Keys []struct {
			Kid string `json:"kid"`
			Kty string `json:"kty"`
			N   string `json:"n"`
			E   string `json:"e"`
		} `json:"keys"`
	}
	if err := json.NewDecoder(res.Body).Decode(&set); err != nil {
		return nil, err
	}
	keys := map[string]*rsa.PublicKey{}
	for _, k := range set.Keys {
		if k.Kty != "RSA" {
			continue
		}
		n, err1 := base64.RawURLEncoding.DecodeString(k.N)
		e, err2 := base64.RawURLEncoding.DecodeString(k.E)
		if err1 != nil || err2 != nil {
			continue
		}
		keys[k.Kid] = &rsa.PublicKey{N: new(big.Int).SetBytes(n), E: int(new(big.Int).SetBytes(e).Int64())}
	}
	return keys, nil
}
