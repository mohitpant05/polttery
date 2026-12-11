package batches_test

import (
	"context"
	"strings"
	"sync"
	"testing"
	"time"

	"connectrpc.com/connect"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/testapi"
)

var bg = context.Background()

func mustFacility(t *testing.T, e *testapi.Env, c testapi.Creds, farmID, name string) string {
	t.Helper()
	r, err := e.Farms.CreateFacility(bg, testapi.Req(c, &farmv1.CreateFacilityRequest{FarmId: farmID, FacilityType: "layer_shed", Name: name}))
	if err != nil {
		t.Fatalf("create facility %s: %v", name, err)
	}
	return r.Msg.Facility.Id
}

func listBatches(t *testing.T, e *testapi.Env, c testapi.Creds) map[string]*farmv1.BatchSummary {
	t.Helper()
	r, err := e.Batches.ListBatches(bg, testapi.Req(c, &farmv1.ListBatchesRequest{}))
	if err != nil {
		t.Fatalf("list batches: %v", err)
	}
	out := map[string]*farmv1.BatchSummary{}
	for _, b := range r.Msg.Batches {
		out[b.Code] = b
	}
	return out
}

func liveAt(b *farmv1.BatchSummary, facilityID string) int64 {
	for _, f := range b.ByFacility {
		if f.FacilityId == facilityID {
			return f.LiveCount
		}
	}
	return 0
}

func requestTransfer(e *testapi.Env, c testapi.Creds, batch, from, to string, qty int64) (string, error) {
	r, err := e.Batches.RequestBatchTransfer(bg, testapi.Req(c, &farmv1.RequestBatchTransferRequest{
		BatchId: batch, FromFacilityId: from, ToFacilityId: to, Quantity: qty}))
	if err != nil {
		return "", err
	}
	return r.Msg.TransferId, nil
}

func receive(e *testapi.Env, c testapi.Creds, transferID string) error {
	_, err := e.Batches.ReceiveBatchTransfer(bg, testapi.Req(c, &farmv1.ReceiveBatchTransferRequest{TransferId: transferID}))
	return err
}

func TestOwnerSeesSeededBatch(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	// 12000 placed, minus the seed's one approved 8-bird mortality record
	// (migration 000005 / seeds/dev_seed.sql) = 11992.
	b := listBatches(t, e, owner)["Batch R3-04"]
	if b == nil || b.TotalLiveCount != 11992 || liveAt(b, testapi.Shed3ID) != 11992 || b.Status != "active" {
		t.Fatalf("unexpected seeded batch: %v", b)
	}
	if len(b.ByFacility) != 1 || b.ByFacility[0].FacilityName != "Shed 3" {
		t.Fatalf("by_facility = %v", b.ByFacility)
	}
}

func TestListBatchesIsFilteredToAssignedFacilities(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	sup := e.Login(t, testapi.Supervisor) // assigned: Shed 3 only
	mgr := e.Login(t, testapi.Manager)    // assigned: Shed 3 + Greenfield Shed 2

	// A batch that lives only at Greenfield Shed 2.
	if _, err := e.Batches.CreateBatch(bg, testapi.Req(owner, &farmv1.CreateBatchRequest{
		Code: "G2-01", SourceType: "external_supplier", FacilityId: testapi.GreenfieldShed2, Quantity: 3000})); err != nil {
		t.Fatal(err)
	}

	if got := listBatches(t, e, owner); len(got) != 2 {
		t.Fatalf("unassigned owner sees %d batches; want 2", len(got))
	}
	got := listBatches(t, e, sup)
	if len(got) != 1 || got["Batch R3-04"] == nil {
		t.Fatalf("supervisor (Shed 3 only) sees %v; want only Batch R3-04", got)
	}
	if got := listBatches(t, e, mgr); len(got) != 2 {
		t.Fatalf("manager (both sheds) sees %d batches; want 2", len(got))
	}

	// Move 5000 R3-04 birds to Greenfield Shed 2. The supervisor (Shed 3 only)
	// still sees the batch -- it touches Shed 3 -- but must not see counts at
	// the facility they are not assigned to, nor a total that includes them.
	tid, err := requestTransfer(e, sup, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 5000)
	if err != nil {
		t.Fatal(err)
	}
	if err := receive(e, mgr, tid); err != nil {
		t.Fatal(err)
	}
	b := listBatches(t, e, sup)["Batch R3-04"]
	if b.TotalLiveCount != 6992 || len(b.ByFacility) != 1 || b.ByFacility[0].FacilityId != testapi.Shed3ID {
		t.Fatalf("supervisor view leaks out-of-scope counts: %v", b)
	}
	b = listBatches(t, e, owner)["Batch R3-04"]
	if b.TotalLiveCount != 11992 || liveAt(b, testapi.Shed3ID) != 6992 || liveAt(b, testapi.GreenfieldShed2) != 5000 {
		t.Fatalf("owner view = %v", b)
	}
}

