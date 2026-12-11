// Package testapi builds the full Connect handler stack (the same interceptor
// chain as cmd/api) over a seeded throwaway Postgres, for API-level tests. It
// is imported only from _test.go files.
package testapi

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"connectrpc.com/connect"
	"github.com/jackc/pgx/v5/pgxpool"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/gen/farm/v1/farmv1connect"
	"farmops/internal/modules/analytics"
	"farmops/internal/modules/batches"
	"farmops/internal/modules/eggs"
	"farmops/internal/modules/farms"
	fhservice "farmops/internal/modules/health"
	"farmops/internal/modules/identity"
	"farmops/internal/platform/auth"
	"farmops/internal/platform/auth/ratelimit"
	"farmops/internal/platform/auth/session"
	"farmops/internal/platform/observability/logging"
	"farmops/internal/platform/observability/recovery"
	"farmops/internal/platform/testdb"
)

// Demo accounts from seeds/dev_seed.sql.
const (
	DemoPassword = "Demo12345!"
	Owner        = "mohit.pant@demo.sundarpoultry.test"
	Manager      = "asha.rao@demo.sundarpoultry.test"
	Supervisor   = "vikram.shah@demo.sundarpoultry.test"
	Worker       = "ramesh.kumar@demo.sundarpoultry.test"

	DemoTenantID = "11111111-1111-1111-1111-111111111111"
	// Seeded ids.
	RampurFarmID     = "55555555-5555-5555-5555-000000000001"
	GreenfieldFarmID = "55555555-5555-5555-5555-000000000002"
	Shed3ID          = "66666666-6666-6666-6666-000000000001"
	GreenfieldShed2  = "66666666-6666-6666-6666-000000000002"
	BatchR304ID      = "88888888-8888-8888-8888-000000000001"
)

type Env struct {
	Pool       *pgxpool.Pool
	Auth       farmv1connect.AuthServiceClient
	Farms      farmv1connect.FarmsServiceClient
	Batches    farmv1connect.BatchesServiceClient
	Dash       farmv1connect.DashboardServiceClient
	Eggs       farmv1connect.EggsServiceClient
	FeedHealth farmv1connect.FeedHealthServiceClient
}

