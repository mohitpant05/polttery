package database_test

import (
	"context"
	"errors"
	"testing"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"farmops/internal/platform/database"
	"farmops/internal/platform/testdb"
)

// twoTenants creates tenants A and B, each owning one row in every
// tenant-scoped table. These are test fixtures only, not part of the seed.
func twoTenants(t *testing.T, pool *pgxpool.Pool) (a, b uuid.UUID) {
	t.Helper()
	ctx := context.Background()
	mk := func(name string) uuid.UUID {
		var tid, uid, mid uuid.UUID
		must := func(err error) {
			t.Helper()
			if err != nil {
				t.Fatal(err)
			}
		}
		must(pool.QueryRow(ctx, `INSERT INTO tenants (name) VALUES ($1) RETURNING id`, name).Scan(&tid))
		_, err := pool.Exec(ctx, `INSERT INTO legal_entities (tenant_id, name) VALUES ($1, $2)`, tid, name+" LE")
		must(err)
		_, err = pool.Exec(ctx, `INSERT INTO roles (tenant_id, name) VALUES ($1, 'owner')`, tid)
		must(err)
		must(pool.QueryRow(ctx, `INSERT INTO users (email, password_hash, display_name) VALUES ($1,'h',$2) RETURNING id`,
			name+"@x.test", name).Scan(&uid))
		must(pool.QueryRow(ctx, `INSERT INTO tenant_memberships (tenant_id, user_id) VALUES ($1,$2) RETURNING id`, tid, uid).Scan(&mid))
		_, err = pool.Exec(ctx, `INSERT INTO user_assignments (tenant_id, tenant_membership_id, scope_type, scope_id) VALUES ($1,$2,'farm','f1')`, tid, mid)
		must(err)
		_, err = pool.Exec(ctx, `INSERT INTO audit_logs (tenant_id, event) VALUES ($1, 'fixture')`, tid)
		must(err)
		_, err = pool.Exec(ctx, `INSERT INTO sessions (user_id, tenant_id, token_hash, csrf_token, expires_at)
			VALUES ($1,$2,$3,'c', now() + interval '1 hour')`, uid, tid, "hash-"+name)
		must(err)
		_, err = pool.Exec(ctx, `INSERT INTO owner_dashboard_snapshot VALUES ($1, 1,1,1,1,1,1,1,1,current_date)`, tid)
		must(err)
		return tid
	}
	return mk("tenantA"), mk("tenantB")
}

var scopedTables = []string{
	"tenants", "legal_entities", "tenant_memberships", "roles",
	"user_assignments", "audit_logs", "owner_dashboard_snapshot",
}

func count(t *testing.T, tx pgx.Tx, query string, args ...any) int {
	t.Helper()
	var n int
	if err := tx.QueryRow(context.Background(), query, args...).Scan(&n); err != nil {
		t.Fatalf("%s: %v", query, err)
	}
	return n
}

func TestRLSIsolatesTenants(t *testing.T) {
	pool := testdb.New(t, testdb.Options{})
	a, b := twoTenants(t, pool)
	ctx := context.Background()

	for _, table := range scopedTables {
		t.Run(table, func(t *testing.T) {
			err := database.WithTenant(ctx, pool, a, func(tx pgx.Tx) error {
				if n := count(t, tx, `SELECT count(*) FROM `+table); n != 1 {
					t.Errorf("tenant A sees %d rows in %s; want exactly 1 (its own)", n, table)
				}
				return nil
			})
			if err != nil {
				t.Fatal(err)
			}
		})
	}

	err := database.WithTenant(ctx, pool, a, func(tx pgx.Tx) error {
		// Raw queries that name tenant B explicitly must still return nothing.
		if n := count(t, tx, `SELECT count(*) FROM legal_entities WHERE tenant_id = $1`, b); n != 0 {
			t.Errorf("A read %d of B's legal_entities via raw query", n)
		}
		if n := count(t, tx, `SELECT count(*) FROM tenants WHERE id = $1`, b); n != 0 {
			t.Errorf("A read B's tenant row")
		}
		if n := count(t, tx, `SELECT count(*) FROM owner_dashboard_snapshot WHERE tenant_id = $1`, b); n != 0 {
			t.Errorf("A read B's dashboard snapshot")
		}

		return nil
	})
	if err != nil {
		t.Fatal(err)
	}

	// UPDATE against B's rows must affect nothing. The app role has no UPDATE
	// grant by default, so grant it here (test-only) to prove it is RLS, not a
	// missing privilege, that stops the write.
	if _, err := pool.Exec(ctx, `GRANT UPDATE ON legal_entities TO farmops_app`); err != nil {
		t.Fatal(err)
	}
	err = database.WithTenant(ctx, pool, a, func(tx pgx.Tx) error {
		tag, err := tx.Exec(ctx, `UPDATE legal_entities SET name = 'hijacked' WHERE tenant_id = $1`, b)
		if err != nil {
			return err
		}
		if tag.RowsAffected() != 0 {
			t.Errorf("A updated %d of B's rows", tag.RowsAffected())
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}

	// INSERT into B's tenant while scoped to A is rejected by the policy check.
	err = database.WithTenant(ctx, pool, a, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `INSERT INTO audit_logs (tenant_id, event) VALUES ($1, 'forged')`, b)
		return err
	})
	if err == nil {
		t.Fatal("A inserted an audit row for tenant B")
	}

	// The privileged connection still sees everything and B's data is intact.
	var n int
	if err := pool.QueryRow(ctx, `SELECT count(*) FROM legal_entities WHERE name = 'hijacked'`).Scan(&n); err != nil || n != 0 {
		t.Fatalf("B's data was modified: n=%d err=%v", n, err)
	}
	if err := pool.QueryRow(ctx, `SELECT count(*) FROM legal_entities`).Scan(&n); err != nil || n != 2 {
		t.Fatalf("privileged connection sees %d legal_entities, want 2 (sanity check)", n)
	}
}

