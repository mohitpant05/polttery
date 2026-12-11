package database

import (
	"context"
	"errors"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
)

// AppRole is the non-superuser, non-BYPASSRLS role (created by migration
// 000002) that tenant-scoped transactions run as. Superusers and table owners
// bypass RLS, so without switching to this role the policies would be inert.
const AppRole = "farmops_app"

// TxBeginner is satisfied by *pgxpool.Pool.
type TxBeginner interface {
	Begin(ctx context.Context) (pgx.Tx, error)
}

// WithTenant runs fn in a transaction that is restricted to tenantID: it drops
// to AppRole and sets app.tenant_id for the transaction only (both are
// transaction-local, so nothing leaks to the next user of the pooled
// connection). fn's error rolls the transaction back; nil commits.
//
// This is the only sanctioned way to touch tenant-owned tables from request
// handlers. Queries inside fn must still filter on tenant_id explicitly; RLS is
// the safety net, not the primary control.
func WithTenant(ctx context.Context, db TxBeginner, tenantID uuid.UUID, fn func(tx pgx.Tx) error) error {
	if tenantID == uuid.Nil {
		return errors.New("database: WithTenant requires a tenant id")
	}
	tx, err := db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin tenant tx: %w", err)
	}
	// Rollback after a successful Commit is a harmless no-op.
	defer func() { _ = tx.Rollback(ctx) }()

	// SET LOCAL cannot take bind parameters, hence set_config(..., is_local=true).
	// The role name is a package constant, never user input.
	if _, err := tx.Exec(ctx, "SET LOCAL ROLE "+AppRole); err != nil {
		return fmt.Errorf("set local role: %w", err)
	}
	if _, err := tx.Exec(ctx, "SELECT set_config('app.tenant_id', $1, true)", tenantID.String()); err != nil {
		return fmt.Errorf("set tenant context: %w", err)
	}
	if err := fn(tx); err != nil {
		return err
	}
	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("commit tenant tx: %w", err)
	}
	return nil
}
