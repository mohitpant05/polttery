package eggs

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

// Permission codes (global catalogue, migration 000004).
const (
	PermEggsView      = "eggs.view"
	PermEggsCollect   = "eggs.collect"
	PermEggsGrade     = "eggs.grade"
	PermEggsTransfer  = "eggs.transfer"
	PermEggsApprove   = "eggs.approve"
	PermEggsSell      = "eggs.sell"
	PermInventoryView = "inventory.view"
)

const (
	maxQuantityEggs = 1_000_000_000 // generous upper bound
	maxNotesLen     = 2000
	maxNameLen      = 256
)

type Service struct {
	db  database.TxBeginner
	log logging.Logger
}

var _ farmv1connect.EggsServiceHandler = (*Service)(nil)

func NewService(db database.TxBeginner, log logging.Logger) *Service {
	return &Service{db: db, log: log.WithScope("eggs")}
}

// --- helpers (same pattern as batches) -------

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

// authorizeAny accepts the caller if they hold ANY of perms. Used for read
// endpoints that back a form another permission already lets this caller
// submit (e.g. eggs.collect needs the grade catalogue and the batch list to
// populate its own dropdowns) -- the data returned is still scoped by
// AssignedFacilityIDsFor exactly as it would be under the primary "view"
// permission, so this widens who may ask, never what they see.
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

func validEggQuantity(q int64) error {
	if q <= 0 {
		return invalid("quantity must be greater than zero")
	}
	if q > maxQuantityEggs {
		return invalid(fmt.Sprintf("quantity must not exceed %d", maxQuantityEggs))
	}
	return nil
}

// --- ListEggGrades ----------------------------------------------------------