// New seeds a fresh database and starts the server. Skips if TEST_DATABASE_URL
// is unset.
func New(t *testing.T) *Env {
	t.Helper()
	pool := testdb.New(t, testdb.Options{Seed: true})
	log, err := logging.New("error", "")
	if err != nil {
		t.Fatal(err)
	}
	sessions := session.NewService(pool)
	authSvc, err := identity.NewService(pool, sessions, ratelimit.New(), log, true)
	if err != nil {
		t.Fatal(err)
	}
	interceptors := connect.WithInterceptors(
		recovery.NewCorrelationInterceptor(),
		recovery.NewRecoveryInterceptor(log),
		auth.NewInterceptor(sessions, pool, log, auth.DefaultAccess),
	)
	mux := http.NewServeMux()
	mux.Handle(farmv1connect.NewAuthServiceHandler(authSvc, interceptors))
	mux.Handle(farmv1connect.NewDashboardServiceHandler(analytics.NewDashboardService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewFarmsServiceHandler(farms.NewService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewBatchesServiceHandler(batches.NewService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewEggsServiceHandler(eggs.NewService(pool, log), interceptors))
	mux.Handle(farmv1connect.NewFeedHealthServiceHandler(fhservice.NewFeedHealthService(pool, log), interceptors))
	srv := httptest.NewServer(mux)
	t.Cleanup(srv.Close)
	return &Env{
		Pool:       pool,
		Auth:       farmv1connect.NewAuthServiceClient(srv.Client(), srv.URL),
		Farms:      farmv1connect.NewFarmsServiceClient(srv.Client(), srv.URL),
		Batches:    farmv1connect.NewBatchesServiceClient(srv.Client(), srv.URL),
		Dash:       farmv1connect.NewDashboardServiceClient(srv.Client(), srv.URL),
		Eggs:       farmv1connect.NewEggsServiceClient(srv.Client(), srv.URL),
		FeedHealth: farmv1connect.NewFeedHealthServiceClient(srv.Client(), srv.URL),
	}
}

// Creds are the cookie values a browser holds after login.
type Creds struct{ Session, CSRF string }

// Login logs in with the demo password.
func (e *Env) Login(t *testing.T, email string) Creds {
	t.Helper()
	return e.LoginWith(t, email, DemoPassword)
}

func (e *Env) LoginWith(t *testing.T, email, pw string) Creds {
	t.Helper()
	resp, err := e.Auth.Login(context.Background(), connect.NewRequest(&farmv1.LoginRequest{Email: email, Password: pw}))
	if err != nil {
		t.Fatalf("login %s: %v", email, err)
	}
	var c Creds
	for _, ck := range (&http.Response{Header: resp.Header()}).Cookies() {
		switch ck.Name {
		case session.SessionCookieName:
			c.Session = ck.Value
		case session.CSRFCookieName:
			c.CSRF = ck.Value
		}
	}
	if c.Session == "" || c.CSRF == "" {
		t.Fatalf("login %s returned no cookies", email)
	}
	return c
}

// Req wraps msg with the session cookies and CSRF header. A zero Creds sends
// an unauthenticated request.
func Req[T any](c Creds, msg *T) *connect.Request[T] {
	req := connect.NewRequest(msg)
	if c.Session != "" {
		req.Header().Add("Cookie", (&http.Cookie{Name: session.SessionCookieName, Value: c.Session}).String())
		req.Header().Add("Cookie", (&http.Cookie{Name: session.CSRFCookieName, Value: c.CSRF}).String())
		req.Header().Set(session.CSRFHeader, c.CSRF)
	}
	return req
}

// WantCode fails the test unless err is a Connect error with the given code.
func WantCode(t *testing.T, err error, want connect.Code) {
	t.Helper()
	if err == nil {
		t.Fatalf("got success; want code %v", want)
	}
	if got := connect.CodeOf(err); got != want {
		t.Fatalf("code = %v (%v); want %v", got, err, want)
	}
}

// OtherTenant is a second, fully populated tenant used to prove isolation.
type OtherTenant struct {
	TenantID, OwnerEmail                                    string
	LegalEntityID, FarmID, FacilityID, FacilityID2, BatchID string
	TransferID                                              string // a `requested` transfer FacilityID -> FacilityID2
	GodownID                                                string
	EggGradeID                                              string
}

// SeedOtherTenant creates tenant "Other Co" via the privileged pool: an owner
// (same demo password) holding every farm/batch permission, one legal entity,
// one farm with two facilities, one batch of 500 birds, and one requested
// transfer of 100.
func (e *Env) SeedOtherTenant(t *testing.T) OtherTenant {
	t.Helper()
	ctx := context.Background()
	var o OtherTenant
	o.OwnerEmail = "owner@othertenant.test"
	var userID, roleID, memID string
	q := func(dest any, sql string, args ...any) {
		t.Helper()
		if err := e.Pool.QueryRow(ctx, sql, args...).Scan(dest); err != nil {
			t.Fatalf("%s: %v", sql, err)
		}
	}
	x := func(sql string, args ...any) {
		t.Helper()
		if _, err := e.Pool.Exec(ctx, sql, args...); err != nil {
			t.Fatalf("%s: %v", sql, err)
		}
	}
	q(&o.TenantID, `INSERT INTO tenants (name) VALUES ('Other Co') RETURNING id::text`)
	q(&userID, `INSERT INTO users (email, password_hash, display_name)
	            SELECT $1, password_hash, 'Other Owner' FROM users WHERE email = $2 RETURNING id::text`, o.OwnerEmail, Owner)
	q(&roleID, `INSERT INTO roles (tenant_id, name) VALUES ($1, 'owner') RETURNING id::text`, o.TenantID)
	x(`INSERT INTO role_permissions (role_id, permission_id)
	   SELECT $1, id FROM permissions WHERE code LIKE 'farms.%' OR code LIKE 'facilities.%' OR code LIKE 'batches.%' OR code LIKE 'eggs.%' OR code LIKE 'inventory.%'`, roleID)
	q(&memID, `INSERT INTO tenant_memberships (tenant_id, user_id) VALUES ($1, $2) RETURNING id::text`, o.TenantID, userID)
	x(`INSERT INTO user_roles (tenant_membership_id, role_id) VALUES ($1, $2)`, memID, roleID)
	q(&o.LegalEntityID, `INSERT INTO legal_entities (tenant_id, name) VALUES ($1, 'Other LE') RETURNING id::text`, o.TenantID)
	q(&o.FarmID, `INSERT INTO farms (tenant_id, legal_entity_id, name) VALUES ($1, $2, 'Other Farm') RETURNING id::text`, o.TenantID, o.LegalEntityID)
	q(&o.FacilityID, `INSERT INTO facilities (tenant_id, farm_id, facility_type, name) VALUES ($1, $2, 'layer_shed', 'Other Shed 1') RETURNING id::text`, o.TenantID, o.FarmID)
	q(&o.FacilityID2, `INSERT INTO facilities (tenant_id, farm_id, facility_type, name) VALUES ($1, $2, 'layer_shed', 'Other Shed 2') RETURNING id::text`, o.TenantID, o.FarmID)
	q(&o.BatchID, `INSERT INTO batches (tenant_id, code, source_type) VALUES ($1, 'OTHER-1', 'external_supplier') RETURNING id::text`, o.TenantID)
	x(`INSERT INTO batch_placements (tenant_id, batch_id, facility_id, quantity, placed_by) VALUES ($1,$2,$3,500,$4)`, o.TenantID, o.BatchID, o.FacilityID, userID)
	q(&o.TransferID, `INSERT INTO batch_transfers (tenant_id, batch_id, from_facility_id, to_facility_id, quantity, requested_by)
	                  VALUES ($1,$2,$3,$4,100,$5) RETURNING id::text`, o.TenantID, o.BatchID, o.FacilityID, o.FacilityID2, userID)

	// Egg infrastructure for cross-tenant isolation tests
	q(&o.GodownID, `INSERT INTO facilities (tenant_id, farm_id, facility_type, name) VALUES ($1, $2, 'godown', 'Other Godown') RETURNING id::text`, o.TenantID, o.FarmID)
	var unitID, catID, itemID string
	q(&unitID, `INSERT INTO units_of_measure (tenant_id, code, name) VALUES ($1, 'egg', 'Egg') RETURNING id::text`, o.TenantID)
	q(&catID, `INSERT INTO inventory_categories (tenant_id, code, name) VALUES ($1, 'eggs', 'Eggs') RETURNING id::text`, o.TenantID)
	q(&itemID, `INSERT INTO inventory_items (tenant_id, category_id, unit_id, code, name) VALUES ($1,$2,$3,'egg_a','Eggs A') RETURNING id::text`, o.TenantID, catID, unitID)
	q(&o.EggGradeID, `INSERT INTO egg_grades (tenant_id, code, name, inventory_item_id, sort_order) VALUES ($1,'A','Grade A',$2,1) RETURNING id::text`, o.TenantID, itemID)

	return o
}
