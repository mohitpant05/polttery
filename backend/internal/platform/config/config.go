package config

import (
	"errors"
	"fmt"
	"io/fs"
	"os"
	"strconv"

	"github.com/joho/godotenv"
)

type Config struct {
	AppPort        string
	AppEnv         string
	LogLevel       string
	LogDebugScopes string
	DatabaseURL    string
	MinioEndpoint  string
	MinioAccessKey string
	MinioSecretKey string
	MinioBucket    string
	MinioUseSSL    bool
	// CookieSecure sets the Secure attribute on session/CSRF cookies. Defaults
	// to true; set COOKIE_SECURE=false only for local plain-HTTP development.
	CookieSecure bool
}

func Load() (Config, error) {
	if err := godotenv.Load(); err != nil && !errors.Is(err, fs.ErrNotExist) {
		return Config{}, fmt.Errorf("load .env: %w", err)
	}

	useSSL := false
	if raw := os.Getenv("MINIO_USE_SSL"); raw != "" {
		parsed, err := strconv.ParseBool(raw)
		if err != nil {
			return Config{}, fmt.Errorf("MINIO_USE_SSL must be a boolean, got %q: %w", raw, err)
		}
		useSSL = parsed
	}

	cookieSecure := true
	if raw := os.Getenv("COOKIE_SECURE"); raw != "" {
		parsed, err := strconv.ParseBool(raw)
		if err != nil {
			return Config{}, fmt.Errorf("COOKIE_SECURE must be a boolean, got %q: %w", raw, err)
		}
		cookieSecure = parsed
	}

	cfg := Config{
		AppPort:        getenv("APP_PORT", "8080"),
		AppEnv:         getenv("APP_ENV", "development"),
		LogLevel:       getenv("LOG_LEVEL", "info"),
		LogDebugScopes: os.Getenv("LOG_DEBUG_SCOPES"),
		DatabaseURL:    os.Getenv("DATABASE_URL"),
		MinioEndpoint:  os.Getenv("MINIO_ENDPOINT"),
		MinioAccessKey: os.Getenv("MINIO_ACCESS_KEY"),
		MinioSecretKey: os.Getenv("MINIO_SECRET_KEY"),
		MinioBucket:    os.Getenv("MINIO_BUCKET"),
		MinioUseSSL:    useSSL,
		CookieSecure:   cookieSecure,
	}

	if cfg.DatabaseURL == "" {
		return Config{}, errors.New("DATABASE_URL is required but not set")
	}
	return cfg, nil
}

func getenv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
