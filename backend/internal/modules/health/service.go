package health

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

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

// Permission codes (global catalogue, migration 000005).
const (
	PermFeedView           = "feed.view"
	PermFeedReceive        = "feed.receive"
	PermFeedIssue          = "feed.issue"
	PermFeedConsume        = "feed.consume"
	PermHealthView         = "health.view"
	PermVaccinationRecord  = "vaccination.record"
	PermMortalityRecord    = "mortality.record"
	PermMortalityApprove   = "mortality.approve"
)

const maxQuantity = 100_000_000

type FeedHealthService struct {
	db  database.TxBeginner
	log logging.Logger
}

var _ farmv1connect.FeedHealthServiceHandler = (*FeedHealthService)(nil)

func NewFeedHealthService(db database.TxBeginner, log logging.Logger) *FeedHealthService {
	return &FeedHealthService{db: db, log: log.WithScope("feed_health")}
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

// authorizeAny accepts the caller if they hold ANY of perms -- a submitter
// needs to see their own submissions' status, not just an approver viewing
// everyone's. This only widens who may ask, never what they see.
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

func (s *FeedHealthService) fail(ctx context.Context, p *auth.Principal, op string, err error) error {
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

// --- Mortality: submit/approve/reject/list ----------------------------------

func (s *FeedHealthService) SubmitMortality(ctx context.Context, req *connect.Request[farmv1.SubmitMortalityRequest]) (*connect.Response[farmv1.SubmitMortalityResponse], error) {
	p, err := authorize(ctx, PermMortalityRecord)
	if err != nil {
		return nil, err
	}
	batchID, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
	if err != nil {
		return nil, err
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	qty := req.Msg.GetQuantity()
	if err := validQuantity(qty); err != nil {
		return nil, err
	}
	cause := strings.TrimSpace(req.Msg.GetCause())

	var recordID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		// Verify facility and batch exist
		var exists bool
		if err := tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM facilities WHERE id = $1 AND tenant_id = $2)`,
			facilityID, p.TenantID).Scan(&exists); err != nil {
			return err
		}
		if !exists {
			return notFound("facility not found")
		}
		var batchStatus string
		err = tx.QueryRow(ctx, `SELECT status FROM batches WHERE id = $1 AND tenant_id = $2`,
			batchID, p.TenantID).Scan(&batchStatus)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("batch not found")
		}
		if err != nil {
			return err
		}
		if batchStatus != "active" {
			return failedPrecondition("batch is not active")
		}

		var causeArg *string
		if cause != "" {
			causeArg = &cause
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO mortality_records (tenant_id, batch_id, facility_id, quantity, cause, submitted_by)
			VALUES ($1, $2, $3, $4, $5, $6) RETURNING id`,
			p.TenantID, batchID, facilityID, qty, causeArg, p.UserID).Scan(&recordID)
		if err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "mortality.submitted",
			Metadata: map[string]any{
				"record_id":   recordID.String(),
				"batch_id":    batchID.String(),
				"facility_id": facilityID.String(),
				"quantity":    qty,
			},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "submit mortality", err)
	}
	return connect.NewResponse(&farmv1.SubmitMortalityResponse{Id: recordID.String()}), nil
}

func (s *FeedHealthService) ApproveMortality(ctx context.Context, req *connect.Request[farmv1.ApproveMortalityRequest]) (*connect.Response[farmv1.ApproveMortalityResponse], error) {
	p, err := authorize(ctx, PermMortalityApprove)
	if err != nil {
		return nil, err
	}
	recordID, err := parseUUID(req.Msg.GetId(), "id")
	if err != nil {
		return nil, err
	}

	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}

		var facilityID uuid.UUID
		var status string
		var submittedBy uuid.UUID
		err = tx.QueryRow(ctx, `
			SELECT facility_id, status, submitted_by FROM mortality_records
			WHERE id = $1 AND tenant_id = $2 FOR UPDATE`,
			recordID, p.TenantID).Scan(&facilityID, &status, &submittedBy)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("mortality record not found")
		}
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}
		if status != "submitted" {
			return failedPrecondition("record is not in 'submitted' status")
		}

		// Separation of duties: submitter cannot approve their own submission
		if submittedBy == p.UserID {
			return connect.NewError(connect.CodePermissionDenied, errors.New("cannot approve your own mortality submission"))
		}

		now := time.Now().UTC()
		if _, err := tx.Exec(ctx, `
			UPDATE mortality_records SET status = 'approved', reviewed_by = $1, reviewed_at = $2
			WHERE id = $3 AND tenant_id = $4`,
			p.UserID, now, recordID, p.TenantID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "mortality.approved",
			Metadata: map[string]any{"record_id": recordID.String()},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "approve mortality", err)
	}
	return connect.NewResponse(&farmv1.ApproveMortalityResponse{}), nil
}