func (s *Service) ListEggGrades(ctx context.Context, _ *connect.Request[farmv1.ListEggGradesRequest]) (*connect.Response[farmv1.ListEggGradesResponse], error) {
	// Reference catalogue, not operational data: every eggs permission needs
	// it to populate a grade dropdown, not just eggs.view.
	p, err := authorizeAny(ctx, PermEggsView, PermEggsCollect, PermEggsTransfer, PermEggsSell)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListEggGradesResponse{Grades: []*farmv1.EggGrade{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		rows, err := tx.Query(ctx, `
			SELECT id, code, name, sort_order, is_active FROM egg_grades
			WHERE tenant_id = $1 ORDER BY sort_order, code`, p.TenantID)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var g farmv1.EggGrade
			if err := rows.Scan(&g.Id, &g.Code, &g.Name, &g.SortOrder, &g.IsActive); err != nil {
				return err
			}
			out.Grades = append(out.Grades, &g)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list egg grades", err)
	}
	return connect.NewResponse(out), nil
}

// --- CollectEggs ------------------------------------------------------------

func (s *Service) CollectEggs(ctx context.Context, req *connect.Request[farmv1.CollectEggsRequest]) (*connect.Response[farmv1.CollectEggsResponse], error) {
	p, err := authorize(ctx, PermEggsCollect)
	if err != nil {
		return nil, err
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	batchID, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
	if err != nil {
		return nil, err
	}
	if len(req.Msg.GetLines()) == 0 {
		return nil, invalid("at least one collection line is required")
	}
	notes := strings.TrimSpace(req.Msg.GetNotes())
	if len(notes) > maxNotesLen {
		return nil, invalid("notes too long")
	}
	idempotencyKey := strings.TrimSpace(req.Msg.GetIdempotencyKey())

	// Validate lines
	type parsedLine struct {
		gradeID uuid.UUID
		qty     int64
		weight  string
	}
	var lines []parsedLine
	for i, l := range req.Msg.GetLines() {
		gid, err := parseUUID(l.GetGradeId(), fmt.Sprintf("lines[%d].grade_id", i))
		if err != nil {
			return nil, err
		}
		if err := validEggQuantity(l.GetQuantity()); err != nil {
			return nil, err
		}
		lines = append(lines, parsedLine{gradeID: gid, qty: l.GetQuantity(), weight: l.GetWeightGrams()})
	}

	// Validate rejections
	type parsedRejection struct {
		qty    int64
		reason string
	}
	var rejections []parsedRejection
	for i, r := range req.Msg.GetRejections() {
		if r.GetQuantity() <= 0 {
			return nil, invalid(fmt.Sprintf("rejections[%d].quantity must be > 0", i))
		}
		reason := strings.TrimSpace(r.GetReason())
		if reason == "" {
			reason = "damaged"
		}
		rejections = append(rejections, parsedRejection{qty: r.GetQuantity(), reason: reason})
	}

	var sessionID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		// Verify facility exists
		var exists bool
		if err := tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM facilities WHERE id = $1 AND tenant_id = $2)`,
			facilityID, p.TenantID).Scan(&exists); err != nil {
			return err
		}
		if !exists {
			return notFound("facility not found")
		}

		// Verify batch exists and is active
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

		// Create collection session
		var notesArg *string
		if notes != "" {
			notesArg = &notes
		}
		var ikeyArg *string
		if idempotencyKey != "" {
			ikeyArg = &idempotencyKey
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO egg_collection_sessions (tenant_id, facility_id, batch_id, collected_by, notes, idempotency_key)
			VALUES ($1, $2, $3, $4, $5, $6) RETURNING id`,
			p.TenantID, facilityID, batchID, p.UserID, notesArg, ikeyArg).Scan(&sessionID)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
			}
			return err
		}

		// Insert collection lines and create stock movements
		for _, l := range lines {
			// Verify grade exists and get its inventory_item_id
			var itemID uuid.UUID
			err = tx.QueryRow(ctx, `SELECT inventory_item_id FROM egg_grades WHERE id = $1 AND tenant_id = $2`,
				l.gradeID, p.TenantID).Scan(&itemID)
			if errors.Is(err, pgx.ErrNoRows) {
				return notFound("egg grade not found")
			}
			if err != nil {
				return err
			}

			var weightArg *string
			if l.weight != "" {
				weightArg = &l.weight
			}
			if _, err := tx.Exec(ctx, `
				INSERT INTO egg_collection_lines (tenant_id, session_id, grade_id, quantity, weight_grams)
				VALUES ($1, $2, $3, $4, $5)`,
				p.TenantID, sessionID, l.gradeID, l.qty, weightArg); err != nil {
				return err
			}

			// Stock movement: eggs collected = positive (stock in at the facility)
			ikey := fmt.Sprintf("egg_collect:%s:%s:%s", sessionID.String(), l.gradeID.String(), idempotencyKey)
			if idempotencyKey == "" {
				ikey = fmt.Sprintf("egg_collect:%s:%s", sessionID.String(), l.gradeID.String())
			}
			if _, err := tx.Exec(ctx, `
				INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
				VALUES ($1, $2, $3, $4, 'egg_collection', $5, $6, $7)`,
				p.TenantID, itemID, facilityID, l.qty, sessionID, ikey, p.UserID); err != nil {
				var pgErr *pgconn.PgError
				if errors.As(err, &pgErr) && pgErr.Code == "23505" && strings.Contains(pgErr.ConstraintName, "idempotency_key") {
					return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
				}
				return err
			}
		}

		// Insert rejections (rejected eggs do NOT create stock — they're never sellable)
		for _, r := range rejections {
			if _, err := tx.Exec(ctx, `
				INSERT INTO egg_rejections (tenant_id, session_id, quantity, reason)
				VALUES ($1, $2, $3, $4)`,
				p.TenantID, sessionID, r.qty, r.reason); err != nil {
				return err
			}
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "eggs.collected",
			Metadata: map[string]any{
				"session_id":  sessionID.String(),
				"facility_id": facilityID.String(),
				"batch_id":    batchID.String(),
				"line_count":  len(lines),
			},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "collect eggs", err)
	}
	return connect.NewResponse(&farmv1.CollectEggsResponse{SessionId: sessionID.String()}), nil
}