func TestCreateBatch(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	mgr := e.Login(t, testapi.Manager)
	shed9 := mustFacility(t, e, owner, testapi.RampurFarmID, "Shed 9") // not assigned to anyone

	create := func(c testapi.Creds, code, src, fac string, qty int64) (*farmv1.CreateBatchResponse, error) {
		r, err := e.Batches.CreateBatch(bg, testapi.Req(c, &farmv1.CreateBatchRequest{Code: code, SourceType: src, FacilityId: fac, Quantity: qty}))
		if err != nil {
			return nil, err
		}
		return r.Msg, nil
	}

	t.Run("manager cannot place birds at an unassigned facility", func(t *testing.T) {
		_, err := create(mgr, "M-DENIED", "own_rearing", shed9, 100)
		testapi.WantCode(t, err, connect.CodePermissionDenied)
		if _, ok := listBatches(t, e, owner)["M-DENIED"]; ok {
			t.Fatal("denied request still created a batch")
		}
	})
	t.Run("manager can place birds at an assigned facility", func(t *testing.T) {
		r, err := create(mgr, "M-OK", "own_rearing", testapi.GreenfieldShed2, 2500)
		if err != nil {
			t.Fatal(err)
		}
		if r.Batch.TotalLiveCount != 2500 || r.Batch.Status != "active" || liveAt(r.Batch, testapi.GreenfieldShed2) != 2500 {
			t.Fatalf("response = %v", r.Batch)
		}
	})
	t.Run("duplicate code is rejected and leaves no orphan rows", func(t *testing.T) {
		var batchesBefore, placementsBefore int
		count := func() (int, int) {
			var b, p int
			_ = e.Pool.QueryRow(bg, `SELECT count(*) FROM batches`).Scan(&b)
			_ = e.Pool.QueryRow(bg, `SELECT count(*) FROM batch_placements`).Scan(&p)
			return b, p
		}
		batchesBefore, placementsBefore = count()
		_, err := create(owner, "M-OK", "own_rearing", testapi.Shed3ID, 10)
		testapi.WantCode(t, err, connect.CodeAlreadyExists)
		b, p := count()
		if b != batchesBefore || p != placementsBefore {
			t.Fatalf("rows changed after rejected create: batches %d->%d placements %d->%d", batchesBefore, b, placementsBefore, p)
		}
	})
	t.Run("a batch and its first placement always exist together", func(t *testing.T) {
		var orphans int
		if err := e.Pool.QueryRow(bg, `SELECT count(*) FROM batches b WHERE NOT EXISTS
			(SELECT 1 FROM batch_placements p WHERE p.batch_id = b.id)`).Scan(&orphans); err != nil || orphans != 0 {
			t.Fatalf("batches without a placement: %d (err %v)", orphans, err)
		}
	})
	t.Run("input validation", func(t *testing.T) {
		long := strings.Repeat("x", 65)
		cases := []struct {
			name, code, src, fac string
			qty                  int64
		}{
			{"zero quantity", "V1", "own_rearing", testapi.Shed3ID, 0},
			{"negative quantity", "V2", "own_rearing", testapi.Shed3ID, -5},
			{"absurd quantity", "V3", "own_rearing", testapi.Shed3ID, 1 << 40},
			{"bad source type", "V4", "stolen", testapi.Shed3ID, 5},
			{"empty code", "   ", "own_rearing", testapi.Shed3ID, 5},
			{"code too long", long, "own_rearing", testapi.Shed3ID, 5},
			{"facility not a uuid", "V5", "own_rearing", "nope", 5},
			{"empty facility", "V6", "own_rearing", "", 5},
		}
		for _, tc := range cases {
			_, err := create(owner, tc.code, tc.src, tc.fac, tc.qty)
			if connect.CodeOf(err) != connect.CodeInvalidArgument {
				t.Errorf("%s: code = %v (%v); want InvalidArgument", tc.name, connect.CodeOf(err), err)
			}
		}
		_, err := create(owner, "V7", "own_rearing", "00000000-0000-0000-0000-0000000000ff", 5)
		testapi.WantCode(t, err, connect.CodeNotFound)
	})
	t.Run("supervisor lacks batches.create", func(t *testing.T) {
		_, err := create(e.Login(t, testapi.Supervisor), "S-1", "own_rearing", testapi.Shed3ID, 5)
		testapi.WantCode(t, err, connect.CodePermissionDenied)
	})
}