func TestRLSDeniesWhenNoTenantContext(t *testing.T) {
	pool := testdb.New(t, testdb.Options{})
	twoTenants(t, pool)
	ctx := context.Background()

	// As the app role with app.tenant_id never set: zero rows, no error.
	tx, err := pool.Begin(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = tx.Rollback(ctx) }()
	if _, err := tx.Exec(ctx, `SET LOCAL ROLE `+database.AppRole); err != nil {
		t.Fatal(err)
	}
	if n := count(t, tx, `SELECT count(*) FROM legal_entities`); n != 0 {
		t.Fatalf("app role with no tenant context sees %d rows; want 0", n)
	}
}

// After a WithTenant transaction the GUC remains defined as ” on that pooled
// connection; the next transaction must see zero rows, not an invalid-uuid error.
func TestRLSAfterConnectionReuse(t *testing.T) {
	pool := testdb.New(t, testdb.Options{})
	a, _ := twoTenants(t, pool)
	ctx := context.Background()

	cfg := pool.Config()
	cfg.MaxConns = 1
	single, err := pgxpool.NewWithConfig(ctx, cfg)
	if err != nil {
		t.Fatal(err)
	}
	defer single.Close()

	if err := database.WithTenant(ctx, single, a, func(pgx.Tx) error { return nil }); err != nil {
		t.Fatal(err)
	}
	tx, err := single.Begin(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = tx.Rollback(ctx) }()
	if _, err := tx.Exec(ctx, `SET LOCAL ROLE `+database.AppRole); err != nil {
		t.Fatal(err)
	}
	if n := count(t, tx, `SELECT count(*) FROM legal_entities`); n != 0 {
		t.Fatalf("reused connection leaked tenant context: sees %d rows", n)
	}
}

func TestAppRoleCannotReadSessionsOrWriteIdentity(t *testing.T) {
	pool := testdb.New(t, testdb.Options{})
	a, _ := twoTenants(t, pool)
	ctx := context.Background()

	err := database.WithTenant(ctx, pool, a, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `SELECT count(*) FROM sessions`)
		return err
	})
	if err == nil {
		t.Fatal("app role can read sessions; it must not have any grant on that table")
	}
	err = database.WithTenant(ctx, pool, a, func(tx pgx.Tx) error {
		_, err := tx.Exec(ctx, `DELETE FROM audit_logs`)
		return err
	})
	if err == nil {
		t.Fatal("app role can delete audit_logs")
	}
}

func TestWithTenantRollsBackOnError(t *testing.T) {
	pool := testdb.New(t, testdb.Options{})
	a, _ := twoTenants(t, pool)
	ctx := context.Background()
	boom := errors.New("boom")

	err := database.WithTenant(ctx, pool, a, func(tx pgx.Tx) error {
		if _, err := tx.Exec(ctx, `INSERT INTO audit_logs (tenant_id, event) VALUES ($1, 'should-rollback')`, a); err != nil {
			return err
		}
		return boom
	})
	if !errors.Is(err, boom) {
		t.Fatalf("err = %v; want boom", err)
	}
	var n int
	if err := pool.QueryRow(ctx, `SELECT count(*) FROM audit_logs WHERE event = 'should-rollback'`).Scan(&n); err != nil || n != 0 {
		t.Fatalf("write survived rollback: n=%d err=%v", n, err)
	}
}

func TestWithTenantRejectsNilTenant(t *testing.T) {
	pool := testdb.New(t, testdb.Options{})
	err := database.WithTenant(context.Background(), pool, uuid.Nil, func(pgx.Tx) error {
		t.Fatal("fn must not run without a tenant")
		return nil
	})
	if err == nil {
		t.Fatal("nil tenant accepted")
	}
}