func (s *FeedHealthService) RejectMortality(ctx context.Context, req *connect.Request[farmv1.RejectMortalityRequest]) (*connect.Response[farmv1.RejectMortalityResponse], error) {
	p, err := authorize(ctx, PermMortalityApprove)
	if err != nil {
		return nil, err
	}
	recordID, err := parseUUID(req.Msg.GetId(), "id")
	if err != nil {
		return nil, err
	}
	reason := strings.TrimSpace(req.Msg.GetReason())

	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}

		var facilityID uuid.UUID
		var status string
		var submittedBy uuid.UUID
		err = tx.QueryRow(ctx, `
			SELECT facility_id, status, submitted_by FROM mortality_records
			WHERE id = $1 AND tenant_id = $2 FOR UPDATE`,
			recordID, p.TenantID).Scan(&facilityID, &status, &submittedBy)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("mortality record not found")
		}
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}
		if status != "submitted" {
			return failedPrecondition("record is not in 'submitted' status")
		}

		// Separation of duties
		if submittedBy == p.UserID {
			return connect.NewError(connect.CodePermissionDenied, errors.New("cannot reject your own mortality submission"))
		}

		now := time.Now().UTC()
		var reasonArg *string
		if reason != "" {
			reasonArg = &reason
		}
		if _, err := tx.Exec(ctx, `
			UPDATE mortality_records SET status = 'rejected', reviewed_by = $1, reviewed_at = $2, review_reason = $3
			WHERE id = $4 AND tenant_id = $5`,
			p.UserID, now, reasonArg, recordID, p.TenantID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "mortality.rejected",
			Metadata: map[string]any{"record_id": recordID.String(), "reason": reason},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "reject mortality", err)
	}
	return connect.NewResponse(&farmv1.RejectMortalityResponse{}), nil
}