func TestTransferLifecycle(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	sup := e.Login(t, testapi.Supervisor) // Shed 3 only; has batches.transfer
	mgr := e.Login(t, testapi.Manager)    // Shed 3 + Greenfield Shed 2

	t.Run("cannot transfer more than the live count at the source", func(t *testing.T) {
		_, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 11993)
		testapi.WantCode(t, err, connect.CodeInvalidArgument)
		if !strings.Contains(err.Error(), "11992") {
			t.Errorf("error should name the live count: %v", err)
		}
		// A facility with no birds of this batch has zero live birds.
		_, err = requestTransfer(e, owner, testapi.BatchR304ID, testapi.GreenfieldShed2, testapi.Shed3ID, 1)
		testapi.WantCode(t, err, connect.CodeInvalidArgument)
	})
	t.Run("invalid transfers", func(t *testing.T) {
		for name, args := range map[string][]any{
			"zero":      {testapi.Shed3ID, testapi.GreenfieldShed2, int64(0)},
			"negative":  {testapi.Shed3ID, testapi.GreenfieldShed2, int64(-1)},
			"same":      {testapi.Shed3ID, testapi.Shed3ID, int64(1)},
			"bad from":  {"x", testapi.GreenfieldShed2, int64(1)},
			"bad to":    {testapi.Shed3ID, "x", int64(1)},
			"empty all": {"", "", int64(1)},
		} {
			_, err := requestTransfer(e, owner, testapi.BatchR304ID, args[0].(string), args[1].(string), args[2].(int64))
			if connect.CodeOf(err) != connect.CodeInvalidArgument {
				t.Errorf("%s: code = %v; want InvalidArgument", name, connect.CodeOf(err))
			}
		}
		_, err := requestTransfer(e, owner, "bad", testapi.Shed3ID, testapi.GreenfieldShed2, 1)
		testapi.WantCode(t, err, connect.CodeInvalidArgument)
		_, err = requestTransfer(e, owner, "00000000-0000-0000-0000-0000000000ff", testapi.Shed3ID, testapi.GreenfieldShed2, 1)
		testapi.WantCode(t, err, connect.CodeNotFound)
		_, err = requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, "00000000-0000-0000-0000-0000000000ff", 1)
		testapi.WantCode(t, err, connect.CodeNotFound)
	})
	t.Run("restricted caller cannot send from a facility they are not assigned to", func(t *testing.T) {
		_, err := requestTransfer(e, sup, testapi.BatchR304ID, testapi.GreenfieldShed2, testapi.Shed3ID, 1)
		testapi.WantCode(t, err, connect.CodePermissionDenied)
	})

	// Request 5000 Shed 3 -> Greenfield Shed 2.
	tid, err := requestTransfer(e, sup, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 5000)
	if err != nil {
		t.Fatal(err)
	}
	t.Run("a requested transfer does not move birds", func(t *testing.T) {
		b := listBatches(t, e, owner)["Batch R3-04"]
		if liveAt(b, testapi.Shed3ID) != 11992 || liveAt(b, testapi.GreenfieldShed2) != 0 {
			t.Fatalf("counts moved before receipt: %v", b)
		}
	})
	t.Run("receiving into a facility the caller is not assigned to is denied", func(t *testing.T) {
		testapi.WantCode(t, receive(e, sup, tid), connect.CodePermissionDenied) // sup is not on Greenfield Shed 2
		var status string
		_ = e.Pool.QueryRow(bg, `SELECT status FROM batch_transfers WHERE id = $1`, tid).Scan(&status)
		if status != "requested" {
			t.Fatalf("status after denied receive = %q", status)
		}
	})
	t.Run("unknown or malformed transfer id", func(t *testing.T) {
		testapi.WantCode(t, receive(e, mgr, "00000000-0000-0000-0000-0000000000ff"), connect.CodeNotFound)
		testapi.WantCode(t, receive(e, mgr, "junk"), connect.CodeInvalidArgument)
	})
	t.Run("receipt by the assigned destination moves the birds", func(t *testing.T) {
		if err := receive(e, mgr, tid); err != nil {
			t.Fatal(err)
		}
		b := listBatches(t, e, owner)["Batch R3-04"]
		if b.TotalLiveCount != 11992 || liveAt(b, testapi.Shed3ID) != 6992 || liveAt(b, testapi.GreenfieldShed2) != 5000 {
			t.Fatalf("after receipt: %v", b)
		}
		var by, status string
		_ = e.Pool.QueryRow(bg, `SELECT status, received_by::text FROM batch_transfers WHERE id = $1`, tid).Scan(&status, &by)
		if status != "received" || by != "33333333-3333-3333-3333-000000000002" {
			t.Fatalf("status=%q received_by=%q", status, by)
		}
	})
	t.Run("receiving twice is rejected and not re-applied", func(t *testing.T) {
		testapi.WantCode(t, receive(e, mgr, tid), connect.CodeFailedPrecondition)
		testapi.WantCode(t, receive(e, owner, tid), connect.CodeFailedPrecondition)
		b := listBatches(t, e, owner)["Batch R3-04"]
		if liveAt(b, testapi.Shed3ID) != 6992 || liveAt(b, testapi.GreenfieldShed2) != 5000 {
			t.Fatalf("second receipt changed counts: %v", b)
		}
	})
	t.Run("a transfer whose source no longer has the birds cannot be received", func(t *testing.T) {
		// Both requests pass (requests do not reserve birds): 6992 live at Shed 3.
		t1, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 5000)
		if err != nil {
			t.Fatal(err)
		}
		t2, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 5000)
		if err != nil {
			t.Fatal(err)
		}
		if err := receive(e, owner, t1); err != nil {
			t.Fatal(err)
		}
		testapi.WantCode(t, receive(e, owner, t2), connect.CodeFailedPrecondition)
		b := listBatches(t, e, owner)["Batch R3-04"]
		if liveAt(b, testapi.Shed3ID) != 1992 || b.TotalLiveCount != 11992 {
			t.Fatalf("source went wrong: %v", b)
		}
	})
	t.Run("a restricted caller assigned to neither end cannot see the transfer", func(t *testing.T) {
		shed9 := mustFacility(t, e, owner, testapi.RampurFarmID, "Shed 9")
		t3, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.GreenfieldShed2, shed9, 10)
		if err != nil {
			t.Fatal(err)
		}
		testapi.WantCode(t, receive(e, sup, t3), connect.CodeNotFound) // sup: Shed 3 only
	})
}

