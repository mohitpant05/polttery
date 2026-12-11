// Package farms owns farms and facilities (AGENTS.md §4.2).
package farms

import (
	"context"
	"errors"
	"strings"
	"unicode/utf8"

	"connectrpc.com/connect"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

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
	PermFarmsView        = "farms.view"
	PermFarmsCreate      = "farms.create"
	PermFacilitiesView   = "facilities.view"
	PermFacilitiesCreate = "facilities.create"
)

const maxNameLen = 120

var facilityTypes = map[string]struct{}{
	"layer_shed": {}, "brooder_shed": {}, "rearing_shed": {},
	"hatchery": {}, "godown": {}, "other": {},
}

type Service struct {
	db  database.TxBeginner
	log logging.Logger
}

var _ farmv1connect.FarmsServiceHandler = (*Service)(nil)

func NewService(db database.TxBeginner, log logging.Logger) *Service {
	return &Service{db: db, log: log.WithScope("farms")}
}

// authorize returns the authenticated principal if it holds perm. The tenant
// comes only from the session; no request message carries one.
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
// caller submit (e.g. mortality.record/eggs.collect/feed.issue all need the
// facility list to populate their own facility-scoped dropdown). This only
// widens who may ask, never what they see.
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

// fail passes through errors already shaped for the client and converts
// everything else to an opaque Internal error (details go to the log only).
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

func validName(raw, field string) (string, error) {
	name := strings.TrimSpace(raw)
	if name == "" {
		return "", connect.NewError(connect.CodeInvalidArgument, errors.New(field+" is required"))
	}
	if utf8.RuneCountInString(name) > maxNameLen {
		return "", connect.NewError(connect.CodeInvalidArgument, errors.New(field+" is too long"))
	}
	return name, nil
}

func parseUUID(raw, field string) (uuid.UUID, error) {
	id, err := uuid.Parse(raw)
	if err != nil {
		return uuid.Nil, connect.NewError(connect.CodeInvalidArgument, errors.New(field+" must be a valid id"))
	}
	return id, nil
}

func (s *Service) ListFarms(ctx context.Context, _ *connect.Request[farmv1.ListFarmsRequest]) (*connect.Response[farmv1.ListFarmsResponse], error) {
	p, err := authorize(ctx, PermFarmsView)
	if err != nil {
		return nil, err
	}
	out := &farmv1.ListFarmsResponse{Farms: []*farmv1.Farm{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		// A farm is visible if any of its facilities is in scope.
		rows, err := tx.Query(ctx, `
			SELECT f.id::text, f.name, COALESCE(f.legal_entity_id::text, '')
			FROM farms f
			WHERE f.tenant_id = $1
			  AND (NOT $2::bool OR EXISTS (
			        SELECT 1 FROM facilities fa
			        WHERE fa.tenant_id = f.tenant_id AND fa.farm_id = f.id
			          AND fa.id = ANY($3::uuid[])))
			ORDER BY f.name, f.id`,
			p.TenantID, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var f farmv1.Farm
			if err := rows.Scan(&f.Id, &f.Name, &f.LegalEntityId); err != nil {
				return err
			}
			out.Farms = append(out.Farms, &f)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list farms", err)
	}
	return connect.NewResponse(out), nil
}

func (s *Service) CreateFarm(ctx context.Context, req *connect.Request[farmv1.CreateFarmRequest]) (*connect.Response[farmv1.CreateFarmResponse], error) {
	p, err := authorize(ctx, PermFarmsCreate)
	if err != nil {
		return nil, err
	}
	name, err := validName(req.Msg.GetName(), "name")
	if err != nil {
		return nil, err
	}
	var legalEntityID *uuid.UUID
	if raw := req.Msg.GetLegalEntityId(); raw != "" {
		id, err := parseUUID(raw, "legal_entity_id")
		if err != nil {
			return nil, err
		}
		legalEntityID = &id
	}

	farm := &farmv1.Farm{Name: name}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		if legalEntityID != nil {
			var one int
			err := tx.QueryRow(ctx, `SELECT 1 FROM legal_entities WHERE id = $1 AND tenant_id = $2`,
				*legalEntityID, p.TenantID).Scan(&one)
			if errors.Is(err, pgx.ErrNoRows) {
				return connect.NewError(connect.CodeInvalidArgument, errors.New("legal entity not found"))
			}
			if err != nil {
				return err
			}
			farm.LegalEntityId = legalEntityID.String()
		}
		if err := tx.QueryRow(ctx, `
			INSERT INTO farms (tenant_id, legal_entity_id, name) VALUES ($1, $2, $3)
			RETURNING id::text`, p.TenantID, legalEntityID, name).Scan(&farm.Id); err != nil {
			return err
		}
		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "farms.farm_created",
			Metadata: map[string]any{"farm_id": farm.Id, "name": name},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "create farm", err)
	}
	return connect.NewResponse(&farmv1.CreateFarmResponse{Farm: farm}), nil
}