func (s *FeedHealthService) ListMortality(ctx context.Context, req *connect.Request[farmv1.ListMortalityRequest]) (*connect.Response[farmv1.ListMortalityResponse], error) {
	p, err := authorizeAny(ctx, PermHealthView, PermMortalityRecord, PermMortalityApprove)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListMortalityResponse{Records: []*farmv1.MortalityRecord{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}

		var facilityFilter, batchFilter *uuid.UUID
		if req.Msg.GetFacilityId() != "" {
			fid, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
			if err != nil {
				return err
			}
			facilityFilter = &fid
		}
		if req.Msg.GetBatchId() != "" {
			bid, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
			if err != nil {
				return err
			}
			batchFilter = &bid
		}
		statusFilter := strings.TrimSpace(req.Msg.GetStatus())

		rows, err := tx.Query(ctx, `
			SELECT m.id, m.batch_id, b.code, m.facility_id, f.name,
			       m.quantity, m.cause, m.recorded_date, us.display_name, m.submitted_at,
			       m.status, ur.display_name, m.reviewed_at, m.review_reason
			FROM mortality_records m
			JOIN batches b ON b.id = m.batch_id AND b.tenant_id = m.tenant_id
			JOIN facilities f ON f.id = m.facility_id AND f.tenant_id = m.tenant_id
			JOIN users us ON us.id = m.submitted_by
			LEFT JOIN users ur ON ur.id = m.reviewed_by
			WHERE m.tenant_id = $1
			  AND ($2::uuid IS NULL OR m.facility_id = $2)
			  AND ($3::uuid IS NULL OR m.batch_id = $3)
			  AND ($4::text = '' OR m.status = $4)
			  AND (NOT $5::bool OR m.facility_id = ANY($6::uuid[]))
			ORDER BY m.submitted_at DESC, m.id
			LIMIT 200`,
			p.TenantID, facilityFilter, batchFilter, statusFilter,
			scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var r farmv1.MortalityRecord
			var cause, reviewerName, reviewReason *string
			var submittedAt time.Time
			var reviewedAt *time.Time
			var recDate time.Time
			if err := rows.Scan(
				&r.Id, &r.BatchId, &r.BatchCode, &r.FacilityId, &r.FacilityName,
				&r.Quantity, &cause, &recDate, &r.SubmittedByName, &submittedAt,
				&r.Status, &reviewerName, &reviewedAt, &reviewReason,
			); err != nil {
				return err
			}
			r.SubmittedAt = submittedAt.Format(time.RFC3339)
			r.RecordedDate = recDate.Format("2006-01-02")
			if cause != nil {
				r.Cause = *cause
			}
			if reviewerName != nil {
				r.ReviewedByName = *reviewerName
			}
			if reviewedAt != nil {
				r.ReviewedAt = reviewedAt.Format(time.RFC3339)
			}
			if reviewReason != nil {
				r.ReviewReason = *reviewReason
			}
			out.Records = append(out.Records, &r)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list mortality", err)
	}
	return connect.NewResponse(out), nil
}

// --- Feed: issue, consumption, goods receipt --------------------------------

func (s *FeedHealthService) IssueFeed(ctx context.Context, req *connect.Request[farmv1.FeedIssueRequest]) (*connect.Response[farmv1.FeedIssueResponse], error) {
	p, err := authorize(ctx, PermFeedIssue)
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
	itemID, err := parseUUID(req.Msg.GetItemId(), "item_id")
	if err != nil {
		return nil, err
	}
	qty := req.Msg.GetQuantity()
	if err := validQuantity(qty); err != nil {
		return nil, err
	}
	idempotencyKey := strings.TrimSpace(req.Msg.GetIdempotencyKey())

	var issueID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(fromID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		// Verify item exists
		var itemExists bool
		if err := tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM inventory_items WHERE id = $1 AND tenant_id = $2)`,
			itemID, p.TenantID).Scan(&itemExists); err != nil {
			return err
		}
		if !itemExists {
			return notFound("inventory item not found")
		}

		// Check available stock at source. stock_movements is an append-only
		// ledger (no UPDATE grant for farmops_app, by design -- SELECT ... FOR
		// UPDATE would need one just to take the row lock, which would mean
		// granting away the ledger's immutability for a locking side effect).
		// Serialise concurrent issues against the same item+facility with a
		// transaction-scoped advisory lock instead -- needs no table privilege
		// at all, and releases automatically at commit/rollback.
		if _, err := tx.Exec(ctx, `SELECT pg_advisory_xact_lock(hashtextextended($1 || $2 || $3, 0))`,
			p.TenantID.String(), itemID.String(), fromID.String()); err != nil {
			return err
		}
		lockRows, lockErr := tx.Query(ctx, `
			SELECT quantity FROM stock_movements
			WHERE tenant_id = $1 AND item_id = $2 AND facility_id = $3`,
			p.TenantID, itemID, fromID)
		if lockErr != nil {
			return lockErr
		}
		var available int64
		for lockRows.Next() {
			var q int64
			if err := lockRows.Scan(&q); err != nil {
				lockRows.Close()
				return err
			}
			available += q
		}
		lockRows.Close()
		if err := lockRows.Err(); err != nil {
			return err
		}
		if available < qty {
			return failedPrecondition(fmt.Sprintf("insufficient stock: %d available, %d requested", available, qty))
		}

		var batchIDArg *uuid.UUID
		if req.Msg.GetBatchId() != "" {
			bid, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
			if err != nil {
				return err
			}
			batchIDArg = &bid
		}

		var ikeyArg *string
		if idempotencyKey != "" {
			ikeyArg = &idempotencyKey
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO feed_issues (tenant_id, from_facility_id, to_facility_id, batch_id, item_id, quantity, issued_by, notes, idempotency_key)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING id`,
			p.TenantID, fromID, toID, batchIDArg, itemID, qty, p.UserID, nil, ikeyArg).Scan(&issueID)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
			}
			return err
		}

		// Stock movements: out from source, in at destination
		outKey := fmt.Sprintf("feed_issue_out:%s", issueID.String())
		inKey := fmt.Sprintf("feed_issue_in:%s", issueID.String())
		if _, err := tx.Exec(ctx, `
			INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
			VALUES ($1, $2, $3, $4, 'feed_issue_out', $5, $6, $7)`,
			p.TenantID, itemID, fromID, -qty, issueID, outKey, p.UserID); err != nil {
			return err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
			VALUES ($1, $2, $3, $4, 'feed_issue_in', $5, $6, $7)`,
			p.TenantID, itemID, toID, qty, issueID, inKey, p.UserID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "feed.issued",
			Metadata: map[string]any{"issue_id": issueID.String(), "item_id": itemID.String(), "quantity": qty},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "issue feed", err)
	}
	return connect.NewResponse(&farmv1.FeedIssueResponse{Id: issueID.String()}), nil
}

func (s *FeedHealthService) RecordFeedConsumption(ctx context.Context, req *connect.Request[farmv1.RecordFeedConsumptionRequest]) (*connect.Response[farmv1.RecordFeedConsumptionResponse], error) {
	p, err := authorize(ctx, PermFeedConsume)
	if err != nil {
		return nil, err
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	itemID, err := parseUUID(req.Msg.GetItemId(), "item_id")
	if err != nil {
		return nil, err
	}
	qty := req.Msg.GetQuantity()
	if err := validQuantity(qty); err != nil {
		return nil, err
	}
	idempotencyKey := strings.TrimSpace(req.Msg.GetIdempotencyKey())

	var consumptionID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		var batchIDArg *uuid.UUID
		if req.Msg.GetBatchId() != "" {
			bid, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
			if err != nil {
				return err
			}
			batchIDArg = &bid
		}
		var ikeyArg *string
		if idempotencyKey != "" {
			ikeyArg = &idempotencyKey
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO feed_consumption (tenant_id, facility_id, batch_id, item_id, quantity, recorded_by, notes, idempotency_key)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING id`,
			p.TenantID, facilityID, batchIDArg, itemID, qty, p.UserID, nil, ikeyArg).Scan(&consumptionID)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
			}
			return err
		}

		// Stock movement: consumption = negative (stock decreases)
		smKey := fmt.Sprintf("feed_consume:%s", consumptionID.String())
		if _, err := tx.Exec(ctx, `
			INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
			VALUES ($1, $2, $3, $4, 'feed_consumption', $5, $6, $7)`,
			p.TenantID, itemID, facilityID, -qty, consumptionID, smKey, p.UserID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "feed.consumed",
			Metadata: map[string]any{"consumption_id": consumptionID.String(), "item_id": itemID.String(), "quantity": qty},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "record feed consumption", err)
	}
	return connect.NewResponse(&farmv1.RecordFeedConsumptionResponse{Id: consumptionID.String()}), nil
}