// --- ListEggCollections -----------------------------------------------------

func (s *Service) ListEggCollections(ctx context.Context, req *connect.Request[farmv1.ListEggCollectionsRequest]) (*connect.Response[farmv1.ListEggCollectionsResponse], error) {
	p, err := authorize(ctx, PermEggsView)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListEggCollectionsResponse{Sessions: []*farmv1.EggCollectionSession{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}

		// Optional filters
		var facilityFilter *uuid.UUID
		if req.Msg.GetFacilityId() != "" {
			fid, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
			if err != nil {
				return err
			}
			if !scope.Allows(fid) {
				return nil // empty result for filtered but not assigned
			}
			facilityFilter = &fid
		}
		var batchFilter *uuid.UUID
		if req.Msg.GetBatchId() != "" {
			bid, err := parseUUID(req.Msg.GetBatchId(), "batch_id")
			if err != nil {
				return err
			}
			batchFilter = &bid
		}

		rows, err := tx.Query(ctx, `
			SELECT s.id, s.facility_id, f.name, s.batch_id, b.code,
			       s.collected_at, u.display_name, s.notes
			FROM egg_collection_sessions s
			JOIN facilities f ON f.id = s.facility_id AND f.tenant_id = s.tenant_id
			JOIN batches b ON b.id = s.batch_id AND b.tenant_id = s.tenant_id
			JOIN users u ON u.id = s.collected_by
			WHERE s.tenant_id = $1
			  AND ($2::uuid IS NULL OR s.facility_id = $2)
			  AND ($3::uuid IS NULL OR s.batch_id = $3)
			  AND (NOT $4::bool OR s.facility_id = ANY($5::uuid[]))
			ORDER BY s.collected_at DESC, s.id
			LIMIT 200`,
			p.TenantID, facilityFilter, batchFilter, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()

		type sessionHead struct {
			id            uuid.UUID
			facilityID    string
			facilityName  string
			batchID       string
			batchCode     string
			collectedAt   time.Time
			collectorName string
			notes         *string
		}
		var heads []sessionHead
		for rows.Next() {
			var h sessionHead
			if err := rows.Scan(&h.id, &h.facilityID, &h.facilityName, &h.batchID, &h.batchCode,
				&h.collectedAt, &h.collectorName, &h.notes); err != nil {
				return err
			}
			heads = append(heads, h)
		}
		if err := rows.Err(); err != nil {
			return err
		}

		for _, h := range heads {
			session := &farmv1.EggCollectionSession{
				Id:              h.id.String(),
				FacilityId:      h.facilityID,
				FacilityName:    h.facilityName,
				BatchId:         h.batchID,
				BatchCode:       h.batchCode,
				CollectedAt:     h.collectedAt.Format(time.RFC3339),
				CollectedByName: h.collectorName,
				Lines:           []*farmv1.EggCollectionLine{},
				Rejections:      []*farmv1.EggRejection{},
			}
			if h.notes != nil {
				session.Notes = *h.notes
			}

			// Lines
			lineRows, err := tx.Query(ctx, `
				SELECT l.grade_id, g.name, l.quantity, l.weight_grams
				FROM egg_collection_lines l
				JOIN egg_grades g ON g.id = l.grade_id AND g.tenant_id = l.tenant_id
				WHERE l.tenant_id = $1 AND l.session_id = $2
				ORDER BY g.sort_order, g.code`, p.TenantID, h.id)
			if err != nil {
				return err
			}
			for lineRows.Next() {
				var cl farmv1.EggCollectionLine
				var weight *string
				if err := lineRows.Scan(&cl.GradeId, &cl.GradeName, &cl.Quantity, &weight); err != nil {
					lineRows.Close()
					return err
				}
				if weight != nil {
					cl.WeightGrams = *weight
				}
				session.Lines = append(session.Lines, &cl)
			}
			lineRows.Close()
			if err := lineRows.Err(); err != nil {
				return err
			}

			// Rejections
			rejRows, err := tx.Query(ctx, `
				SELECT quantity, reason FROM egg_rejections
				WHERE tenant_id = $1 AND session_id = $2 ORDER BY created_at`, p.TenantID, h.id)
			if err != nil {
				return err
			}
			for rejRows.Next() {
				var r farmv1.EggRejection
				if err := rejRows.Scan(&r.Quantity, &r.Reason); err != nil {
					rejRows.Close()
					return err
				}
				session.Rejections = append(session.Rejections, &r)
			}
			rejRows.Close()
			if err := rejRows.Err(); err != nil {
				return err
			}

			out.Sessions = append(out.Sessions, session)
		}
		return nil
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list egg collections", err)
	}
	return connect.NewResponse(out), nil
}

// --- GetEggStock ------------------------------------------------------------

func (s *Service) GetEggStock(ctx context.Context, req *connect.Request[farmv1.GetEggStockRequest]) (*connect.Response[farmv1.GetEggStockResponse], error) {
	p, err := authorize(ctx, PermEggsView)
	if err != nil {
		return nil, err
	}
	out := &farmv1.GetEggStockResponse{Entries: []*farmv1.EggStockEntry{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}

		var facilityFilter *uuid.UUID
		if req.Msg.GetFacilityId() != "" {
			fid, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
			if err != nil {
				return err
			}
			if !scope.Allows(fid) {
				return nil
			}
			facilityFilter = &fid
		}

		// Aggregate stock from stock_movements for egg grade items
		rows, err := tx.Query(ctx, `
			SELECT g.id, g.name, sm.facility_id, f.name, COALESCE(SUM(sm.quantity), 0)
			FROM stock_movements sm
			JOIN egg_grades g ON g.inventory_item_id = sm.item_id AND g.tenant_id = sm.tenant_id
			JOIN facilities f ON f.id = sm.facility_id AND f.tenant_id = sm.tenant_id
			WHERE sm.tenant_id = $1
			  AND ($2::uuid IS NULL OR sm.facility_id = $2)
			  AND (NOT $3::bool OR sm.facility_id = ANY($4::uuid[]))
			GROUP BY g.id, g.name, g.sort_order, g.code, sm.facility_id, f.name
			HAVING SUM(sm.quantity) <> 0
			ORDER BY g.sort_order, g.code, f.name`,
			p.TenantID, facilityFilter, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var e farmv1.EggStockEntry
			if err := rows.Scan(&e.GradeId, &e.GradeName, &e.FacilityId, &e.FacilityName, &e.Quantity); err != nil {
				return err
			}
			out.Entries = append(out.Entries, &e)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "get egg stock", err)
	}
	return connect.NewResponse(out), nil
}

// --- RequestEggTransfer -----------------------------------------------------

func (s *Service) RequestEggTransfer(ctx context.Context, req *connect.Request[farmv1.RequestEggTransferRequest]) (*connect.Response[farmv1.RequestEggTransferResponse], error) {
	p, err := authorize(ctx, PermEggsTransfer)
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
	gradeID, err := parseUUID(req.Msg.GetGradeId(), "grade_id")
	if err != nil {
		return nil, err
	}
	qty := req.Msg.GetQuantity()
	if err := validEggQuantity(qty); err != nil {
		return nil, err
	}
	idempotencyKey := strings.TrimSpace(req.Msg.GetIdempotencyKey())

	var transferID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(fromID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		// Verify facilities exist
		var fromExists, toExists bool
		if err := tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM facilities WHERE id = $1 AND tenant_id = $2)`,
			fromID, p.TenantID).Scan(&fromExists); err != nil {
			return err
		}
		if !fromExists {
			return notFound("source facility not found")
		}
		if err := tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM facilities WHERE id = $1 AND tenant_id = $2)`,
			toID, p.TenantID).Scan(&toExists); err != nil {
			return err
		}
		if !toExists {
			return notFound("destination facility not found")
		}

		// Verify grade exists and get item_id
		var itemID uuid.UUID
		err = tx.QueryRow(ctx, `SELECT inventory_item_id FROM egg_grades WHERE id = $1 AND tenant_id = $2`,
			gradeID, p.TenantID).Scan(&itemID)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("egg grade not found")
		}
		if err != nil {
			return err
		}

		// Check available stock at source. stock_movements is an append-only
		// ledger (no UPDATE grant for farmops_app, by design -- SELECT ... FOR
		// UPDATE would need one just to take the row lock, which would mean
		// granting away the ledger's immutability for a locking side effect).
		// Serialise concurrent transfers/sales against the same item+facility
		// with a transaction-scoped advisory lock instead -- needs no table
		// privilege at all, and releases automatically at commit/rollback.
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

		// Insert transfer request
		var ikey *string
		if idempotencyKey != "" {
			ikey = &idempotencyKey
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO egg_transfer_requests (tenant_id, from_facility_id, to_facility_id, grade_id, quantity, requested_by, idempotency_key)
			VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING id`,
			p.TenantID, fromID, toID, gradeID, qty, p.UserID, ikey).Scan(&transferID)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
			}
			return err
		}

		// Create outgoing stock movement at source immediately (stock leaves source on request)
		outKey := fmt.Sprintf("egg_xfer_out:%s", transferID.String())
		if _, err := tx.Exec(ctx, `
			INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
			VALUES ($1, $2, $3, $4, 'egg_transfer_out', $5, $6, $7)`,
			p.TenantID, itemID, fromID, -qty, transferID, outKey, p.UserID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "eggs.transfer_requested",
			Metadata: map[string]any{
				"transfer_id":      transferID.String(),
				"from_facility_id": fromID.String(),
				"to_facility_id":   toID.String(),
				"grade_id":         gradeID.String(),
				"quantity":         qty,
			},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "request egg transfer", err)
	}
	return connect.NewResponse(&farmv1.RequestEggTransferResponse{TransferId: transferID.String()}), nil
}

// --- ReceiveEggTransfer -----------------------------------------------------

func (s *Service) ReceiveEggTransfer(ctx context.Context, req *connect.Request[farmv1.ReceiveEggTransferRequest]) (*connect.Response[farmv1.ReceiveEggTransferResponse], error) {
	p, err := authorize(ctx, PermEggsTransfer)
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

		// Read immutable fields
		var toFacilityID, gradeID uuid.UUID
		var status string
		var qty int64
		err = tx.QueryRow(ctx, `
			SELECT to_facility_id, grade_id, quantity, status
			FROM egg_transfer_requests
			WHERE id = $1 AND tenant_id = $2 FOR UPDATE`,
			transferID, p.TenantID).Scan(&toFacilityID, &gradeID, &qty, &status)
		if errors.Is(err, pgx.ErrNoRows) {
			return notFound("transfer not found")
		}
		if err != nil {
			return err
		}
		if !scope.Allows(toFacilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}
		if status != "requested" {
			return failedPrecondition("transfer is not in 'requested' status")
		}

		// Get item_id for the grade
		var itemID uuid.UUID
		err = tx.QueryRow(ctx, `SELECT inventory_item_id FROM egg_grades WHERE id = $1 AND tenant_id = $2`,
			gradeID, p.TenantID).Scan(&itemID)
		if err != nil {
			return err
		}

		// Mark received
		now := time.Now().UTC()
		if _, err := tx.Exec(ctx, `
			UPDATE egg_transfer_requests SET status = 'received', received_by = $1, received_at = $2
			WHERE id = $3 AND tenant_id = $4`,
			p.UserID, now, transferID, p.TenantID); err != nil {
			return err
		}

		// Create incoming stock movement at destination
		inKey := fmt.Sprintf("egg_xfer_in:%s", transferID.String())
		if _, err := tx.Exec(ctx, `
			INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
			VALUES ($1, $2, $3, $4, 'egg_transfer_in', $5, $6, $7)`,
			p.TenantID, itemID, toFacilityID, qty, transferID, inKey, p.UserID); err != nil {
			return err
		}

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "eggs.transfer_received",
			Metadata: map[string]any{
				"transfer_id":    transferID.String(),
				"to_facility_id": toFacilityID.String(),
				"grade_id":       gradeID.String(),
				"quantity":       qty,
			},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "receive egg transfer", err)
	}
	return connect.NewResponse(&farmv1.ReceiveEggTransferResponse{}), nil
}

// --- ListPendingEggTransfers ------------------------------------------------

func (s *Service) ListPendingEggTransfers(ctx context.Context, _ *connect.Request[farmv1.ListPendingEggTransfersRequest]) (*connect.Response[farmv1.ListPendingEggTransfersResponse], error) {
	p, err := authorize(ctx, PermEggsView)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListPendingEggTransfersResponse{Transfers: []*farmv1.PendingEggTransfer{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}

		rows, err := tx.Query(ctx, `
			SELECT t.id, t.from_facility_id, ff.name, t.to_facility_id, tf.name,
			       t.grade_id, g.name, t.quantity, u.display_name, t.requested_at
			FROM egg_transfer_requests t
			JOIN facilities ff ON ff.id = t.from_facility_id AND ff.tenant_id = t.tenant_id
			JOIN facilities tf ON tf.id = t.to_facility_id AND tf.tenant_id = t.tenant_id
			JOIN egg_grades g ON g.id = t.grade_id AND g.tenant_id = t.tenant_id
			JOIN users u ON u.id = t.requested_by
			WHERE t.tenant_id = $1 AND t.status = 'requested'
			  AND (NOT $2::bool OR t.to_facility_id = ANY($3::uuid[]))
			ORDER BY t.requested_at, t.id`,
			p.TenantID, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var pt farmv1.PendingEggTransfer
			var reqAt time.Time
			if err := rows.Scan(&pt.Id, &pt.FromFacilityId, &pt.FromFacilityName,
				&pt.ToFacilityId, &pt.ToFacilityName,
				&pt.GradeId, &pt.GradeName, &pt.Quantity,
				&pt.RequestedByName, &reqAt); err != nil {
				return err
			}
			pt.RequestedAt = reqAt.Format(time.RFC3339)
			out.Transfers = append(out.Transfers, &pt)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list pending egg transfers", err)
	}
	return connect.NewResponse(out), nil
}

// --- SellEggs ---------------------------------------------------------------

func (s *Service) SellEggs(ctx context.Context, req *connect.Request[farmv1.SellEggsRequest]) (*connect.Response[farmv1.SellEggsResponse], error) {
	p, err := authorize(ctx, PermEggsSell)
	if err != nil {
		return nil, err
	}
	facilityID, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
	if err != nil {
		return nil, err
	}
	if len(req.Msg.GetLines()) == 0 {
		return nil, invalid("at least one sale line is required")
	}
	customerName := strings.TrimSpace(req.Msg.GetCustomerName())
	if len(customerName) > maxNameLen {
		return nil, invalid("customer_name too long")
	}
	notes := strings.TrimSpace(req.Msg.GetNotes())
	if len(notes) > maxNotesLen {
		return nil, invalid("notes too long")
	}
	idempotencyKey := strings.TrimSpace(req.Msg.GetIdempotencyKey())

	type parsedSaleLine struct {
		gradeID   uuid.UUID
		qty       int64
		unitPrice string
	}
	var saleLines []parsedSaleLine
	for i, l := range req.Msg.GetLines() {
		gid, err := parseUUID(l.GetGradeId(), fmt.Sprintf("lines[%d].grade_id", i))
		if err != nil {
			return nil, err
		}
		if err := validEggQuantity(l.GetQuantity()); err != nil {
			return nil, err
		}
		unitPrice := strings.TrimSpace(l.GetUnitPrice())
		if unitPrice == "" {
			unitPrice = "0"
		}
		saleLines = append(saleLines, parsedSaleLine{gradeID: gid, qty: l.GetQuantity(), unitPrice: unitPrice})
	}

	var saleID uuid.UUID
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		if !scope.Allows(facilityID) {
			return connect.NewError(connect.CodePermissionDenied, errors.New("permission denied"))
		}

		// Verify facility
		var facExists bool
		if err := tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM facilities WHERE id = $1 AND tenant_id = $2)`,
			facilityID, p.TenantID).Scan(&facExists); err != nil {
			return err
		}
		if !facExists {
			return notFound("facility not found")
		}

		// Create sale header
		var custArg, notesArg, ikeyArg *string
		if customerName != "" {
			custArg = &customerName
		}
		if notes != "" {
			notesArg = &notes
		}
		if idempotencyKey != "" {
			ikeyArg = &idempotencyKey
		}
		err = tx.QueryRow(ctx, `
			INSERT INTO egg_sales (tenant_id, facility_id, sold_by, customer_name, notes, idempotency_key)
			VALUES ($1, $2, $3, $4, $5, $6) RETURNING id`,
			p.TenantID, facilityID, p.UserID, custArg, notesArg, ikeyArg).Scan(&saleID)
		if err != nil {
			var pgErr *pgconn.PgError
			if errors.As(err, &pgErr) && pgErr.Code == "23505" {
				return connect.NewError(connect.CodeAlreadyExists, errors.New("duplicate idempotency key"))
			}
			return err
		}

		for _, l := range saleLines {
			// Get item_id for the grade
			var itemID uuid.UUID
			err = tx.QueryRow(ctx, `SELECT inventory_item_id FROM egg_grades WHERE id = $1 AND tenant_id = $2`,
				l.gradeID, p.TenantID).Scan(&itemID)
			if errors.Is(err, pgx.ErrNoRows) {
				return notFound("egg grade not found")
			}
			if err != nil {
				return err
			}

			// Check available stock. Same advisory-lock approach as
			// RequestEggTransfer, for the same reason: stock_movements has no
			// UPDATE grant (append-only ledger), so SELECT ... FOR UPDATE on it
			// would be denied -- taking the row lock needs UPDATE privilege even
			// when nothing is actually updated.
			if _, err := tx.Exec(ctx, `SELECT pg_advisory_xact_lock(hashtextextended($1 || $2 || $3, 0))`,
				p.TenantID.String(), itemID.String(), facilityID.String()); err != nil {
				return err
			}
			lockRows, lockErr := tx.Query(ctx, `
				SELECT quantity FROM stock_movements
				WHERE tenant_id = $1 AND item_id = $2 AND facility_id = $3`,
				p.TenantID, itemID, facilityID)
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
			if available < l.qty {
				return failedPrecondition(fmt.Sprintf("insufficient stock for sale: %d available, %d requested", available, l.qty))
			}

			// Insert sale line
			if _, err := tx.Exec(ctx, `
				INSERT INTO egg_sale_lines (tenant_id, sale_id, grade_id, quantity, unit_price)
				VALUES ($1, $2, $3, $4, $5)`,
				p.TenantID, saleID, l.gradeID, l.qty, l.unitPrice); err != nil {
				return err
			}

			// Stock movement: sale = negative (stock out)
			sKey := fmt.Sprintf("egg_sale:%s:%s", saleID.String(), l.gradeID.String())
			if _, err := tx.Exec(ctx, `
				INSERT INTO stock_movements (tenant_id, item_id, facility_id, quantity, reference_type, reference_id, idempotency_key, actor_id)
				VALUES ($1, $2, $3, $4, 'egg_sale', $5, $6, $7)`,
				p.TenantID, itemID, facilityID, -l.qty, saleID, sKey, p.UserID); err != nil {
				return err
			}
		}

		// NOTE: No GL/accounting posting yet — Phase 5 wires egg_sales into real
		// journal entries. This is an operational record that reduces stock but does
		// not yet create an accounting journal entry.

		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "eggs.sold",
			Metadata: map[string]any{
				"sale_id":     saleID.String(),
				"facility_id": facilityID.String(),
				"line_count":  len(saleLines),
			},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "sell eggs", err)
	}
	return connect.NewResponse(&farmv1.SellEggsResponse{SaleId: saleID.String()}), nil
}

