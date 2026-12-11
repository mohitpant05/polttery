package batches

import (
	"context"
	"errors"
	"fmt"
	"sort"
	"strings"
	"time"
	"unicode/utf8"

	"connectrpc.com/connect"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/platform/audit"
	"farmops/internal/platform/auth"
	"farmops/internal/platform/database"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
)

// Permission codes (global catalogue, migration 000003).
const (
	PermBatchesView     = "batches.view"
	PermBatchesCreate   = "batches.create"
	PermBatchesTransfer = "batches.transfer"
	PermBatchesClose    = "batches.close"
)

const (
	maxCodeLen = 64
	// Sanity bound on one placement/transfer; far above any real shed, far
	// below anything that could overflow int64 sums.
	maxQuantity = 100_000_000

	batchActive = "active"
	batchClosed = "closed"
)

var sourceTypes = map[string]struct{}{"external_supplier": {}, "own_rearing": {}}

type Service struct {
	db  database.TxBeginner
	log logging.Logger
}

var _ farmv1connect.BatchesServiceHandler = (*Service)(nil)

func NewService(db database.TxBeginner, log logging.Logger) *Service {
	return &Service{db: db, log: log.WithScope("batches")}
}

func authorize(ctx context.Context, perm string) (*auth.Principal, error) {
	p, ok := auth.PrincipalFrom(ctx)
	if !ok {
		return nil, connect.NewError(connect.CodeUnauthenticated, errors.New("authentication required"))
	}
	if !p.Has(perm) {
		return nil, connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
	}
	return p, nil
}

// authorizeAny accepts the caller if they hold ANY of perms -- for read
// endpoints that back a form another module's permission already lets this
// caller submit (e.g. eggs.collect needs the batch list to populate its
// facility-scoped batch dropdown). The facility-scope filter already applied
// below narrows the result the same way it would under batches.view; this
// only widens who may ask, never what they see.
func authorizeAny(ctx context.Context, perms ...string) (*auth.Principal, error) {
	p, ok := auth.PrincipalFrom(ctx)
	if !ok {
		return nil, connect.NewError(connect.CodeUnauthenticated, errors.New("authentication required"))
	}
	for _, perm := range perms {
		if p.Has(perm) {
			return p, nil
		}
	}
	return nil, connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
}

func (s *Service) fail(ctx context.Context, p *auth.Principal, op string, err error) error {
	var ce *connect.Error
	if errors.As(err, &ce) {
		return ce
	}
	s.log.Error(op+" failed",
		"error", err,
		"tenant_id", p.TenantID.String(),
		"correlation_id", recovery.CorrelationID(ctx),
	)
	return connect.NewError(connect.CodeInternal, errors.New("internal error"))
}

func invalid(msg string) error  { return connect.NewError(connect.CodeInvalidArgument, errors.New(msg)) }
func notFound(msg string) error { return connect.NewError(connect.CodeNotFound, errors.New(msg)) }
func failedPrecondition(msg string) error {
	return connect.NewError(connect.CodeFailedPrecondition, errors.New(msg))
}

func parseUUID(raw, field string) (uuid.UUID, error) {
	id, err := uuid.Parse(raw)
	if err != nil {
		return uuid.Nil, invalid(field + " must be a valid id")
	}
	return id, nil
}

func validQuantity(q int64) error {
	if q <= 0 {
		return invalid("quantity must be greater than zero")
	}
	if q > maxQuantity {
		return invalid(fmt.Sprintf("quantity must not exceed %d", maxQuantity))
	}
	return nil
}

// batchState is everything reconciliation needs for one batch.
type batchState struct {
	placements  []Placement
	transfers   []Transfer
	mortalities []Mortality
}

func (b batchState) live() map[uuid.UUID]int64 {
	return LiveCountByFacility(b.placements, b.transfers, b.mortalities)
}

// touches reports whether any placement or transfer row of the batch
// references a facility the caller is allowed to see. This is the single
// definition of batch visibility for restricted callers.
func (b batchState) touches(scope auth.FacilityScope) bool {
	if !scope.Restricted() {
		return true
	}
	for _, p := range b.placements {
		if scope.Allows(p.FacilityID) {
			return true
		}
	}
	for _, t := range b.transfers {
		if scope.Allows(t.FromFacilityID) || scope.Allows(t.ToFacilityID) {
			return true
		}
	}
	return false
}