func (s *FeedHealthService) ReceiveGoods(ctx context.Context, req *connect.Request[farmv1.ReceiveGoodsRequest]) (*connect.Response[farmv1.ReceiveGoodsResponse], error) {
	p, err := authorize(ctx, PermFeedReceive)
	if err != nil {
		return nil, err
	}
	supplierID, err := parseUUID(req.Msg.GetSupplierId(), "supplier_id")
	if err != nil {
		return nil, err
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	if len(req.Msg.GetLines()) == 0 {
		return nil, invalid("at least one line is required")
	}

	var receiptID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		err = tx.QueryRow(ctx, `
			INSERT INTO goods_receipts (tenant_id, supplier_id, facility_id, received_by)
			VALUES ($1, $2, $3, $4) RETURNING id`,
			p.TenantID, supplierID, facilityID, p.UserID).Scan(&receiptID)
		if err != nil {
			return err
		}

		for _, l := range req.Msg.GetLines() {
			lineItemID, err := parseUUID(l.GetItemId(), "item_id")
			if err != nil {
				return err
			}
			lineQty := l.GetQuantity()
			if err := validQuantity(lineQty); err != nil {
				return err
			}
			unitCost := l.GetUnitCost()
			if unitCost == "" {
				unitCost = "0"
			}

			// Create lot for this receipt line
			var lotID uuid.UUID
			var expiryArg *string
			if l.GetExpiryDate() != "" {
				ed := l.GetExpiryDate()
				expiryArg = &ed
			}
			err = tx.QueryRow(ctx, `
				INSERT INTO inventory_lots (tenant_id, item_id, facility_id, unit_cost, expiry_date)
				VALUES ($1, $2, $3, $4, $5::date) RETURNING id`,
				p.TenantID, lineItemID, facilityID, unitCost, expiryArg).Scan(&lotID)
			if err != nil {
				return err
			}

			// Receipt line
			if _, err := tx.Exec(ctx, `
				INSERT INTO goods_receipt_lines (tenant_id, receipt_id, item_id, lot_id, quantity, unit_cost, expiry_date)
				VALUES ($1, $2, $3, $4, $5, $6, $7::date)`,
				p.TenantID, receiptID, lineItemID, lotID, lineQty, unitCost, expiryArg); err != nil {
				return err
			}

			// Stock movement: goods receipt = positive (stock in)
			smKey := fmt.Sprintf("goods_receipt:%s:%s", receiptID.String(), lineItemID.String())
			if _, err := tx.Exec(ctx, `
				INSERT INTO stock_movements (tenant_id, item_id, lot_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
				VALUES ($1, $2, $3, $4, $5, 'goods_receipt', $6, $7, $8)`,
				p.TenantID, lineItemID, lotID, facilityID, lineQty, receiptID, smKey, p.UserID); err != nil {
				return err
			}
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "goods.received",
			Metadata: map[string]any{"receipt_id": receiptID.String(), "supplier_id": supplierID.String()},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "receive goods", err)
	}
	return connect.NewResponse(&farmv1.ReceiveGoodsResponse{ReceiptId: receiptID.String()}), nil
}

