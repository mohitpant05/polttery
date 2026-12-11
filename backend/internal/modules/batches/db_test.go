package batches_test

import (
	"strings"
	"testing"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

	"farmops/internal/platform/database"
	"farmops/internal/testapi"
)

var phase2Tables = []string{"farms", "facilities", "batches", "batch_placements", "batch_transfers"}

func TestRLSIsolatesPhase2Tables(t *testing.T) {
	e := testapi.New(t)
	other := e.SeedOtherTenant(t)
	demo := uuid.MustParse(testapi.DemoTenantID)
	otherID := uuid.MustParse(other.TenantID)

	// Seeded demo tenant: 2 farms, 3 facilities (incl. the Phase 3 godown),
	// 1 batch, 1 placement, 0 transfers.
	// Other tenant: 1 farm, 3 facilities (incl. SeedOtherTenant's egg-test
	// godown), 1 batch, 1 placement, 1 transfer.
	want := map[uuid.UUID]map[string]int{
		demo:    {"farms": 2, "facilities": 3, "batches": 1, "batch_placements": 1, "batch_transfers": 0},
		otherID: {"farms": 1, "facilities": 3, "batches": 1, "batch_placements": 1, "batch_transfers": 1},
	}
	for tenant, tables := range want {
		err := database.WithTenant(bg, e.Pool, tenant, func(tx pgx.Tx) error {
			for _, table := range phase2Tables {
				var n int
				if err := tx.QueryRow(bg, `SELECT count(*) FROM `+table).Scan(&n); err != nil {
					return err
				}
				if n != tables[table] {
					t.Errorf("tenant %s sees %d rows in %s; want %d", tenant, n, table, tables[table])
				}
			}
			return nil
		})
		if err != nil {
			t.Fatal(err)
		}
	}

	// No tenant context at all: the app role sees nothing.
	tx, err := e.Pool.Begin(bg)
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = tx.Rollback(bg) }()
	if _, err := tx.Exec(bg, `SET LOCAL ROLE `+database.AppRole); err != nil {
		t.Fatal(err)
	}
	for _, table := range phase2Tables {
		var n int
		if err := tx.QueryRow(bg, `SELECT count(*) FROM `+table).Scan(&n); err != nil || n != 0 {
			t.Errorf("%s visible without tenant context: n=%d err=%v", table, n, err)
		}
	}
}

// Writes the app role must never be able to make, even when scoped to the
// right tenant. These are privilege (not RLS) failures, which is the point:
// the database refuses, independent of any application code.
func TestAppRoleCannotRewriteHistory(t *testing.T) {
	e := testapi.New(t)
	demo := uuid.MustParse(testapi.DemoTenantID)

	// A received transfer to try to corrupt.
	owner := e.Login(t, testapi.Owner)
	tid, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 100)
	if err != nil {
		t.Fatal(err)
	}
	if err := receive(e, owner, tid); err != nil {
		t.Fatal(err)
	}

	denied := []struct{ name, sql string }{
		{"placement quantity", `UPDATE batch_placements SET quantity = 1`},
		{"placement delete", `DELETE FROM batch_placements`},
		{"transfer quantity", `UPDATE batch_transfers SET quantity = 1`},
		{"transfer batch_id", `UPDATE batch_transfers SET batch_id = batch_id`},
		{"transfer from_facility_id", `UPDATE batch_transfers SET from_facility_id = to_facility_id`},
		{"transfer to_facility_id", `UPDATE batch_transfers SET to_facility_id = from_facility_id`},
		{"transfer requested_by", `UPDATE batch_transfers SET requested_by = received_by`},
		{"transfer delete", `DELETE FROM batch_transfers`},
		{"batch code", `UPDATE batches SET code = 'renamed'`},
		{"batch source_type", `UPDATE batches SET source_type = 'own_rearing'`},
		{"batch delete", `DELETE FROM batches`},
		{"farm update", `UPDATE farms SET name = 'x'`},
		{"facility update", `UPDATE facilities SET name = 'x'`},
		{"facility delete", `DELETE FROM facilities`},
	}
	for _, tc := range denied {
		err := database.WithTenant(bg, e.Pool, demo, func(tx pgx.Tx) error {
			_, err := tx.Exec(bg, tc.sql)
			return err
		})
		if err == nil || !strings.Contains(err.Error(), "permission denied") {
			t.Errorf("%s: err = %v; want permission denied", tc.name, err)
		}
	}

	// The transitions the workflow legitimately performs are allowed.
	err = database.WithTenant(bg, e.Pool, demo, func(tx pgx.Tx) error {
		_, err := tx.Exec(bg, `UPDATE batch_transfers SET status = status WHERE id = $1`, tid)
		return err
	})
	if err != nil {
		t.Errorf("status column must remain updatable: %v", err)
	}

	// Corrections are new rows: the received transfer is unchanged.
	var qty int64
	var status string
	_ = e.Pool.QueryRow(bg, `SELECT quantity, status FROM batch_transfers WHERE id = $1`, tid).Scan(&qty, &status)
	if qty != 100 || status != "received" {
		t.Fatalf("transfer = %d/%s", qty, status)
	}
}

