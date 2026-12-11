package auth_test

import (
	"context"
	"testing"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

	"farmops/internal/platform/auth"
	"farmops/internal/platform/database"
	"farmops/internal/platform/testdb"
)

func TestFacilityScope(t *testing.T) {
	a, b := uuid.New(), uuid.New()
	var none auth.FacilityScope
	if none.Restricted() || !none.Allows(a) {
		t.Fatal("empty scope must be unrestricted and allow everything")
	}
	s := auth.FacilityScope{a}
	if !s.Restricted() || !s.Allows(a) || s.Allows(b) {
		t.Fatal("restricted scope must allow only its own facilities")
	}
}

func TestAssignedFacilityIDs(t *testing.T) {
	pool := testdb.New(t, testdb.Options{})
	ctx := context.Background()

	var tenantA, tenantB, userID, otherUserID, memA, memOther, memB uuid.UUID
	must := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	must(pool.QueryRow(ctx, `INSERT INTO tenants (name) VALUES ('A') RETURNING id`).Scan(&tenantA))
	must(pool.QueryRow(ctx, `INSERT INTO tenants (name) VALUES ('B') RETURNING id`).Scan(&tenantB))
	must(pool.QueryRow(ctx, `INSERT INTO users (email, password_hash, display_name) VALUES ('u@x.test','h','U') RETURNING id`).Scan(&userID))
	must(pool.QueryRow(ctx, `INSERT INTO users (email, password_hash, display_name) VALUES ('o@x.test','h','O') RETURNING id`).Scan(&otherUserID))
	must(pool.QueryRow(ctx, `INSERT INTO tenant_memberships (tenant_id, user_id) VALUES ($1,$2) RETURNING id`, tenantA, userID).Scan(&memA))
	must(pool.QueryRow(ctx, `INSERT INTO tenant_memberships (tenant_id, user_id) VALUES ($1,$2) RETURNING id`, tenantA, otherUserID).Scan(&memOther))
	must(pool.QueryRow(ctx, `INSERT INTO tenant_memberships (tenant_id, user_id) VALUES ($1,$2) RETURNING id`, tenantB, userID).Scan(&memB))

	f1, f2, fOther, fB := uuid.New(), uuid.New(), uuid.New(), uuid.New()
	assign := func(tenant, mem uuid.UUID, scopeType, scopeID string) {
		t.Helper()
		_, err := pool.Exec(ctx, `INSERT INTO user_assignments (tenant_id, tenant_membership_id, scope_type, scope_id) VALUES ($1,$2,$3,$4)`,
			tenant, mem, scopeType, scopeID)
		must(err)
	}
	assign(tenantA, memA, "facility", f1.String())
	assign(tenantA, memA, "facility", f2.String())
	assign(tenantA, memA, "farm", uuid.NewString()) // other scope types are ignored
	assign(tenantA, memOther, "facility", fOther.String())
	assign(tenantB, memB, "facility", fB.String()) // same user, different tenant

	t.Run("returns only this membership's facility assignments", func(t *testing.T) {
		var got []uuid.UUID
		err := database.WithTenant(ctx, pool, tenantA, func(tx pgx.Tx) error {
			var err error
			got, err = auth.AssignedFacilityIDs(ctx, tx, memA)
			return err
		})
		must(err)
		if len(got) != 2 || !contains(got, f1) || !contains(got, f2) {
			t.Fatalf("got %v; want exactly %v and %v", got, f1, f2)
		}
	})

	t.Run("no assignments means empty, i.e. unrestricted", func(t *testing.T) {
		var mem uuid.UUID
		var uid uuid.UUID
		must(pool.QueryRow(ctx, `INSERT INTO users (email, password_hash, display_name) VALUES ('own@x.test','h','Own') RETURNING id`).Scan(&uid))
		must(pool.QueryRow(ctx, `INSERT INTO tenant_memberships (tenant_id, user_id) VALUES ($1,$2) RETURNING id`, tenantA, uid).Scan(&mem))
		var scope auth.FacilityScope
		err := database.WithTenant(ctx, pool, tenantA, func(tx pgx.Tx) error {
			var err error
			scope, err = auth.AssignedFacilityIDsFor(ctx, tx, &auth.Principal{UserID: uid, TenantID: tenantA})
			return err
		})
		must(err)
		if scope.Restricted() {
			t.Fatalf("membership with no assignment rows must be unrestricted; got %v", scope)
		}
	})

	t.Run("tenant context hides another tenant's assignments", func(t *testing.T) {
		// memB belongs to tenant B; asking for it while scoped to A sees nothing
		// (RLS), which the caller would read as unrestricted -- which is why the
		// membership id is always derived from the session, never from input.
		var got []uuid.UUID
		err := database.WithTenant(ctx, pool, tenantA, func(tx pgx.Tx) error {
			var err error
			got, err = auth.AssignedFacilityIDs(ctx, tx, memB)
			return err
		})
		must(err)
		if len(got) != 0 {
			t.Fatalf("tenant A context read tenant B's assignments: %v", got)
		}
	})

	t.Run("AssignedFacilityIDsFor resolves the membership for user+tenant", func(t *testing.T) {
		var forA, forB auth.FacilityScope
		must(database.WithTenant(ctx, pool, tenantA, func(tx pgx.Tx) error {
			var err error
			forA, err = auth.AssignedFacilityIDsFor(ctx, tx, &auth.Principal{UserID: userID, TenantID: tenantA})
			return err
		}))
		must(database.WithTenant(ctx, pool, tenantB, func(tx pgx.Tx) error {
			var err error
			forB, err = auth.AssignedFacilityIDsFor(ctx, tx, &auth.Principal{UserID: userID, TenantID: tenantB})
			return err
		}))
		if len(forA) != 2 || len(forB) != 1 || forB[0] != fB {
			t.Fatalf("forA=%v forB=%v", forA, forB)
		}
	})

	t.Run("a user with no membership in the tenant is an error, not unrestricted", func(t *testing.T) {
		err := database.WithTenant(ctx, pool, tenantB, func(tx pgx.Tx) error {
			_, err := auth.AssignedFacilityIDsFor(ctx, tx, &auth.Principal{UserID: otherUserID, TenantID: tenantB})
			return err
		})
		if err == nil {
			t.Fatal("missing membership must fail closed")
		}
	})

	t.Run("a malformed assignment fails closed instead of being skipped", func(t *testing.T) {
		assign(tenantA, memA, "facility", "not-a-uuid")
		err := database.WithTenant(ctx, pool, tenantA, func(tx pgx.Tx) error {
			_, err := auth.AssignedFacilityIDs(ctx, tx, memA)
			return err
		})
		if err == nil {
			t.Fatal("malformed scope_id must return an error")
		}
	})
}

func contains(ids []uuid.UUID, id uuid.UUID) bool {
	for _, x := range ids {
		if x == id {
			return true
		}
	}
	return false
}