// loadStates loads placements, transfers, and approved mortalities for the
// given batches, tenant scoped. The SQL only fetches rows; reconciliation
// happens in the pure functions.
func loadStates(ctx context.Context, tx pgx.Tx, tenantID uuid.UUID, batchIDs []uuid.UUID) (map[uuid.UUID]*batchState, error) {
	ids := make([]string, len(batchIDs))
	states := make(map[uuid.UUID]*batchState, len(batchIDs))
	for i, id := range batchIDs {
		ids[i] = id.String()
		states[id] = &batchState{}
	}

	rows, err := tx.Query(ctx, `
		SELECT batch_id, facility_id, quantity FROM batch_placements
		WHERE tenant_id = $1 AND batch_id = ANY($2::uuid[])
		ORDER BY placed_at, id`, tenantID, ids)
	if err != nil {
		return nil, err
	}
	for rows.Next() {
		var bid uuid.UUID
		var p Placement
		if err := rows.Scan(&bid, &p.FacilityID, &p.Quantity); err != nil {
			rows.Close()
			return nil, err
		}
		if st := states[bid]; st != nil {
			st.placements = append(st.placements, p)
		}
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}

	rows, err = tx.Query(ctx, `
		SELECT batch_id, from_facility_id, to_facility_id, quantity, status FROM batch_transfers
		WHERE tenant_id = $1 AND batch_id = ANY($2::uuid[])
		ORDER BY requested_at, id`, tenantID, ids)
	if err != nil {
		return nil, err
	}
	for rows.Next() {
		var bid uuid.UUID
		var t Transfer
		if err := rows.Scan(&bid, &t.FromFacilityID, &t.ToFacilityID, &t.Quantity, &t.Status); err != nil {
			rows.Close()
			return nil, err
		}
		if st := states[bid]; st != nil {
			st.transfers = append(st.transfers, t)
		}
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}

	// Load approved mortalities (only approved mortalities affect live counts).
	// The mortality_records table may not exist yet if migration 000005 hasn't
	// been applied (e.g. in Phase 2/3 tests). We handle this gracefully by
	// checking if the table exists first.
	var mortalityTableExists bool
	if err := tx.QueryRow(ctx, `
		SELECT EXISTS(SELECT 1 FROM information_schema.tables
		WHERE table_name = 'mortality_records')`,
	).Scan(&mortalityTableExists); err != nil {
		return nil, err
	}
	if mortalityTableExists {
		rows, err = tx.Query(ctx, `
			SELECT batch_id, facility_id, quantity FROM mortality_records
			WHERE tenant_id = $1 AND batch_id = ANY($2::uuid[]) AND status = 'approved'
			ORDER BY submitted_at, id`, tenantID, ids)
		if err != nil {
			return nil, err
		}
		for rows.Next() {
			var bid uuid.UUID
			var m Mortality
			if err := rows.Scan(&bid, &m.FacilityID, &m.Quantity); err != nil {
				rows.Close()
				return nil, err
			}
			if st := states[bid]; st != nil {
				st.mortalities = append(st.mortalities, m)
			}
		}
		rows.Close()
		if err := rows.Err(); err != nil {
			return nil, err
		}
	}

	return states, nil
}

func loadState(ctx context.Context, tx pgx.Tx, tenantID, batchID uuid.UUID) (batchState, error) {
	m, err := loadStates(ctx, tx, tenantID, []uuid.UUID{batchID})
	if err != nil {
		return batchState{}, err
	}
	return *m[batchID], nil
}

// lockBatch takes a row lock on the batch so concurrent requests/receipts/
// closes for the same batch are serialised. Every check-then-write below runs
// after this lock, which is what makes "never move more birds than exist"
// race-free.
func lockBatch(ctx context.Context, tx pgx.Tx, tenantID, batchID uuid.UUID) (code, status string, err error) {
	err = tx.QueryRow(ctx, `
		SELECT code, status FROM batches WHERE id = $1 AND tenant_id = $2 FOR UPDATE`,
		batchID, tenantID).Scan(&code, &status)
	if errors.Is(err, pgx.ErrNoRows) {
		return "", "", notFound("batch not found")
	}
	return code, status, err
}

