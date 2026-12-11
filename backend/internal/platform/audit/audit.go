// Package audit writes append-only audit_logs rows. Metadata must never
// contain secrets, tokens, passwords, or raw credentials.
package audit

import (
	"context"
	"encoding/json"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgconn"
)

// Execer is satisfied by *pgxpool.Pool and pgx.Tx.
type Execer interface {
	Exec(ctx context.Context, sql string, args ...any) (pgconn.CommandTag, error)
}

type Entry struct {
	// TenantID / UserID are nil when unknown (e.g. failed login for a
	// non-existent account).
	TenantID *uuid.UUID
	UserID   *uuid.UUID
	Event    string
	Metadata map[string]any
}

func Record(ctx context.Context, db Execer, e Entry) error {
	meta := e.Metadata
	if meta == nil {
		meta = map[string]any{}
	}
	raw, err := json.Marshal(meta)
	if err != nil {
		return fmt.Errorf("audit: marshal metadata: %w", err)
	}
	if _, err := db.Exec(ctx,
		`INSERT INTO audit_logs (tenant_id, user_id, event, metadata) VALUES ($1, $2, $3, $4)`,
		e.TenantID, e.UserID, e.Event, raw); err != nil {
		return fmt.Errorf("audit: insert: %w", err)
	}
	return nil
}