func (s *Service) ListFacilities(ctx context.Context, req *connect.Request[farmv1.ListFacilitiesRequest]) (*connect.Response[farmv1.ListFacilitiesResponse], error) {
	// Any permission that backs a facility-scoped submission form also needs
	// this list to populate its own facility dropdown.
	p, err := authorizeAny(ctx, PermFacilitiesView,
		"eggs.collect", "eggs.transfer", "eggs.sell",
		"mortality.record", "mortality.approve",
		"feed.consume", "feed.issue", "feed.receive",
		"vaccination.record")
	if err != nil {
		return nil, err
	}
	var farmID *uuid.UUID
	if raw := req.Msg.GetFarmId(); raw != "" {
		id, err := parseUUID(raw, "farm_id")
		if err != nil {
			return nil, err
		}
		farmID = &id
	}
	out := &farmv1.ListFacilitiesResponse{Facilities: []*farmv1.Facility{}}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		scope, err := auth.AssignedFacilityIDsFor(ctx, tx, p)
		if err != nil {
			return err
		}
		rows, err := tx.Query(ctx, `
			SELECT id::text, farm_id::text, facility_type, name
			FROM facilities
			WHERE tenant_id = $1
			  AND ($2::uuid IS NULL OR farm_id = $2)
			  AND (NOT $3::bool OR id = ANY($4::uuid[]))
			ORDER BY name, id`,
			p.TenantID, farmID, scope.Restricted(), scope.Strings())
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var f farmv1.Facility
			if err := rows.Scan(&f.Id, &f.FarmId, &f.FacilityType, &f.Name); err != nil {
				return err
			}
			out.Facilities = append(out.Facilities, &f)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, s.fail(ctx, p, "list facilities", err)
	}
	return connect.NewResponse(out), nil
}

func (s *Service) CreateFacility(ctx context.Context, req *connect.Request[farmv1.CreateFacilityRequest]) (*connect.Response[farmv1.CreateFacilityResponse], error) {
	p, err := authorize(ctx, PermFacilitiesCreate)
	if err != nil {
		return nil, err
	}
	farmID, err := parseUUID(req.Msg.GetFarmId(), "farm_id")
	if err != nil {
		return nil, err
	}
	if _, ok := facilityTypes[req.Msg.GetFacilityType()]; !ok {
		return nil, connect.NewError(connect.CodeInvalidArgument, errors.New("facility_type is not a recognised type"))
	}
	name, err := validName(req.Msg.GetName(), "name")
	if err != nil {
		return nil, err
	}

	fac := &farmv1.Facility{FarmId: farmID.String(), FacilityType: req.Msg.GetFacilityType(), Name: name}
	err = database.WithTenant(ctx, s.db, p.TenantID, func(tx pgx.Tx) error {
		var one int
		err := tx.QueryRow(ctx, `SELECT 1 FROM farms WHERE id = $1 AND tenant_id = $2`, farmID, p.TenantID).Scan(&one)
		if errors.Is(err, pgx.ErrNoRows) {
			return connect.NewError(connect.CodeNotFound, errors.New("farm not found"))
		}
		if err != nil {
			return err
		}
		if err := tx.QueryRow(ctx, `
			INSERT INTO facilities (tenant_id, farm_id, facility_type, name) VALUES ($1, $2, $3, $4)
			RETURNING id::text`, p.TenantID, farmID, fac.FacilityType, name).Scan(&fac.Id); err != nil {
			return err
		}
		return audit.Record(ctx, tx, audit.Entry{
			TenantID: &p.TenantID, UserID: &p.UserID, Event: "farms.facility_created",
			Metadata: map[string]any{"facility_id": fac.Id, "farm_id": fac.FarmId, "facility_type": fac.FacilityType},
		})
	})
	if err != nil {
		return nil, s.fail(ctx, p, "create facility", err)
	}
	return connect.NewResponse(&farmv1.CreateFacilityResponse{Facility: fac}), nil
}
