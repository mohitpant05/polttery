package auth

import (
	"context"
	"errors"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
)

// ScopeTypeFacility is the user_assignments.scope_type for facility scope.
const ScopeTypeFacility = "facility"

// AssignedFacilityIDs returns the facility ids this membership is explicitly
// assigned to. An EMPTY result means unrestricted tenant-wide scope (this is
// the Owner/Admin convention: nobody seeds assignment rows for them) -- it
// does NOT mean "assigned to nothing", callers must treat empty as "no
// restriction", never as "deny everything".
//
// Because empty means unrestricted, this fails CLOSED on bad data: an
// assignment row whose scope_id is not a valid UUID returns an error rather
// than being skipped (skipping could turn a restricted user into an
// unrestricted one).
//
// It must be called inside a database.WithTenant transaction: user_assignments
// is RLS-protected tenant data, so tx is already scoped to the tenant.
func AssignedFacilityIDs(ctx context.Context, tx pgx.Tx, membershipID uuid.UUID) ([]uuid.UUID, error) {
	rows, err := tx.Query(ctx, `
		SELECT scope_id
		FROM user_assignments
		WHERE tenant_membership_id = $1 AND scope_type = $2
		ORDER BY scope_id`, membershipID, ScopeTypeFacility)
	if err != nil {
		return nil, fmt.Errorf("auth: load facility assignments: %w", err)
	}
	defer rows.Close()
	ids := []uuid.UUID{}
	for rows.Next() {
		var raw string
		if err := rows.Scan(&raw); err != nil {
			return nil, fmt.Errorf("auth: scan facility assignment: %w", err)
		}
		id, err := uuid.Parse(raw)
		if err != nil {
			return nil, fmt.Errorf("auth: malformed facility assignment scope_id %q: %w", raw, err)
		}
		ids = append(ids, id)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("auth: load facility assignments: %w", err)
	}
	return ids, nil
}

// FacilityScope wraps an AssignedFacilityIDs result with the empty-means-
// unrestricted convention so callers cannot get it backwards.
type FacilityScope []uuid.UUID

// Restricted reports whether the caller is limited to specific facilities.
func (s FacilityScope) Restricted() bool { return len(s) > 0 }

// Allows reports whether the caller may act on facility id.
func (s FacilityScope) Allows(id uuid.UUID) bool {
	if !s.Restricted() {
		return true
	}
	for _, a := range s {
		if a == id {
			return true
		}
	}
	return false
}

// Strings returns the ids as text, for binding to a `$n::uuid[]` parameter.
func (s FacilityScope) Strings() []string {
	out := make([]string, len(s))
	for i, id := range s {
		out[i] = id.String()
	}
	return out
}

// AssignedFacilityIDsFor resolves the principal's membership in its tenant
// (same user+tenant join shape as LoadPrincipal) and returns its facility
// assignments. Same contract and same WithTenant requirement as
// AssignedFacilityIDs.
func AssignedFacilityIDsFor(ctx context.Context, tx pgx.Tx, p *Principal) (FacilityScope, error) {
	var membershipID uuid.UUID
	err := tx.QueryRow(ctx, `
		SELECT id FROM tenant_memberships
		WHERE user_id = $1 AND tenant_id = $2`, p.UserID, p.TenantID).Scan(&membershipID)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil, errNoMembership
	}
	if err != nil {
		return nil, fmt.Errorf("auth: load membership: %w", err)
	}
	ids, err := AssignedFacilityIDs(ctx, tx, membershipID)
	if err != nil {
		return nil, err
	}
	return FacilityScope(ids), nil
}