// --- ListEggSales -----------------------------------------------------------

func (s *Service) ListEggSales(ctx context.Context, req *connect.Request[farmv1.ListEggSalesRequest]) (*connect.Response[farmv1.ListEggSalesResponse], error) {
	p, err := authorize(ctx, PermEggsView)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListEggSalesResponse{Sales: []*farmv1.EggSale{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}

		var facilityFilter *uuid.UUID
		if req.Msg.GetFacilityId() != "" {
			fid, err := parseUUID(req.Msg.GetFacilityId(), "facility_id")
			if err != nil {
				return err
			}
			if !scope.Allows(fid) {
				return nil
			}
			facilityFilter = &fid
		}

		rows, err := tx.Query(ctx, `
			SELECT s.id, s.facility_id, f.name, s.sold_at, u.display_name, s.customer_name, s.notes
			FROM egg_sales s
			JOIN facilities f ON f.id = s.facility_id AND f.tenant_id = s.tenant_id
			JOIN users u ON u.id = s.sold_by
			WHERE s.tenant_id = $1
			  AND ($2::uuid IS NULL OR s.facility_id = $2)
			  AND (NOT $3::bool OR s.facility_id = ANY($4::uuid[]))
			ORDER BY s.sold_at DESC, s.id
			LIMIT 200`,
			p.TenantID, facilityFilter, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()

		type saleHead struct {
			id           uuid.UUID
			facilityID   string
			facilityName string
			soldAt       time.Time
			sellerName   string
			customerName *string
			notes        *string
		}
		var heads []saleHead
		for rows.Next() {
			var h saleHead
			if err := rows.Scan(&h.id, &h.facilityID, &h.facilityName, &h.soldAt, &h.sellerName, &h.customerName, &h.notes); err != nil {
				return err
			}
			heads = append(heads, h)
		}
		if err := rows.Err(); err != nil {
			return err
		}

		for _, h := range heads {
			sale := &farmv1.EggSale{
				Id:           h.id.String(),
				FacilityId:   h.facilityID,
				FacilityName: h.facilityName,
				SoldAt:       h.soldAt.Format(time.RFC3339),
				SoldByName:   h.sellerName,
				Lines:        []*farmv1.EggSaleLine{},
			}
			if h.customerName != nil {
				sale.CustomerName = *h.customerName
			}
			if h.notes != nil {
				sale.Notes = *h.notes
			}

			lineRows, err := tx.Query(ctx, `
				SELECT l.grade_id, g.name, l.quantity, l.unit_price
				FROM egg_sale_lines l
				JOIN egg_grades g ON g.id = l.grade_id AND g.tenant_id = l.tenant_id
				WHERE l.tenant_id = $1 AND l.sale_id = $2
				ORDER BY g.sort_order, g.code`, p.TenantID, h.id)
			if err != nil {
				return err
			}
			for lineRows.Next() {
				var sl farmv1.EggSaleLine
				if err := lineRows.Scan(&sl.GradeId, &sl.GradeName, &sl.Quantity, &sl.UnitPrice); err != nil {
					lineRows.Close()
					return err
				}
				sale.Lines = append(sale.Lines, &sl)
			}
			lineRows.Close()
			if err := lineRows.Err(); err != nil {
				return err
			}

			out.Sales = append(out.Sales, sale)
		}
		return nil
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list egg sales", err)
	}
	return connect.NewResponse(out), nil
}