// Two requests that each fit on their own are both accepted (requests do not
// reserve birds). Receiving them concurrently must still never take the source
// below zero: the batch row lock serialises receipts and each re-checks.
func TestConcurrentReceivesNeverOverdrawSource(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	var ids []string
	for i := 0; i < 4; i++ {
		id, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 5000)
		if err != nil {
			t.Fatal(err)
		}
		ids = append(ids, id)
	}
	errs := make([]error, len(ids))
	var wg sync.WaitGroup
	for i, id := range ids {
		wg.Add(1)
		go func() {
			defer wg.Done()
			errs[i] = receive(e, owner, id)
		}()
	}
	wg.Wait()
	ok := 0
	for _, err := range errs {
		switch {
		case err == nil:
			ok++
		case connect.CodeOf(err) != connect.CodeFailedPrecondition:
			t.Errorf("unexpected error: %v", err)
		}
	}
	if ok != 2 { // 11992 birds (12000 seeded minus the seed's 8-bird approved mortality): exactly two 5000-bird receipts fit
		t.Fatalf("%d receipts succeeded; want exactly 2", ok)
	}
	b := listBatches(t, e, owner)["Batch R3-04"]
	if liveAt(b, testapi.Shed3ID) != 1992 || liveAt(b, testapi.GreenfieldShed2) != 10000 {
		t.Fatalf("counts = %v", b)
	}
}

