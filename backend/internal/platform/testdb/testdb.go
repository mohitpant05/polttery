// Package testdb provisions throwaway Postgres databases for integration tests.
// It is imported only from _test.go files. Tests need a real Postgres (RLS and
// citext behaviour cannot be faked); point TEST_DATABASE_URL at the admin
// database of a disposable server, e.g.
//
//	postgres://farmops:farmops@localhost:55432/postgres?sslmode=disable
//
// If it is unset the test is SKIPPED (visible in `go test -v`), never silently
// passed.
package testdb

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"testing"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// migrationLock serialises migrations across test packages running in
// parallel: CREATE ROLE / GRANT on the cluster-wide farmops_app role races.
const migrationLock = 7_300_200_001

type Options struct {
	// Seed also applies seeds/dev_seed.sql.
	Seed bool
}

// New creates a fresh database, applies every migrations/*.up.sql in order
// (and optionally the dev seed), and returns a privileged pool connected to it.
// The database is dropped when the test ends.
func New(t *testing.T, opts Options) *pgxpool.Pool {
	t.Helper()
	adminURL := os.Getenv("TEST_DATABASE_URL")
	if adminURL == "" {
		t.Skip("TEST_DATABASE_URL not set; skipping Postgres integration test")
	}
	ctx := context.Background()

	admin, err := pgx.Connect(ctx, adminURL)
	if err != nil {
		t.Fatalf("connect admin database: %v", err)
	}
	t.Cleanup(func() { _ = admin.Close(context.Background()) })

	var suffix [6]byte
	if _, err := rand.Read(suffix[:]); err != nil {
		t.Fatal(err)
	}
	name := "farmops_test_" + hex.EncodeToString(suffix[:])
	if _, err := admin.Exec(ctx, `CREATE DATABASE `+pgx.Identifier{name}.Sanitize()); err != nil {
		t.Fatalf("create database: %v", err)
	}
	t.Cleanup(func() {
		_, _ = admin.Exec(context.Background(), `DROP DATABASE IF EXISTS `+pgx.Identifier{name}.Sanitize()+` WITH (FORCE)`)
	})

	u, err := url.Parse(adminURL)
	if err != nil {
		t.Fatalf("parse TEST_DATABASE_URL: %v", err)
	}
	u.Path = "/" + name
	pool, err := pgxpool.New(ctx, u.String())
	if err != nil {
		t.Fatalf("open pool: %v", err)
	}
	t.Cleanup(pool.Close)

	root := repoRoot(t)
	files, err := filepath.Glob(filepath.Join(root, "migrations", "*.up.sql"))
	if err != nil || len(files) == 0 {
		t.Fatalf("no migrations found under %s: %v", root, err)
	}
	sort.Strings(files)
	if opts.Seed {
		files = append(files, filepath.Join(root, "seeds", "dev_seed.sql"))
	}

	if _, err := admin.Exec(ctx, `SELECT pg_advisory_lock($1)`, migrationLock); err != nil {
		t.Fatalf("advisory lock: %v", err)
	}
	defer func() {
		_, _ = admin.Exec(context.Background(), `SELECT pg_advisory_unlock($1)`, migrationLock)
	}()
	runCtx, cancel := context.WithTimeout(ctx, 60*time.Second)
	defer cancel()
	for _, f := range files {
		sqlBytes, err := os.ReadFile(f)
		if err != nil {
			t.Fatalf("read %s: %v", f, err)
		}
		if _, err := pool.Exec(runCtx, string(sqlBytes)); err != nil {
			t.Fatalf("apply %s: %v", filepath.Base(f), err)
		}
	}
	return pool
}

func repoRoot(t *testing.T) string {
	t.Helper()
	dir, err := os.Getwd()
	if err != nil {
		t.Fatal(err)
	}
	for {
		if st, err := os.Stat(filepath.Join(dir, "migrations")); err == nil && st.IsDir() {
			if _, err := os.Stat(filepath.Join(dir, "backend", "go.mod")); err == nil {
				return dir
			}
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			t.Fatal("repository root (containing migrations/ and backend/go.mod) not found")
		}
		dir = parent
	}
}