// --- Suppliers ---------------------------------------------------------------

func (s *FeedHealthService) ListSuppliers(ctx context.Context, _ *connect.Request[farmv1.ListSuppliersRequest]) (*connect.Response[farmv1.ListSuppliersResponse], error) {
	p, err := authorize(ctx, PermFeedView)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListSuppliersResponse{Suppliers: []*farmv1.Supplier{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `SELECT id, code, name, is_active FROM suppliers WHERE tenant_id = $1 ORDER BY name`, p.TenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var sup farmv1.Supplier
			if err := rows.Scan(&sup.Id, &sup.Code, &sup.Name, &sup.IsActive); err != nil {
				return err
			}
			out.Suppliers = append(out.Suppliers, &sup)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list suppliers", err)
	}
	return connect.NewResponse(out), nil
}

func (s *FeedHealthService) CreateSupplier(ctx context.Context, req *connect.Request[farmv1.CreateSupplierRequest]) (*connect.Response[farmv1.CreateSupplierResponse], error) {
	p, err := authorize(ctx, PermFeedReceive)
	if err != nil {
		return nil, err
	}
	code := strings.TrimSpace(req.Msg.GetCode())
	if code == "" {
		return nil, invalid("code is required")
	}
	name := strings.TrimSpace(req.Msg.GetName())
	if name == "" {
		return nil, invalid("name is required")
	}

	var sup farmv1.Supplier
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		err := tx.QueryRow(ctx, `
			INSERT INTO suppliers (tenant_id, code, name, contact, address)
			VALUES ($1, $2, $3, $4, $5) RETURNING id, code, name, is_active`,
			p.TenantID, code, name, nilIfEmpty(req.Msg.GetContact()), nilIfEmpty(req.Msg.GetAddress())).
			Scan(&sup.Id, &sup.Code, &sup.Name, &sup.IsActive)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("supplier code already exists"))
			}
			return err
		}
		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "supplier.created",
			Metadata: map[string]any{"supplier_id": sup.Id, "code": code},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "create supplier", err)
	}
	return connect.NewResponse(&farmv1.CreateSupplierResponse{Supplier: &sup}), nil
}

// --- Vaccination -------------------------------------------------------------