func TestCloseBatch(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	sup := e.Login(t, testapi.Supervisor)

	close := func(c testapi.Creds, id string) error {
		_, err := e.Batches.CloseBatch(bg, testapi.Req(c, &farmv1.CloseBatchRequest{BatchId: id}))
		return err
	}

	t.Run("refused while live birds remain, naming the count", func(t *testing.T) {
		err := close(owner, testapi.BatchR304ID)
		testapi.WantCode(t, err, connect.CodeFailedPrecondition)
		if !strings.Contains(err.Error(), "11992") {
			t.Errorf("error should name the remaining count: %v", err)
		}
		if b := listBatches(t, e, owner)["Batch R3-04"]; b.Status != "active" {
			t.Fatalf("status = %s", b.Status)
		}
	})
	t.Run("requires batches.close", func(t *testing.T) {
		testapi.WantCode(t, close(sup, testapi.BatchR304ID), connect.CodePermissionDenied)
	})
	t.Run("malformed and unknown ids", func(t *testing.T) {
		testapi.WantCode(t, close(owner, "x"), connect.CodeInvalidArgument)
		testapi.WantCode(t, close(owner, "00000000-0000-0000-0000-0000000000ff"), connect.CodeNotFound)
	})
	t.Run("a batch with zero live birds closes, once, and then rejects movements", func(t *testing.T) {
		// Nothing in this phase can reduce a batch's live count (mortality and
		// sales are later phases), so a zero-bird batch can only be produced
		// through the privileged connection. This exercises the closure path.
		var id string
		if err := e.Pool.QueryRow(bg, `INSERT INTO batches (tenant_id, code, source_type)
			VALUES ($1, 'EMPTY-1', 'own_rearing') RETURNING id::text`, testapi.DemoTenantID).Scan(&id); err != nil {
			t.Fatal(err)
		}
		if err := close(owner, id); err != nil {
			t.Fatal(err)
		}
		testapi.WantCode(t, close(owner, id), connect.CodeFailedPrecondition)
		var status string
		var closedAt *string
		_ = e.Pool.QueryRow(bg, `SELECT status, closed_at::text FROM batches WHERE id = $1`, id).Scan(&status, &closedAt)
		if status != "closed" || closedAt == nil {
			t.Fatalf("status=%s closed_at=%v", status, closedAt)
		}
		_, err := requestTransfer(e, owner, id, testapi.Shed3ID, testapi.GreenfieldShed2, 1)
		testapi.WantCode(t, err, connect.CodeFailedPrecondition)
	})
	t.Run("a restricted caller cannot close a batch they cannot see", func(t *testing.T) {
		// Give the supervisor batches.close for this case only.
		if _, err := e.Pool.Exec(bg, `INSERT INTO role_permissions (role_id, permission_id)
			SELECT '22222222-2222-2222-2222-000000000003', id FROM permissions WHERE code = 'batches.close'`); err != nil {
			t.Fatal(err)
		}
		sup2 := e.Login(t, testapi.Supervisor)
		var id string
		if err := e.Pool.QueryRow(bg, `INSERT INTO batches (tenant_id, code, source_type)
			VALUES ($1, 'EMPTY-2', 'own_rearing') RETURNING id::text`, testapi.DemoTenantID).Scan(&id); err != nil {
			t.Fatal(err)
		}
		testapi.WantCode(t, close(sup2, id), connect.CodeNotFound)
		// With birds present at their own facility the error must not leak totals.
		err := close(sup2, testapi.BatchR304ID)
		testapi.WantCode(t, err, connect.CodeFailedPrecondition)
		if strings.Contains(err.Error(), "11992") {
			t.Errorf("restricted caller was told the batch-wide count: %v", err)
		}
	})
}

