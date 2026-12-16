// Command api runs the BappaApp HTTP API.
package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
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
	"bappaapp.com/backend/migrations"
)

func main() {
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, nil)))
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
	if cfg.BootstrapAdminPhone != "" {
		if err := authStore.GrantRole(ctx, cfg.BootstrapAdminPhone, auth.RoleAdmin); err != nil {
			return err
		}
		slog.Info("bootstrap admin ready", "phone", cfg.BootstrapAdminPhone)
	}

	var sender auth.Sender
	if cfg.IsDev() {
		sender = auth.LogSender{}
	}
	// TODO: in prod, plug in an SMS or WhatsApp OTP sender here.

	signer := auth.NewSigner(cfg.TokenSecret)
	i18nStore := i18n.NewStore(db)

	mux := http.NewServeMux()
	mux.Handle("GET /healthz", httpx.HandlerFunc(func(w http.ResponseWriter, r *http.Request) error {
		if err := db.Ping(r.Context()); err != nil {
			return httpx.NewError(http.StatusServiceUnavailable, "db_down", "database unavailable")
		}
		return httpx.WriteJSON(w, http.StatusOK, map[string]string{"status": "ok"})
	}))
	auth.NewHandler(authStore, signer, sender, cfg.TokenSecret, cfg.IsDev()).Register(mux)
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
