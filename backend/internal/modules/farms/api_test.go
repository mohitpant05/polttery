package farms_test

import (
	"context"
	"strings"
	"testing"

	"connectrpc.com/connect"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/testapi"
)

var bg = context.Background()

func farmNames(t *testing.T, e *testapi.Env, c testapi.Creds) []string {
	t.Helper()
	r, err := e.Farms.ListFarms(bg, testapi.Req(c, &farmv1.ListFarmsRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	var names []string
	for _, f := range r.Msg.Farms {
		names = append(names, f.Name)
	}
	return names
}

func facilityNames(t *testing.T, e *testapi.Env, c testapi.Creds, farmID string) []string {
	t.Helper()
	r, err := e.Farms.ListFacilities(bg, testapi.Req(c, &farmv1.ListFacilitiesRequest{FarmId: farmID}))
	if err != nil {
		t.Fatal(err)
	}
	var names []string
	for _, f := range r.Msg.Facilities {
		names = append(names, f.Name)
	}
	return names
}

func eq(a, b []string) bool { return strings.Join(a, "|") == strings.Join(b, "|") }

func TestOwnerSeesEverythingAndRestrictedUsersDoNot(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	mgr := e.Login(t, testapi.Manager)
	sup := e.Login(t, testapi.Supervisor)

	if got := farmNames(t, e, owner); !eq(got, []string{"Greenfield Farm", "Rampur Layer Farm"}) {
		t.Fatalf("owner farms = %v", got)
	}
	if got := facilityNames(t, e, owner, ""); !eq(got, []string{"Greenfield Shed 2", "Rampur Main Godown", "Shed 3"}) {
		t.Fatalf("owner facilities = %v", got)
	}
	if got := facilityNames(t, e, owner, testapi.RampurFarmID); !eq(got, []string{"Rampur Main Godown", "Shed 3"}) {
		t.Fatalf("owner facilities of Rampur = %v", got)
	}

	// An extra facility nobody but the owner is assigned to.
	r, err := e.Farms.CreateFacility(bg, testapi.Req(owner, &farmv1.CreateFacilityRequest{
		FarmId: testapi.RampurFarmID, FacilityType: "godown", Name: "Rampur Godown"}))
	if err != nil {
		t.Fatal(err)
	}
	if r.Msg.Facility.FacilityType != "godown" || r.Msg.Facility.FarmId != testapi.RampurFarmID {
		t.Fatalf("created facility = %v", r.Msg.Facility)
	}

	// Manager: assigned Shed 3 + Greenfield Shed 2 -> sees both farms, not the godown.
	if got := farmNames(t, e, mgr); !eq(got, []string{"Greenfield Farm", "Rampur Layer Farm"}) {
		t.Fatalf("manager farms = %v", got)
	}
	if got := facilityNames(t, e, mgr, ""); !eq(got, []string{"Greenfield Shed 2", "Shed 3"}) {
		t.Fatalf("manager facilities = %v (must exclude the unassigned godown)", got)
	}
	// Supervisor: Shed 3 only; has facilities.view but not farms.view.
	if got := facilityNames(t, e, sup, ""); !eq(got, []string{"Shed 3"}) {
		t.Fatalf("supervisor facilities = %v", got)
	}
	_, err = e.Farms.ListFarms(bg, testapi.Req(sup, &farmv1.ListFarmsRequest{}))
	testapi.WantCode(t, err, connect.CodePermissionDenied)

	// A farm is visible if ANY of its facilities is assigned: drop the manager's
	// Greenfield assignment and Greenfield Farm disappears; asking for its
	// facilities returns nothing.
	if _, err := e.Pool.Exec(bg, `DELETE FROM user_assignments WHERE id = '77777777-7777-7777-7777-000000000002'`); err != nil {
		t.Fatal(err)
	}
	if got := farmNames(t, e, mgr); !eq(got, []string{"Rampur Layer Farm"}) {
		t.Fatalf("manager farms after unassigning Greenfield = %v", got)
	}
	if got := facilityNames(t, e, mgr, testapi.GreenfieldFarmID); len(got) != 0 {
		t.Fatalf("manager sees Greenfield facilities = %v", got)
	}
	if got := facilityNames(t, e, mgr, ""); !eq(got, []string{"Shed 3"}) {
		t.Fatalf("manager facilities = %v", got)
	}
}

func TestCreateFarmAndFacility(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	mgr := e.Login(t, testapi.Manager)

	t.Run("owner creates a farm", func(t *testing.T) {
		r, err := e.Farms.CreateFarm(bg, testapi.Req(owner, &farmv1.CreateFarmRequest{Name: "  Hillside Farm  "}))
		if err != nil {
			t.Fatal(err)
		}
		if r.Msg.Farm.Name != "Hillside Farm" || r.Msg.Farm.Id == "" || r.Msg.Farm.LegalEntityId != "" {
			t.Fatalf("farm = %v", r.Msg.Farm)
		}
	})
	t.Run("manager lacks farms.create and facilities.create", func(t *testing.T) {
		_, err := e.Farms.CreateFarm(bg, testapi.Req(mgr, &farmv1.CreateFarmRequest{Name: "Nope"}))
		testapi.WantCode(t, err, connect.CodePermissionDenied)
		_, err = e.Farms.CreateFacility(bg, testapi.Req(mgr, &farmv1.CreateFacilityRequest{
			FarmId: testapi.RampurFarmID, FacilityType: "layer_shed", Name: "Nope"}))
		testapi.WantCode(t, err, connect.CodePermissionDenied)
	})
	t.Run("validation", func(t *testing.T) {
		for name, req := range map[string]*farmv1.CreateFarmRequest{
			"empty name":      {Name: "  "},
			"long name":       {Name: strings.Repeat("n", 121)},
			"bad legal ent":   {Name: "F", LegalEntityId: "zzz"},
			"unknown legal e": {Name: "F", LegalEntityId: "00000000-0000-0000-0000-0000000000ff"},
		} {
			_, err := e.Farms.CreateFarm(bg, testapi.Req(owner, req))
			if connect.CodeOf(err) != connect.CodeInvalidArgument {
				t.Errorf("%s: code = %v; want InvalidArgument", name, connect.CodeOf(err))
			}
		}
		for name, req := range map[string]*farmv1.CreateFacilityRequest{
			"bad type":    {FarmId: testapi.RampurFarmID, FacilityType: "barn", Name: "x"},
			"empty type":  {FarmId: testapi.RampurFarmID, Name: "x"},
			"empty name":  {FarmId: testapi.RampurFarmID, FacilityType: "godown", Name: ""},
			"bad farm id": {FarmId: "x", FacilityType: "godown", Name: "x"},
			"empty farm":  {FacilityType: "godown", Name: "x"},
		} {
			_, err := e.Farms.CreateFacility(bg, testapi.Req(owner, req))
			if connect.CodeOf(err) != connect.CodeInvalidArgument {
				t.Errorf("%s: code = %v; want InvalidArgument", name, connect.CodeOf(err))
			}
		}
		_, err := e.Farms.CreateFacility(bg, testapi.Req(owner, &farmv1.CreateFacilityRequest{
			FarmId: "00000000-0000-0000-0000-0000000000ff", FacilityType: "godown", Name: "x"}))
		testapi.WantCode(t, err, connect.CodeNotFound)
		_, err = e.Farms.ListFacilities(bg, testapi.Req(owner, &farmv1.ListFacilitiesRequest{FarmId: "junk"}))
		testapi.WantCode(t, err, connect.CodeInvalidArgument)
	})
	t.Run("audit rows carry actor and ids", func(t *testing.T) {
		var n int
		if err := e.Pool.QueryRow(bg, `SELECT count(*) FROM audit_logs WHERE event = 'farms.farm_created'
			AND tenant_id = $1 AND user_id = '33333333-3333-3333-3333-000000000001'`, testapi.DemoTenantID).Scan(&n); err != nil || n != 1 {
			t.Fatalf("farm_created audit rows = %d (err %v)", n, err)
		}
	})
}

func TestUnauthenticatedAndWorker(t *testing.T) {
	e := testapi.New(t)
	worker := e.Login(t, testapi.Worker)
	calls := map[string]func(c testapi.Creds) error{
		"ListFarms": func(c testapi.Creds) error {
			_, err := e.Farms.ListFarms(bg, testapi.Req(c, &farmv1.ListFarmsRequest{}))
			return err
		},
		"ListFacilities": func(c testapi.Creds) error {
			_, err := e.Farms.ListFacilities(bg, testapi.Req(c, &farmv1.ListFacilitiesRequest{}))
			return err
		},
		"CreateFarm": func(c testapi.Creds) error {
			_, err := e.Farms.CreateFarm(bg, testapi.Req(c, &farmv1.CreateFarmRequest{Name: "x"}))
			return err
		},
		"CreateFacility": func(c testapi.Creds) error {
			_, err := e.Farms.CreateFacility(bg, testapi.Req(c, &farmv1.CreateFacilityRequest{FarmId: testapi.RampurFarmID, FacilityType: "other", Name: "x"}))
			return err
		},
	}
	for name, call := range calls {
		if connect.CodeOf(call(worker)) != connect.CodePermissionDenied {
			t.Errorf("%s as worker: want PermissionDenied", name)
		}
		if connect.CodeOf(call(testapi.Creds{})) != connect.CodeUnauthenticated {
			t.Errorf("%s without session: want Unauthenticated", name)
		}
	}
}

func TestCrossTenantFarmIsolation(t *testing.T) {
	e := testapi.New(t)
	other := e.SeedOtherTenant(t)
	owner := e.Login(t, testapi.Owner)
	otherOwner := e.Login(t, other.OwnerEmail)

	if got := farmNames(t, e, owner); !eq(got, []string{"Greenfield Farm", "Rampur Layer Farm"}) {
		t.Fatalf("Sundar owner sees farms %v", got)
	}
	if got := farmNames(t, e, otherOwner); !eq(got, []string{"Other Farm"}) {
		t.Fatalf("Other owner sees farms %v", got)
	}
	// Asking for another tenant's farm id returns nothing, not an error leak.
	if got := facilityNames(t, e, owner, other.FarmID); len(got) != 0 {
		t.Fatalf("Sundar owner listed Other Co's facilities: %v", got)
	}
	_, err := e.Farms.CreateFacility(bg, testapi.Req(owner, &farmv1.CreateFacilityRequest{
		FarmId: other.FarmID, FacilityType: "layer_shed", Name: "intruder"}))
	testapi.WantCode(t, err, connect.CodeNotFound)
	_, err = e.Farms.CreateFarm(bg, testapi.Req(owner, &farmv1.CreateFarmRequest{Name: "F", LegalEntityId: other.LegalEntityID}))
	testapi.WantCode(t, err, connect.CodeInvalidArgument)
}