func TestAuthorizationAndAuthentication(t *testing.T) {
	e := testapi.New(t)
	worker := e.Login(t, testapi.Worker) // holds none of the new permissions

	checks := map[string]func(c testapi.Creds) error{
		"CreateBatch": func(c testapi.Creds) error {
			_, err := e.Batches.CreateBatch(bg, testapi.Req(c, &farmv1.CreateBatchRequest{Code: "W", SourceType: "own_rearing", FacilityId: testapi.Shed3ID, Quantity: 1}))
			return err
		},
		"RequestBatchTransfer": func(c testapi.Creds) error {
			_, err := requestTransfer(e, c, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 1)
			return err
		},
		"ReceiveBatchTransfer": func(c testapi.Creds) error { return receive(e, c, "00000000-0000-0000-0000-0000000000ff") },
		"CloseBatch": func(c testapi.Creds) error {
			_, err := e.Batches.CloseBatch(bg, testapi.Req(c, &farmv1.CloseBatchRequest{BatchId: testapi.BatchR304ID}))
			return err
		},
	}
	for name, call := range checks {
		testapi.WantCode(t, call(worker), connect.CodePermissionDenied)
		if connect.CodeOf(call(testapi.Creds{})) != connect.CodeUnauthenticated {
			t.Errorf("%s without a session must be Unauthenticated", name)
		}
	}

	// ListBatches accepts eggs.collect too (it backs the collection form's
	// own batch dropdown, same reasoning as eggs.ListEggGrades) -- the
	// worker CAN call it now; only a missing session is still rejected.
	if _, err := e.Batches.ListBatches(bg, testapi.Req(worker, &farmv1.ListBatchesRequest{})); err != nil {
		t.Fatalf("worker (eggs.collect) should be able to list batches: %v", err)
	}
	if _, err := e.Batches.ListBatches(bg, testapi.Req(testapi.Creds{}, &farmv1.ListBatchesRequest{})); connect.CodeOf(err) != connect.CodeUnauthenticated {
		t.Errorf("ListBatches without a session must be Unauthenticated")
	}
}

func TestCrossTenantIsolation(t *testing.T) {
	e := testapi.New(t)
	other := e.SeedOtherTenant(t)
	owner := e.Login(t, testapi.Owner)         // Sundar Poultry Group
	otherOwner := e.Login(t, other.OwnerEmail) // Other Co

	t.Run("each tenant sees only its own batches", func(t *testing.T) {
		mine := listBatches(t, e, owner)
		if len(mine) != 1 || mine["Batch R3-04"] == nil {
			t.Fatalf("Sundar owner sees %v", mine)
		}
		theirs := listBatches(t, e, otherOwner)
		if len(theirs) != 1 || theirs["OTHER-1"] == nil || theirs["OTHER-1"].TotalLiveCount != 500 {
			t.Fatalf("Other owner sees %v", theirs)
		}
	})
	t.Run("cannot place birds at another tenant's facility", func(t *testing.T) {
		_, err := e.Batches.CreateBatch(bg, testapi.Req(owner, &farmv1.CreateBatchRequest{
			Code: "X1", SourceType: "own_rearing", FacilityId: other.FacilityID, Quantity: 5}))
		testapi.WantCode(t, err, connect.CodeNotFound)
	})
	t.Run("cannot transfer another tenant's batch or into its facility", func(t *testing.T) {
		_, err := requestTransfer(e, owner, other.BatchID, other.FacilityID, other.FacilityID2, 1)
		testapi.WantCode(t, err, connect.CodeNotFound)
		_, err = requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, other.FacilityID, 1)
		testapi.WantCode(t, err, connect.CodeNotFound)
	})
	t.Run("cannot receive or close another tenant's records", func(t *testing.T) {
		testapi.WantCode(t, receive(e, owner, other.TransferID), connect.CodeNotFound)
		_, err := e.Batches.CloseBatch(bg, testapi.Req(owner, &farmv1.CloseBatchRequest{BatchId: other.BatchID}))
		testapi.WantCode(t, err, connect.CodeNotFound)
		var status string
		_ = e.Pool.QueryRow(bg, `SELECT status FROM batch_transfers WHERE id = $1`, other.TransferID).Scan(&status)
		if status != "requested" {
			t.Fatalf("other tenant's transfer changed to %q", status)
		}
	})
	t.Run("the other tenant's batch code does not collide with ours", func(t *testing.T) {
		// (tenant_id, code) is the unique key: same code in two tenants is fine.
		if _, err := e.Batches.CreateBatch(bg, testapi.Req(otherOwner, &farmv1.CreateBatchRequest{
			Code: "Batch R3-04", SourceType: "own_rearing", FacilityId: other.FacilityID, Quantity: 5})); err != nil {
			t.Fatalf("same code in a different tenant must be allowed: %v", err)
		}
	})
}

