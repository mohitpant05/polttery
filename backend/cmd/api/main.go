package main

import (
	"context"
	"errors"
	"net"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"connectrpc.com/connect"
	"golang.org/x/net/http2"
	"golang.org/x/net/http2/h2c"

	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/modules/accounting"
	"farmops/internal/modules/analytics"
	"farmops/internal/modules/batches"
	"farmops/internal/modules/eggs"
	"farmops/internal/modules/farms"
	fhservice "farmops/internal/modules/health"
	"farmops/internal/modules/identity"
	"farmops/internal/platform/auth"
	"farmops/internal/platform/auth/ratelimit"
	"farmops/internal/platform/auth/session"
	"farmops/internal/platform/config"
	"farmops/internal/platform/database"
	"farmops/internal/platform/observability/health"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
	"farmops/internal/platform/storage"
)

const shutdownTimeout = 15 * time.Second

func main() {
	os.Exit(run())
}

func run() int {
	cfg, err := config.Load()
	if err != nil {
		return bootstrapFailure("load configuration", err)
	}

	log, err := logging.New(cfg.LogLevel, cfg.LogDebugScopes)
	if err != nil {
		return bootstrapFailure("build logger", err)
	}
	log = log.WithScope("api")

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	pool, err := database.Connect(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Error("cannot connect to postgres", "error", err)
		return 1
	}
	defer pool.Close()

	if _, err := storage.New(ctx, storage.Config{
		Endpoint:  cfg.MinioEndpoint,
		AccessKey: cfg.MinioAccessKey,
		SecretKey: cfg.MinioSecretKey,
		Bucket:    cfg.MinioBucket,
		UseSSL:    cfg.MinioUseSSL,
	}); err != nil {
		log.Error("cannot connect to object storage", "error", err)
		return 1
	}

	if !cfg.CookieSecure {
		log.Warn("COOKIE_SECURE=false: session cookies are sent over plain HTTP; never use this outside local development")
	}
	sessions := session.NewService(pool)
	authService, err := identity.NewService(pool, sessions, ratelimit.New(), log, cfg.CookieSecure)
	if err != nil {
		log.Error("cannot build auth service", "error", err)
		return 1
	}

	interceptors := connect.WithInterceptors(
		recovery.NewCorrelationInterceptor(),
		recovery.NewRecoveryInterceptor(log),
		auth.NewInterceptor(sessions, pool, log, auth.DefaultAccess),
	)

	mux := http.NewServeMux()
	mux.Handle(farmv1connect.NewAuthServiceHandler(authService, interceptors))
	mux.Handle(farmv1connect.NewAccountingServiceHandler(accounting.NewService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewDashboardServiceHandler(analytics.NewDashboardService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewFarmsServiceHandler(farms.NewService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewBatchesServiceHandler(batches.NewService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewEggsServiceHandler(eggs.NewService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewFeedHealthServiceHandler(fhservice.NewFeedHealthService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewHealthServiceHandler(health.NewService(pool, log), interceptors))

	srv := &http.Server{
		Addr:              net.JoinHostPort("", cfg.AppPort),
		Handler:           h2c.NewHandler(mux, &http2.Server{}),
		ReadHeaderTimeout: 10 * time.Second,
	}

	serveErr := make(chan error, 1)
	go func() {
		log.Info("api server listening", "addr", srv.Addr, "env", cfg.AppEnv)
		serveErr <- srv.ListenAndServe()
	}()

	select {
	case err := <-serveErr:
		if !errors.Is(err, http.ErrServerClosed) {
			log.Error("server failed", "error", err)
			return 1
		}
	case <-ctx.Done():
		log.Info("shutdown signal received")
		shutdownCtx, cancel := context.WithTimeout(context.Background(), shutdownTimeout)
		defer cancel()
		if err := srv.Shutdown(shutdownCtx); err != nil {
			log.Error("graceful shutdown failed", "error", err)
			return 1
		}
		log.Info("server stopped")
	}
	return 0
}

// Used only before the structured logger exists; stderr is the one place left to report.
func bootstrapFailure(stage string, err error) int {
	_, writeErr := os.Stderr.WriteString("startup failed: " + stage + ": " + err.Error() + "\n")
	if writeErr != nil {
		return 2
	}
	return 1
}
