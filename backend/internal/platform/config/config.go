// Package config loads runtime settings from environment variables.
package config

import (
	"fmt"
	"os"
	"strings"
)

type Config struct {
	Env                 string // "dev" or "prod"
	HTTPAddr            string
	DatabaseURL         string
	TokenSecret         string
	CORSOrigins         []string
	BootstrapAdminEmail string   // granted the admin role at startup, if set
	GoogleClientIDs     []string // OAuth client IDs whose Google ID tokens log in; the first is the web one
}

func (c Config) IsDev() bool { return c.Env == "dev" }

func Load() (Config, error) {
	c := Config{
		Env:                 get("APP_ENV", "dev"),
		HTTPAddr:            get("HTTP_ADDR", ":8080"),
		DatabaseURL:         get("DATABASE_URL", "postgres://bappa:bappa@localhost:5434/bappa?sslmode=disable"),
		TokenSecret:         os.Getenv("TOKEN_SECRET"),
		BootstrapAdminEmail: strings.ToLower(os.Getenv("BOOTSTRAP_ADMIN_EMAIL")),
	}
	for _, id := range strings.Split(os.Getenv("GOOGLE_CLIENT_IDS"), ",") {
		if id = strings.TrimSpace(id); id != "" {
			c.GoogleClientIDs = append(c.GoogleClientIDs, id)
		}
	}
	for _, o := range strings.Split(get("CORS_ORIGINS", "*"), ",") {
		if o = strings.TrimSpace(o); o != "" {
			c.CORSOrigins = append(c.CORSOrigins, o)
		}
	}
	if c.Env != "dev" && c.Env != "prod" {
		return c, fmt.Errorf("APP_ENV must be dev or prod, got %q", c.Env)
	}
	if c.TokenSecret == "" {
		if !c.IsDev() {
			return c, fmt.Errorf("TOKEN_SECRET is required when APP_ENV=prod")
		}
		c.TokenSecret = "dev-only-insecure-token-secret-change-me"
	}
	if !c.IsDev() && len(c.TokenSecret) < 32 {
		return c, fmt.Errorf("TOKEN_SECRET must be at least 32 characters")
	}
	return c, nil
}

func get(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}