func TestAuditTrail(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	mgr := e.Login(t, testapi.Manager)
	if _, err := e.Batches.CreateBatch(bg, testapi.Req(owner, &farmv1.CreateBatchRequest{
		Code: "A-1", SourceType: "own_rearing", FacilityId: testapi.Shed3ID, Quantity: 100})); err != nil {
		t.Fatal(err)
	}
	tid, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 10)
	if err != nil {
		t.Fatal(err)
	}
	if err := receive(e, mgr, tid); err != nil {
		t.Fatal(err)
	}
	// A failed operation must not leave an audit row behind.
	_ = receive(e, mgr, tid)

	for _, tc := range []struct{ event, user string }{
		{"batches.batch_created", "33333333-3333-3333-3333-000000000001"},
		{"batches.transfer_requested", "33333333-3333-3333-3333-000000000001"},
		{"batches.transfer_received", "33333333-3333-3333-3333-000000000002"},
	} {
		var n int
		if err := e.Pool.QueryRow(bg, `SELECT count(*) FROM audit_logs WHERE event = $1 AND tenant_id = $2 AND user_id = $3`,
			tc.event, testapi.DemoTenantID, tc.user).Scan(&n); err != nil || n != 1 {
			t.Errorf("%s audit rows = %d (err %v); want 1", tc.event, n, err)
		}
	}
	var meta string
	_ = e.Pool.QueryRow(bg, `SELECT metadata::text FROM audit_logs WHERE event = 'batches.transfer_received'`).Scan(&meta)
	if !strings.Contains(meta, tid) || !strings.Contains(meta, testapi.BatchR304ID) {
		t.Errorf("transfer_received metadata lacks ids: %s", meta)
	}
}

func listPending(t *testing.T, e *testapi.Env, c testapi.Creds) map[string]*farmv1.PendingTransfer {
	t.Helper()
	r, err := e.Batches.ListPendingTransfers(bg, testapi.Req(c, &farmv1.ListPendingTransfersRequest{}))
	if err != nil {
		t.Fatalf("list pending transfers: %v", err)
	}
	out := map[string]*farmv1.PendingTransfer{}
	for _, tr := range r.Msg.Transfers {
		out[tr.Id] = tr
	}
	return out
}