func TestDatabaseRejectsCrossTenantReferencesAndBadData(t *testing.T) {
	e := testapi.New(t)
	other := e.SeedOtherTenant(t)
	exec := func(sql string, args ...any) error {
		_, err := e.Pool.Exec(bg, sql, args...)
		return err
	}
	// Even the privileged connection (no RLS) cannot link rows across tenants.
	if err := exec(`INSERT INTO facilities (tenant_id, farm_id, facility_type, name) VALUES ($1,$2,'layer_shed','x')`,
		testapi.DemoTenantID, other.FarmID); err == nil {
		t.Error("facility in tenant A pointing at tenant B's farm was accepted")
	}
	if err := exec(`INSERT INTO farms (tenant_id, legal_entity_id, name) VALUES ($1,$2,'x')`,
		testapi.DemoTenantID, other.LegalEntityID); err == nil {
		t.Error("farm pointing at another tenant's legal entity was accepted")
	}
	if err := exec(`INSERT INTO batch_placements (tenant_id, batch_id, facility_id, quantity, placed_by)
		VALUES ($1,$2,$3,5,'33333333-3333-3333-3333-000000000001')`,
		testapi.DemoTenantID, testapi.BatchR304ID, other.FacilityID); err == nil {
		t.Error("placement at another tenant's facility was accepted")
	}
	if err := exec(`INSERT INTO batch_transfers (tenant_id, batch_id, from_facility_id, to_facility_id, quantity, requested_by)
		VALUES ($1,$2,$3,$4,5,'33333333-3333-3333-3333-000000000001')`,
		testapi.DemoTenantID, other.BatchID, testapi.Shed3ID, testapi.GreenfieldShed2); err == nil {
		t.Error("transfer of another tenant's batch was accepted")
	}
	for name, sql := range map[string]string{
		"zero placement":      `INSERT INTO batch_placements (tenant_id, batch_id, facility_id, quantity, placed_by) VALUES ('` + testapi.DemoTenantID + `','` + testapi.BatchR304ID + `','` + testapi.Shed3ID + `',0,'33333333-3333-3333-3333-000000000001')`,
		"negative placement":  `INSERT INTO batch_placements (tenant_id, batch_id, facility_id, quantity, placed_by) VALUES ('` + testapi.DemoTenantID + `','` + testapi.BatchR304ID + `','` + testapi.Shed3ID + `',-1,'33333333-3333-3333-3333-000000000001')`,
		"self transfer":       `INSERT INTO batch_transfers (tenant_id, batch_id, from_facility_id, to_facility_id, quantity, requested_by) VALUES ('` + testapi.DemoTenantID + `','` + testapi.BatchR304ID + `','` + testapi.Shed3ID + `','` + testapi.Shed3ID + `',1,'33333333-3333-3333-3333-000000000001')`,
		"negative transfer":   `INSERT INTO batch_transfers (tenant_id, batch_id, from_facility_id, to_facility_id, quantity, requested_by) VALUES ('` + testapi.DemoTenantID + `','` + testapi.BatchR304ID + `','` + testapi.Shed3ID + `','` + testapi.GreenfieldShed2 + `',-1,'33333333-3333-3333-3333-000000000001')`,
		"bad facility type":   `INSERT INTO facilities (tenant_id, farm_id, facility_type, name) VALUES ('` + testapi.DemoTenantID + `','` + testapi.RampurFarmID + `','barn','x')`,
		"closed without time": `INSERT INTO batches (tenant_id, code, source_type, status) VALUES ('` + testapi.DemoTenantID + `','CL','own_rearing','closed')`,
	} {
		if err := exec(sql); err == nil {
			t.Errorf("%s was accepted", name)
		}
	}
}

// The app role must not be able to forge rows for another tenant (RLS WITH CHECK).
func TestAppRoleCannotInsertForAnotherTenant(t *testing.T) {
	e := testapi.New(t)
	other := e.SeedOtherTenant(t)
	demo := uuid.MustParse(testapi.DemoTenantID)
	err := database.WithTenant(bg, e.Pool, demo, func(tx pgx.Tx) error {
		_, err := tx.Exec(bg, `INSERT INTO farms (tenant_id, name) VALUES ($1, 'forged')`, other.TenantID)
		return err
	})
	if err == nil {
		t.Fatal("tenant A inserted a farm into tenant B")
	}
}