func (s *FeedHealthService) RecordVaccination(ctx context.Context, req *connect.Request[farmv1.RecordVaccinationRequest]) (*connect.Response[farmv1.RecordVaccinationResponse], error) {
	p, err := authorize(ctx, PermVaccinationRecord)
	if err != nil {
		return nil, err
	}
	vaccineID, err := parseUUID(req.Msg.GetVaccineId(), "vaccine_id")
	if err != nil {
		return nil, err
	}
	batchID, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
	if err != nil {
		return nil, err
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	birds := req.Msg.GetBirdsVaccinated()
	if err := validQuantity(birds); err != nil {
		return nil, err
	}

	var recordID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		err = tx.QueryRow(ctx, `
			INSERT INTO vaccination_records (tenant_id, vaccine_id, batch_id, facility_id, birds_vaccinated, administered_by, notes)
			VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING id`,
			p.TenantID, vaccineID, batchID, facilityID, birds, p.UserID, nilIfEmpty(req.Msg.GetNotes())).Scan(&recordID)
		if err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "vaccination.recorded",
			Metadata: map[string]any{"record_id": recordID.String()},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "record vaccination", err)
	}
	return connect.NewResponse(&farmv1.RecordVaccinationResponse{Id: recordID.String()}), nil
}

// --- Medicine usage ----------------------------------------------------------

func (s *FeedHealthService) RecordMedicineUsage(ctx context.Context, req *connect.Request[farmv1.RecordMedicineUsageRequest]) (*connect.Response[farmv1.RecordMedicineUsageResponse], error) {
	p, err := authorize(ctx, PermHealthView)
	if err != nil {
		return nil, err
	}
	medicineID, err := parseUUID(req.Msg.GetMedicineId(), "medicine_id")
	if err != nil {
		return nil, err
	}
	batchID, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
	if err != nil {
		return nil, err
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	qty := req.Msg.GetQuantity()
	if err := validQuantity(qty); err != nil {
		return nil, err
	}
	idempotencyKey := strings.TrimSpace(req.Msg.GetIdempotencyKey())

	var usageID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		// Get inventory_item_id from the medicine
		var itemID uuid.UUID
		err = tx.QueryRow(ctx, `SELECT inventory_item_id FROM medicines WHERE id = $1 AND tenant_id = $2`,
			medicineID, p.TenantID).Scan(&itemID)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("medicine not found")
		}
		if err != nil {
			return err
		}

		var ikeyArg *string
		if idempotencyKey != "" {
			ikeyArg = &idempotencyKey
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO medicine_usage (tenant_id, medicine_id, batch_id, facility_id, quantity, administered_by, notes, idempotency_key)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING id`,
			p.TenantID, medicineID, batchID, facilityID, qty, p.UserID, nilIfEmpty(req.Msg.GetNotes()), ikeyArg).Scan(&usageID)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
			}
			return err
		}

		// Stock movement: medicine usage = negative (medicine stock goes down)
		smKey := fmt.Sprintf("med_usage:%s", usageID.String())
		if _, err := tx.Exec(ctx, `
			INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
			VALUES ($1, $2, $3, $4, 'medicine_usage', $5, $6, $7)`,
			p.TenantID, itemID, facilityID, -qty, usageID, smKey, p.UserID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "medicine.used",
			Metadata: map[string]any{"usage_id": usageID.String(), "medicine_id": medicineID.String(), "quantity": qty},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "record medicine usage", err)
	}
	return connect.NewResponse(&farmv1.RecordMedicineUsageResponse{Id: usageID.String()}), nil
}

// --- Inventory items list ----------------------------------------------------

func (s *FeedHealthService) ListInventoryItems(ctx context.Context, req *connect.Request[farmv1.ListInventoryItemsRequest]) (*connect.Response[farmv1.ListInventoryItemsResponse], error) {
	p, err := authorize(ctx, PermFeedView)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListInventoryItemsResponse{Items: []*farmv1.InventoryItem{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		catCode := strings.TrimSpace(req.Msg.GetCategoryCode())
		rows, err := tx.Query(ctx, `
			SELECT i.id, i.code, i.name, c.name, i.is_active
			FROM inventory_items i
			JOIN inventory_categories c ON c.id = i.category_id AND c.tenant_id = i.tenant_id
			WHERE i.tenant_id = $1
			  AND ($2::text = '' OR c.code = $2)
			ORDER BY c.name, i.name`,
			p.TenantID, catCode)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var item farmv1.InventoryItem
			if err := rows.Scan(&item.Id, &item.Code, &item.Name, &item.CategoryName, &item.IsActive); err != nil {
				return err
			}
			out.Items = append(out.Items, &item)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list inventory items", err)
	}
	return connect.NewResponse(out), nil
}

func nilIfEmpty(s string) *string {
	s = strings.TrimSpace(s)
	if s == "" {
		return nil
	}
	return &s
}