func facilityNames(ctx context.Context, tx pgx.Tx, tenantID uuid.UUID) (map[uuid.UUID]string, error) {
	rows, err := tx.Query(ctx, `SELECT id, name FROM facilities WHERE tenant_id = $1`, tenantID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	names := map[uuid.UUID]string{}
	for rows.Next() {
		var id uuid.UUID
		var name string
		if err := rows.Scan(&id, &name); err != nil {
			return nil, err
		}
		names[id] = name
	}
	return names, rows.Err()
}

// summarize builds the API view. A restricted caller only sees counts at their
// own facilities, and the total is the sum of what they see.
func summarize(id uuid.UUID, code, status string, st batchState, names map[uuid.UUID]string, scope auth.FacilityScope) *farmv1.BatchSummary {
	out := &farmv1.BatchSummary{Id: id.String(), Code: code, Status: status, ByFacility: []*farmv1.BatchFacilityCount{}}
	for fid, n := range st.live() {
		if !scope.Allows(fid) {
			continue
		}
		out.ByFacility = append(out.ByFacility, &farmv1.BatchFacilityCount{
			FacilityId: fid.String(), FacilityName: names[fid], LiveCount: n,
		})
		out.TotalLiveCount += n
	}
	sort.Slice(out.ByFacility, func(i, j int) bool {
		a, b := out.ByFacility[i], out.ByFacility[j]
		if a.FacilityName != b.FacilityName {
			return a.FacilityName < b.FacilityName
		}
		return a.FacilityId < b.FacilityId
	})
	return out
}

func (s *Service) ListBatches(ctx context.Context, _ *connect.Request[farmv1.ListBatchesRequest]) (*connect.Response[farmv1.ListBatchesResponse], error) {
	// eggs.collect/mortality.record also accepted: their forms need the
	// facility-scoped active-batch list to populate their own dropdown.
	p, err := authorizeAny(ctx, PermBatchesView, "eggs.collect", "mortality.record")
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListBatchesResponse{Batches: []*farmv1.BatchSummary{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		// Visible: any placement or transfer row of the batch references an
		// assigned facility (same rule as batchState.touches).
		rows, err := tx.Query(ctx, `
			SELECT b.id, b.code, b.status
			FROM batches b
			WHERE b.tenant_id = $1
			  AND (NOT $2::bool
			       OR EXISTS (SELECT 1 FROM batch_placements bp
			                  WHERE bp.tenant_id = b.tenant_id AND bp.batch_id = b.id
			                    AND bp.facility_id = ANY($3::uuid[]))
			       OR EXISTS (SELECT 1 FROM batch_transfers bt
			                  WHERE bt.tenant_id = b.tenant_id AND bt.batch_id = b.id
			                    AND (bt.from_facility_id = ANY($3::uuid[]) OR bt.to_facility_id = ANY($3::uuid[]))))
			ORDER BY b.created_at, b.code`,
			p.TenantID, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		type head struct {
			id           uuid.UUID
			code, status string
		}
		var heads []head
		for rows.Next() {
			var h head
			if err := rows.Scan(&h.id, &h.code, &h.status); err != nil {
				rows.Close()
				return err
			}
			heads = append(heads, h)
		}
		rows.Close()
		if err := rows.Err(); err != nil {
			return err
		}
		if len(heads) == 0 {
			return nil
		}
		ids := make([]uuid.UUID, len(heads))
		for i, h := range heads {
			ids[i] = h.id
		}
		states, err := loadStates(ctx, tx, p.TenantID, ids)
		if err != nil {
			return err
		}
		names, err := facilityNames(ctx, tx, p.TenantID)
		if err != nil {
			return err
		}
		for _, h := range heads {
			out.Batches = append(out.Batches, summarize(h.id, h.code, h.status, *states[h.id], names, scope))
		}
		return nil
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list batches", err)
	}
	return connect.NewResponse(out), nil
}

func (s *Service) CreateBatch(ctx context.Context, req *connect.Request[farmv1.CreateBatchRequest]) (*connect.Response[farmv1.CreateBatchResponse], error) {
	p, err := authorize(ctx, PermBatchesCreate)
	if err != nil {
		return nil, err
	}
	code := strings.TrimSpace(req.Msg.GetCode())
	if code == "" {
		return nil, invalid("code is required")
	}
	if utf8.RuneCountInString(code) > maxCodeLen {
		return nil, invalid("code is too long")
	}
	sourceType := req.Msg.GetSourceType()
	if _, ok := sourceTypes[sourceType]; !ok {
		return nil, invalid("source_type is not a recognised type")
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	qty := req.Msg.GetQuantity()
	if err := validQuantity(qty); err != nil {
		return nil, err
	}

	var summary *farmv1.BatchSummary
	// The batch row, its first placement and the audit row share this one
	// transaction: a batch never exists without birds, nor birds without a batch.
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}
		var facilityName string
		err = tx.QueryRow(ctx, `SELECT name FROM facilities WHERE id = $1 AND tenant_id = $2`,
			facilityID, p.TenantID).Scan(&facilityName)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("facility not found")
		}
		if err != nil {
			return err
		}

		var batchID uuid.UUID
		err = tx.QueryRow(ctx, `
			INSERT INTO batches (tenant_id, code, source_type) VALUES ($1, $2, $3) RETURNING id`,
			p.TenantID, code, sourceType).Scan(&batchID)
		var pgErr *pgconn.PgError
		if errors.As(err, &pgErr) && pgErr.Code == "23505" {
			return connect.NewError(connect.CodeAlreadyExists, errors.New("a batch with this code already exists"))
		}
		if err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO batch_placements (tenant_id, batch_id, facility_id, quantity, placed_by)
			VALUES ($1, $2, $3, $4, $5)`, p.TenantID, batchID, facilityID, qty, p.UserID); err != nil {
			return err
		}
		if err := audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "batches.batch_created",
			Metadata: map[string]any{
				"batch_id": batchID.String(), "code": code, "source_type": sourceType,
				"facility_id": facilityID.String(), "quantity": qty,
			},
		}); err != nil {
			return err
		}
		st := batchState{placements: []Placement{{FacilityID: facilityID, Quantity: qty}}}
		summary = summarize(batchID, code, batchActive, st, map[uuid.UUID]string{facilityID: facilityName}, scope)
		return nil
	})
	if err != nil {
		return nil, s.fail(ctx, p, "create batch", err)
	}
	return connect.NewResponse(&farmv1.CreateBatchResponse{Batch: summary}), nil
}

func (s *Service) RequestBatchTransfer(ctx context.Context, req *connect.Request[farmv1.RequestBatchTransferRequest]) (*connect.Response[farmv1.RequestBatchTransferResponse], error) {
	p, err := authorize(ctx, PermBatchesTransfer)
	if err != nil {
		return nil, err
	}
	batchID, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
	if err != nil {
		return nil, err
	}
	fromID, err := parseUUID(req.Msg.GetFromFacilityId(), "from_facility_id")
	if err != nil {
		return nil, err
	}
	toID, err := parseUUID(req.Msg.GetToFacilityId(), "to_facility_id")
	if err != nil {
		return nil, err
	}
	if fromID == toID {
		return nil, invalid("from_facility_id and to_facility_id must differ")
	}
	qty := req.Msg.GetQuantity()
	if err := validQuantity(qty); err != nil {
		return nil, err
	}

	var transferID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(fromID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}
		_, status, err := lockBatch(ctx, tx, p.TenantID, batchID)
		if err != nil {
			return err
		}
		if status != batchActive {
			return failedPrecondition("batch is closed")
		}
		var one int
		err = tx.QueryRow(ctx, `SELECT 1 FROM facilities WHERE id = $1 AND tenant_id = $2`, toID, p.TenantID).Scan(&one)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("destination facility not found")
		}
		if err != nil {
			return err
		}
		st, err := loadState(ctx, tx, p.TenantID, batchID)
		if err != nil {
			return err
		}
		if have := st.live()[fromID]; qty > have {
			return invalid(fmt.Sprintf("cannot transfer %d birds: only %d live in the source facility for this batch", qty, have))
		}
		if err := tx.QueryRow(ctx, `
			INSERT INTO batch_transfers (tenant_id, batch_id, from_facility_id, to_facility_id, quantity, requested_by)
			VALUES ($1, $2, $3, $4, $5, $6) RETURNING id`,
			p.TenantID, batchID, fromID, toID, qty, p.UserID).Scan(&transferID); err != nil {
			return err
		}
		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "batches.transfer_requested",
			Metadata: map[string]any{
				"transfer_id": transferID.String(), "batch_id": batchID.String(),
				"from_facility_id": fromID.String(), "to_facility_id": toID.String(), "quantity": qty,
			},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "request batch transfer", err)
	}
	return connect.NewResponse(&farmv1.RequestBatchTransferResponse{TransferId: transferID.String()}), nil
}

func (s *Service) ReceiveBatchTransfer(ctx context.Context, req *connect.Request[farmv1.ReceiveBatchTransferRequest]) (*connect.Response[farmv1.ReceiveBatchTransferResponse], error) {
	p, err := authorize(ctx, PermBatchesTransfer)
	if err != nil {
		return nil, err
	}
	transferID, err := parseUUID(req.Msg.GetTransferId(), "transfer_id")
	if err != nil {
		return nil, err
	}

	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		// Unlocked read to learn the batch (to lock it) and the endpoints. The
		// quantity/batch/facility columns are immutable (no UPDATE grant), so
		// they cannot change under us; status is re-read after the lock.
		var batchID, fromID, toID uuid.UUID
		var qty int64
		err = tx.QueryRow(ctx, `
			SELECT batch_id, from_facility_id, to_facility_id, quantity
			FROM batch_transfers WHERE id = $1 AND tenant_id = $2`,
			transferID, p.TenantID).Scan(&batchID, &fromID, &toID, &qty)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("transfer not found")
		}
		if err != nil {
			return err
		}
		// A restricted caller who is assigned to neither end cannot see this
		// transfer at all; one assigned only to the source can see it but
		// cannot receive into a shed they are not assigned to.
		if scope.Restricted() && !scope.Allows(fromID) && !scope.Allows(toID) {
			return notFound("transfer not found")
		}
		if !scope.Allows(toID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		_, batchStatus, err := lockBatch(ctx, tx, p.TenantID, batchID)
		if err != nil {
			return err
		}
		var status string
		if err := tx.QueryRow(ctx, `SELECT status FROM batch_transfers WHERE id = $1 AND tenant_id = $2`,
			transferID, p.TenantID).Scan(&status); err != nil {
			return err
		}
		if status != StatusRequested {
			return failedPrecondition("transfer is not awaiting receipt (status: " + status + ")")
		}
		if batchStatus != batchActive {
			return failedPrecondition("batch is closed")
		}
		// Re-check under the batch lock: other transfers may have been received
		// since this one was requested, and requests do not reserve birds.
		st, err := loadState(ctx, tx, p.TenantID, batchID)
		if err != nil {
			return err
		}
		if have := st.live()[fromID]; qty > have {
			return failedPrecondition(fmt.Sprintf("source facility now has only %d live birds for this batch; cannot receive %d", have, qty))
		}
		tag, err := tx.Exec(ctx, `
			UPDATE batch_transfers
			SET status = 'received', received_by = $3, received_at = now()
			WHERE id = $1 AND tenant_id = $2 AND status = 'requested'`,
			transferID, p.TenantID, p.UserID)
		if err != nil {
			return err
		}
		if tag.RowsAffected() != 1 {
			return failedPrecondition("transfer is not awaiting receipt")
		}
		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "batches.transfer_received",
			Metadata: map[string]any{
				"transfer_id": transferID.String(), "batch_id": batchID.String(),
				"from_facility_id": fromID.String(), "to_facility_id": toID.String(), "quantity": qty,
			},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "receive batch transfer", err)
	}
	return connect.NewResponse(&farmv1.ReceiveBatchTransferResponse{}), nil
}

// CloseBatch deliberately REFUSES to close a batch that still has live birds
// anywhere. Closure is a real lifecycle event (AGENTS.md batch_closures), and
// bird depletion (mortality, sales) is not modelled yet, so a closure with
// birds remaining would silently discard them from every count. Consequence
// for this phase: since nothing can reduce a batch's live count yet, CloseBatch
// can only succeed for a batch that already has zero live birds.
func (s *Service) CloseBatch(ctx context.Context, req *connect.Request[farmv1.CloseBatchRequest]) (*connect.Response[farmv1.CloseBatchResponse], error) {
	p, err := authorize(ctx, PermBatchesClose)
	if err != nil {
		return nil, err
	}
	batchID, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
	if err != nil {
		return nil, err
	}

	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		code, status, err := lockBatch(ctx, tx, p.TenantID, batchID)
		if err != nil {
			return err
		}
		st, err := loadState(ctx, tx, p.TenantID, batchID)
		if err != nil {
			return err
		}
		if !st.touches(scope) {
			return notFound("batch not found")
		}
		if status == batchClosed {
			return failedPrecondition("batch is already closed")
		}
		if total := TotalLiveCount(st.placements, st.transfers, st.mortalities); total != 0 {
			if scope.Restricted() {
				// Do not disclose counts at facilities outside the caller's scope.
				return failedPrecondition("batch still has live birds and cannot be closed")
			}
			return failedPrecondition(fmt.Sprintf("batch still has %d live birds and cannot be closed", total))
		}
		tag, err := tx.Exec(ctx, `
			UPDATE batches SET status = 'closed', closed_at = now()
			WHERE id = $1 AND tenant_id = $2 AND status = 'active'`, batchID, p.TenantID)
		if err != nil {
			return err
		}
		if tag.RowsAffected() != 1 {
			return failedPrecondition("batch is already closed")
		}
		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "batches.batch_closed",
			Metadata: map[string]any{"batch_id": batchID.String(), "code": code},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "close batch", err)
	}
	return connect.NewResponse(&farmv1.CloseBatchResponse{}), nil
}

// ListPendingTransfers returns the transfers waiting for THIS caller to act
// on: status 'requested' and a destination the caller may receive into. It
// uses the same rule as ReceiveBatchTransfer (destination in scope), so every
// row returned is one the caller is actually permitted to receive. An
// unrestricted caller sees every pending transfer in the tenant. Read-only.
func (s *Service) ListPendingTransfers(ctx context.Context, _ *connect.Request[farmv1.ListPendingTransfersRequest]) (*connect.Response[farmv1.ListPendingTransfersResponse], error) {
	p, err := authorize(ctx, PermBatchesTransfer)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListPendingTransfersResponse{Transfers: []*farmv1.PendingTransfer{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		rows, err := tx.Query(ctx, `
			SELECT t.id::text, t.batch_id::text, b.code,
			       t.from_facility_id::text, ff.name,
			       t.to_facility_id::text, tf.name,
			       t.quantity, u.display_name, t.requested_at
			FROM batch_transfers t
			JOIN batches b     ON b.id = t.batch_id AND b.tenant_id = t.tenant_id
			JOIN facilities ff ON ff.id = t.from_facility_id AND ff.tenant_id = t.tenant_id
			JOIN facilities tf ON tf.id = t.to_facility_id AND tf.tenant_id = t.tenant_id
			JOIN users u       ON u.id = t.requested_by
			WHERE t.tenant_id = $1
			  AND t.status = 'requested'
			  AND (NOT $2::bool OR t.to_facility_id = ANY($3::uuid[]))
			ORDER BY t.requested_at, t.id`,
			p.TenantID, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var tr farmv1.PendingTransfer
			var requestedAt time.Time
			if err := rows.Scan(&tr.Id, &tr.BatchId, &tr.BatchCode,
				&tr.FromFacilityId, &tr.FromFacilityName,
				&tr.ToFacilityId, &tr.ToFacilityName,
				&tr.Quantity, &tr.RequestedByName, &requestedAt); err != nil {
				return err
			}
			tr.RequestedAt = requestedAt.UTC().Format(time.RFC3339)
			out.Transfers = append(out.Transfers, &tr)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list pending transfers", err)
	}
	return connect.NewResponse(out), nil
}
