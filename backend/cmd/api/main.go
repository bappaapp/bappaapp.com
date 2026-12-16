// Command api runs the BappaApp HTTP API.
package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"strings"
	"syscall"
	"time"

	"bappaapp.com/backend/internal/appconfig"
	"bappaapp.com/backend/internal/audit"
	"bappaapp.com/backend/internal/auth"
	"bappaapp.com/backend/internal/biodata"
	"bappaapp.com/backend/internal/community"
	"bappaapp.com/backend/internal/content"
	"bappaapp.com/backend/internal/darshan"
	"bappaapp.com/backend/internal/i18n"
	"bappaapp.com/backend/internal/library"
	"bappaapp.com/backend/internal/panchang"
	"bappaapp.com/backend/internal/platform/config"
	"bappaapp.com/backend/internal/platform/database"
	"bappaapp.com/backend/internal/platform/httpx"
	"bappaapp.com/backend/internal/stories"
	"bappaapp.com/backend/migrations"
)

func main() {
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, nil)))
	if len(os.Args) > 1 && os.Args[1] == "admin-token" {
		if err := adminToken(os.Args[2:]); err != nil {
			fmt.Fprintln(os.Stderr, "admin-token:", err)
			os.Exit(1)
		}
		return
	}
	if err := run(); err != nil {
		slog.Error("fatal", "err", err)
		os.Exit(1)
	}
}

func run() error {
	cfg, err := config.Load()
	if err != nil {
		return err
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	db, err := database.Connect(ctx, cfg.DatabaseURL)
	if err != nil {
		return err
	}
	defer db.Close()
	if err := database.Migrate(ctx, db, migrations.FS); err != nil {
		return err
	}

	authStore := auth.NewStore(db)
	if cfg.BootstrapAdminEmail != "" {
		if err := authStore.GrantRole(ctx, cfg.BootstrapAdminEmail, auth.RoleAdmin); err != nil {
			return err
		}
		slog.Info("bootstrap admin ready", "email", cfg.BootstrapAdminEmail)
	}

	var google auth.Verifier
	clientID := ""
	if len(cfg.GoogleClientIDs) > 0 {
		google, clientID = auth.NewGoogleVerifier(cfg.GoogleClientIDs), cfg.GoogleClientIDs[0]
	} else {
		slog.Warn("GOOGLE_CLIENT_IDS is not set: Google login is off")
	}

	signer := auth.NewSigner(cfg.TokenSecret)
	i18nStore := i18n.NewStore(db)

	mux := http.NewServeMux()
	mux.Handle("GET /healthz", httpx.HandlerFunc(func(w http.ResponseWriter, r *http.Request) error {
		if err := db.Ping(r.Context()); err != nil {
			return httpx.NewError(http.StatusServiceUnavailable, "db_down", "database unavailable")
		}
		return httpx.WriteJSON(w, http.StatusOK, map[string]string{"status": "ok"})
	}))
	auth.NewHandler(authStore, signer, google, clientID, cfg.IsDev()).Register(mux)
	i18n.NewHandler(i18nStore).Register(mux)
	configStore := appconfig.NewStore(db, 30*time.Second)
	problems, err := configStore.CheckPublished(ctx)
	if err != nil {
		return err
	}
	for _, p := range problems {
		slog.Error("invalid published config document", "problem", p)
	}
	appconfig.NewHandler(configStore, i18nStore).Register(mux)
	biodata.NewHandler(biodata.NewStore(db), configStore, i18nStore).Register(mux)
	content.NewHandler(content.NewStore(db)).Register(mux)
	panchang.NewHandler(db).Register(mux)
	darshan.NewHandler(db, configStore).Register(mux)
	library.NewHandler(db, configStore).Register(mux)
	stories.NewHandler(db).Register(mux)
	community.NewHandler(community.NewStore(db)).Register(mux)
	mux.Handle("GET /admin/v1/audit", auth.RequireRole(func(w http.ResponseWriter, r *http.Request, _ auth.Claims) error {
		return audit.ListHandler(db)(w, r)
	}, auth.RoleAdmin))

	srv := &http.Server{
		Addr:              cfg.HTTPAddr,
		Handler:           httpx.Chain(mux, httpx.Recover, httpx.Logger, httpx.CORS(cfg.CORSOrigins), auth.Authenticate(signer)),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       15 * time.Second,
		WriteTimeout:      30 * time.Second,
		IdleTimeout:       90 * time.Second,
	}
	errc := make(chan error, 1)
	go func() {
		slog.Info("listening", "addr", cfg.HTTPAddr, "env", cfg.Env)
		errc <- srv.ListenAndServe()
	}()
	select {
	case err := <-errc:
		if !errors.Is(err, http.ErrServerClosed) {
			return err
		}
	case <-ctx.Done():
		slog.Info("shutting down")
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		defer cancel()
		return srv.Shutdown(shutdownCtx)
	}
	return nil
}

// adminToken prints a login token for an admin, for scripts such as the
// data uploader. It gives the email's account the admin role (creating it
// if needed; Google login with that email then uses the same account).
// Only someone who can run the binary with the production settings, i.e.
// who has access to the server, can use it:
//
//	api admin-token you@gmail.com [days]
func adminToken(args []string) error {
	if len(args) < 1 || len(args) > 2 || !auth.EmailRe.MatchString(args[0]) {
		return errors.New("usage: api admin-token <email> [days, default 7]")
	}
	email := strings.ToLower(args[0])
	days := 7
	if len(args) == 2 {
		n, err := strconv.Atoi(args[1])
		if err != nil || n < 1 || n > 90 {
			return errors.New("days must be 1 to 90")
		}
		days = n
	}
	cfg, err := config.Load()
	if err != nil {
		return err
	}
	ctx := context.Background()
	db, err := database.Connect(ctx, cfg.DatabaseURL)
	if err != nil {
		return err
	}
	defer db.Close()
	store := auth.NewStore(db)
	if err := store.GrantRole(ctx, email, auth.RoleAdmin); err != nil {
		return err
	}
	user, err := store.UpsertByEmail(ctx, email)
	if err != nil {
		return err
	}
	token, err := auth.NewSigner(cfg.TokenSecret).Sign(auth.Claims{
		UserID: user.ID, Roles: user.Roles,
		Expiry: time.Now().Add(time.Duration(days) * 24 * time.Hour).Unix(),
	})
	if err != nil {
		return err
	}
	fmt.Println(token)
	return nil
}
