// Package auth resolves who is calling and for which tenant. The tenant and
// user always come from a server-side session, never from request fields.
package auth

import (
	"context"
	"errors"
	"fmt"
	"sort"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
)

// Principal is the authenticated caller for the current request.
type Principal struct {
	UserID      uuid.UUID
	TenantID    uuid.UUID
	DisplayName string
	TenantName  string
	CSRFToken   string
	permissions map[string]struct{}
}

// Has reports whether the principal holds the permission code.
func (p *Principal) Has(code string) bool {
	_, ok := p.permissions[code]
	return ok
}

// Permissions returns the permission codes, sorted for stable output.
func (p *Principal) Permissions() []string {
	out := make([]string, 0, len(p.permissions))
	for c := range p.permissions {
		out = append(out, c)
	}
	sort.Strings(out)
	return out
}

type principalKey struct{}

func WithPrincipal(ctx context.Context, p *Principal) context.Context {
	return context.WithValue(ctx, principalKey{}, p)
}

// PrincipalFrom returns the authenticated principal, if the request has one.
func PrincipalFrom(ctx context.Context) (*Principal, bool) {
	p, ok := ctx.Value(principalKey{}).(*Principal)
	return p, ok && p != nil
}

// DB is the privileged-connection subset used for pre-tenant lookups.
type DB interface {
	Exec(ctx context.Context, sql string, args ...any) (pgconn.CommandTag, error)
	Query(ctx context.Context, sql string, args ...any) (pgx.Rows, error)
	QueryRow(ctx context.Context, sql string, args ...any) pgx.Row
}

// Permissions are resolved only through the caller's membership in tenantID,
// and only from roles that belong to that same tenant (the user_roles table
// does not itself prevent a cross-tenant role link, so the join does).
const permissionsQuery = `
SELECT DISTINCT p.code
FROM tenant_memberships m
JOIN user_roles ur        ON ur.tenant_membership_id = m.id
JOIN roles r              ON r.id = ur.role_id AND r.tenant_id = m.tenant_id
JOIN role_permissions rp  ON rp.role_id = r.id
JOIN permissions p        ON p.id = rp.permission_id
WHERE m.user_id = $1 AND m.tenant_id = $2
ORDER BY p.code`

// LoadPermissions returns the sorted permission codes for user in tenant.
func LoadPermissions(ctx context.Context, db DB, userID, tenantID uuid.UUID) ([]string, error) {
	rows, err := db.Query(ctx, permissionsQuery, userID, tenantID)
	if err != nil {
		return nil, fmt.Errorf("auth: load permissions: %w", err)
	}
	defer rows.Close()
	codes := []string{}
	for rows.Next() {
		var c string
		if err := rows.Scan(&c); err != nil {
			return nil, fmt.Errorf("auth: scan permission: %w", err)
		}
		codes = append(codes, c)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("auth: load permissions: %w", err)
	}
	return codes, nil
}

// Role names the user holds in tenantID, via the same tenant-scoped join as
// LoadPermissions. Display/navigation only -- never an authorization check.
const rolesQuery = `
SELECT DISTINCT r.name
FROM tenant_memberships m
JOIN user_roles ur ON ur.tenant_membership_id = m.id
JOIN roles r        ON r.id = ur.role_id AND r.tenant_id = m.tenant_id
WHERE m.user_id = $1 AND m.tenant_id = $2
ORDER BY r.name`

// LoadRoles returns the sorted role names for user in tenant.
func LoadRoles(ctx context.Context, db DB, userID, tenantID uuid.UUID) ([]string, error) {
	rows, err := db.Query(ctx, rolesQuery, userID, tenantID)
	if err != nil {
		return nil, fmt.Errorf("auth: load roles: %w", err)
	}
	defer rows.Close()
	names := []string{}
	for rows.Next() {
		var n string
		if err := rows.Scan(&n); err != nil {
			return nil, fmt.Errorf("auth: scan role: %w", err)
		}
		names = append(names, n)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("auth: load roles: %w", err)
	}
	return names, nil
}

var errNoMembership = errors.New("auth: user has no membership in session tenant")

// LoadPrincipal builds the principal for a validated session. It re-checks
// that the user is still a member of the session's tenant, so removing a
// membership takes effect immediately even if the session row is still live.
func LoadPrincipal(ctx context.Context, db DB, userID, tenantID uuid.UUID, csrfToken string) (*Principal, error) {
	p := &Principal{UserID: userID, TenantID: tenantID, CSRFToken: csrfToken}
	err := db.QueryRow(ctx, `
		SELECT u.display_name, t.name
		FROM tenant_memberships m
		JOIN users u   ON u.id = m.user_id
		JOIN tenants t ON t.id = m.tenant_id
		WHERE m.user_id = $1 AND m.tenant_id = $2`, userID, tenantID).
		Scan(&p.DisplayName, &p.TenantName)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil, errNoMembership
	}
	if err != nil {
		return nil, fmt.Errorf("auth: load principal: %w", err)
	}
	codes, err := LoadPermissions(ctx, db, userID, tenantID)
	if err != nil {
		return nil, err
	}
	p.permissions = make(map[string]struct{}, len(codes))
	for _, c := range codes {
		p.permissions[c] = struct{}{}
	}
	return p, nil
}

// IsNoMembership reports whether err means the user lost membership.
func IsNoMembership(err error) bool { return errors.Is(err, errNoMembership) }