func TestListPendingTransfers(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)                                 // unrestricted
	sup := e.Login(t, testapi.Supervisor)                              // Shed 3 only
	mgr := e.Login(t, testapi.Manager)                                 // Shed 3 + Greenfield Shed 2
	shed9 := mustFacility(t, e, owner, testapi.RampurFarmID, "Shed 9") // assigned to nobody

	// Shed 3 -> Greenfield Shed 2, requested by the supervisor.
	toGreenfield, err := requestTransfer(e, sup, testapi.BatchR304ID, testapi.Shed3ID, testapi.GreenfieldShed2, 100)
	if err != nil {
		t.Fatal(err)
	}
	// Shed 3 -> Shed 9 (nobody but the owner can receive here).
	toShed9, err := requestTransfer(e, owner, testapi.BatchR304ID, testapi.Shed3ID, shed9, 50)
	if err != nil {
		t.Fatal(err)
	}

	t.Run("an unrestricted caller sees every pending transfer in the tenant", func(t *testing.T) {
		got := listPending(t, e, owner)
		if len(got) != 2 || got[toGreenfield] == nil || got[toShed9] == nil {
			t.Fatalf("owner sees %v; want both transfers", got)
		}
	})
	t.Run("fields are populated with names, not just ids", func(t *testing.T) {
		tr := listPending(t, e, owner)[toGreenfield]
		if tr.BatchId != testapi.BatchR304ID || tr.BatchCode != "Batch R3-04" ||
			tr.FromFacilityId != testapi.Shed3ID || tr.FromFacilityName != "Shed 3" ||
			tr.ToFacilityId != testapi.GreenfieldShed2 || tr.ToFacilityName == "" ||
			tr.Quantity != 100 || tr.RequestedByName != "Vikram Shah" {
			t.Fatalf("unexpected transfer: %v", tr)
		}
		if _, err := time.Parse(time.RFC3339, tr.RequestedAt); err != nil {
			t.Fatalf("requested_at %q is not RFC3339: %v", tr.RequestedAt, err)
		}
	})
	t.Run("a restricted caller sees only transfers into their own facilities", func(t *testing.T) {
		got := listPending(t, e, mgr)
		if len(got) != 1 || got[toGreenfield] == nil {
			t.Fatalf("manager sees %v; want only the Greenfield Shed 2 transfer", got)
		}
	})
	t.Run("a restricted caller with nothing inbound sees nothing", func(t *testing.T) {
		// The supervisor is assigned to the SOURCE of both transfers (and
		// requested one), but is the destination of neither.
		if got := listPending(t, e, sup); len(got) != 0 {
			t.Fatalf("supervisor sees %v; want none", got)
		}
	})
	t.Run("the requester does not need the transfer in their own list to be able to receive", func(t *testing.T) {
		// This is read-only: ReceiveBatchTransfer behaviour is unchanged.
		if err := receive(e, mgr, toGreenfield); err != nil {
			t.Fatalf("receive by assigned destination: %v", err)
		}
	})
	t.Run("received transfers drop off the list", func(t *testing.T) {
		got := listPending(t, e, owner)
		if len(got) != 1 || got[toShed9] == nil {
			t.Fatalf("owner sees %v after receipt; want only the Shed 9 transfer", got)
		}
		if got := listPending(t, e, mgr); len(got) != 0 {
			t.Fatalf("manager still sees %v", got)
		}
	})
	t.Run("listing does not change any transfer", func(t *testing.T) {
		var status string
		_ = e.Pool.QueryRow(bg, `SELECT status FROM batch_transfers WHERE id = $1`, toShed9).Scan(&status)
		if status != "requested" {
			t.Fatalf("status = %q", status)
		}
	})
}

func TestListPendingTransfersAuthAndTenancy(t *testing.T) {
	e := testapi.New(t)
	other := e.SeedOtherTenant(t)

	call := func(c testapi.Creds) error {
		_, err := e.Batches.ListPendingTransfers(bg, testapi.Req(c, &farmv1.ListPendingTransfersRequest{}))
		return err
	}
	testapi.WantCode(t, call(e.Login(t, testapi.Worker)), connect.CodePermissionDenied) // no batches.transfer
	testapi.WantCode(t, call(testapi.Creds{}), connect.CodeUnauthenticated)

	t.Run("tenants only see their own pending transfers", func(t *testing.T) {
		mine := listPending(t, e, e.Login(t, testapi.Owner))
		if len(mine) != 0 || mine[other.TransferID] != nil {
			t.Fatalf("Sundar owner sees %v", mine)
		}
		theirs := listPending(t, e, e.Login(t, other.OwnerEmail))
		if len(theirs) != 1 || theirs[other.TransferID] == nil {
			t.Fatalf("Other owner sees %v; want exactly its own transfer", theirs)
		}
	})
}
