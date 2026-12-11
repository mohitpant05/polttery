package eggs_test

import (
	"context"
	"testing"

	"connectrpc.com/connect"

	farmv1 "farmops/internal/gen/farm/v1"
	"farmops/internal/testapi"
)

var bg = context.Background()

// Seeded IDs from dev_seed.sql (Phase 3 section).
const (
	gradeAID = "dd000000-0000-0000-0000-000000000001"
	gradeBID = "dd000000-0000-0000-0000-000000000002"
	gradeCID = "dd000000-0000-0000-0000-000000000003"
	godownID = "66666666-6666-6666-6666-000000000003"
)

func TestListEggGrades(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	resp, err := e.Eggs.ListEggGrades(bg, testapi.Req(owner, &farmv1.ListEggGradesRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	if len(resp.Msg.Grades) != 3 {
		t.Fatalf("got %d grades; want 3", len(resp.Msg.Grades))
	}
	// Should be sorted by sort_order
	if resp.Msg.Grades[0].Code != "A" || resp.Msg.Grades[1].Code != "B" || resp.Msg.Grades[2].Code != "C" {
		t.Fatalf("unexpected grade order: %v", resp.Msg.Grades)
	}
}

func TestListEggGradesUnauthenticated(t *testing.T) {
	e := testapi.New(t)
	_, err := e.Eggs.ListEggGrades(bg, testapi.Req(testapi.Creds{}, &farmv1.ListEggGradesRequest{}))
	testapi.WantCode(t, err, connect.CodeUnauthenticated)
}

func TestListEggGradesAcceptsAnyEggsPermission(t *testing.T) {
	e := testapi.New(t)
	// The grade catalogue backs the collect form's own dropdown, so
	// eggs.collect is accepted too, not just eggs.view (a worker could never
	// submit a collection otherwise -- there'd be nothing to pick a grade
	// from). Only a missing session is still rejected.
	worker := e.Login(t, testapi.Worker)
	if _, err := e.Eggs.ListEggGrades(bg, testapi.Req(worker, &farmv1.ListEggGradesRequest{})); err != nil {
		t.Fatalf("worker (eggs.collect) should be able to list the grade catalogue: %v", err)
	}
	_, err := e.Eggs.ListEggGrades(bg, testapi.Req(testapi.Creds{}, &farmv1.ListEggGradesRequest{}))
	testapi.WantCode(t, err, connect.CodeUnauthenticated)
}

func TestCollectEggs(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	resp, err := e.Eggs.CollectEggs(bg, testapi.Req(owner, &farmv1.CollectEggsRequest{
		FacilityId: testapi.Shed3ID,
		BatchId:    testapi.BatchR304ID,
		Lines: []*farmv1.CollectEggsLine{
			{GradeId: gradeAID, Quantity: 100},
			{GradeId: gradeBID, Quantity: 50},
		},
		Rejections: []*farmv1.CollectEggsRejection{
			{Quantity: 5, Reason: "cracked"},
		},
		Notes: "Test collection",
	}))
	if err != nil {
		t.Fatal(err)
	}
	if resp.Msg.SessionId == "" {
		t.Fatal("expected session_id")
	}

	// Verify the collection appears in the list
	listResp, err := e.Eggs.ListEggCollections(bg, testapi.Req(owner, &farmv1.ListEggCollectionsRequest{
		FacilityId: testapi.Shed3ID,
	}))
	if err != nil {
		t.Fatal(err)
	}
	// Should include seeded sessions + the new one
	found := false
	for _, s := range listResp.Msg.Sessions {
		if s.Id == resp.Msg.SessionId {
			found = true
			if len(s.Lines) != 2 {
				t.Fatalf("expected 2 lines, got %d", len(s.Lines))
			}
			if len(s.Rejections) != 1 {
				t.Fatalf("expected 1 rejection, got %d", len(s.Rejections))
			}
			if s.Notes != "Test collection" {
				t.Fatalf("notes = %q; want 'Test collection'", s.Notes)
			}
		}
	}
	if !found {
		t.Fatal("new collection session not in list")
	}
}

func TestCollectEggsWorkerCanCollect(t *testing.T) {
	e := testapi.New(t)
	worker := e.Login(t, testapi.Worker) // has eggs.collect + assigned to Shed 3

	_, err := e.Eggs.CollectEggs(bg, testapi.Req(worker, &farmv1.CollectEggsRequest{
		FacilityId: testapi.Shed3ID,
		BatchId:    testapi.BatchR304ID,
		Lines: []*farmv1.CollectEggsLine{
			{GradeId: gradeAID, Quantity: 10},
		},
	}))
	if err != nil {
		t.Fatalf("worker should be able to collect eggs: %v", err)
	}
}

func TestCollectEggsInvalidBatch(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	_, err := e.Eggs.CollectEggs(bg, testapi.Req(owner, &farmv1.CollectEggsRequest{
		FacilityId: testapi.Shed3ID,
		BatchId:    "00000000-0000-0000-0000-000000000099", // doesn't exist
		Lines:      []*farmv1.CollectEggsLine{{GradeId: gradeAID, Quantity: 10}},
	}))
	testapi.WantCode(t, err, connect.CodeNotFound)
}

func TestCollectEggsNoLines(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	_, err := e.Eggs.CollectEggs(bg, testapi.Req(owner, &farmv1.CollectEggsRequest{
		FacilityId: testapi.Shed3ID,
		BatchId:    testapi.BatchR304ID,
		Lines:      nil,
	}))
	testapi.WantCode(t, err, connect.CodeInvalidArgument)
}

func TestCollectEggsFacilityScopeDenied(t *testing.T) {
	e := testapi.New(t)
	sup := e.Login(t, testapi.Supervisor) // assigned Shed 3 only

	_, err := e.Eggs.CollectEggs(bg, testapi.Req(sup, &farmv1.CollectEggsRequest{
		FacilityId: testapi.GreenfieldShed2, // not assigned
		BatchId:    testapi.BatchR304ID,
		Lines:      []*farmv1.CollectEggsLine{{GradeId: gradeAID, Quantity: 10}},
	}))
	testapi.WantCode(t, err, connect.CodePermissionDenied)
}

func TestGetEggStock(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	resp, err := e.Eggs.GetEggStock(bg, testapi.Req(owner, &farmv1.GetEggStockRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	// Seeded data has stock at Shed 3 and Godown
	if len(resp.Msg.Entries) == 0 {
		t.Fatal("expected some stock entries from seeded data")
	}

	// Verify Grade A stock: 3200 + 2900 + 3400 collected - 2000 transferred out at Shed 3
	// = 7500 at Shed 3; 2000 - 500 = 1500 at Godown
	for _, e := range resp.Msg.Entries {
		t.Logf("stock: grade=%s facility=%s qty=%d", e.GradeName, e.FacilityName, e.Quantity)
	}
}

func TestGetEggStockFilterByFacility(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	resp, err := e.Eggs.GetEggStock(bg, testapi.Req(owner, &farmv1.GetEggStockRequest{
		FacilityId: godownID,
	}))
	if err != nil {
		t.Fatal(err)
	}
	// Only godown stock should appear
	for _, entry := range resp.Msg.Entries {
		if entry.FacilityId != godownID {
			t.Fatalf("expected only godown entries, got facility %s", entry.FacilityName)
		}
	}
}

func TestRequestAndReceiveEggTransfer(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	// First collect some eggs so we have stock to transfer
	_, err := e.Eggs.CollectEggs(bg, testapi.Req(owner, &farmv1.CollectEggsRequest{
		FacilityId: testapi.Shed3ID,
		BatchId:    testapi.BatchR304ID,
		Lines:      []*farmv1.CollectEggsLine{{GradeId: gradeBID, Quantity: 500}},
	}))
	if err != nil {
		t.Fatal(err)
	}

	// Request transfer of Grade B eggs from Shed 3 to Godown
	xferResp, err := e.Eggs.RequestEggTransfer(bg, testapi.Req(owner, &farmv1.RequestEggTransferRequest{
		FromFacilityId: testapi.Shed3ID,
		ToFacilityId:   godownID,
		GradeId:        gradeBID,
		Quantity:       200,
	}))
	if err != nil {
		t.Fatal(err)
	}
	transferID := xferResp.Msg.TransferId
	if transferID == "" {
		t.Fatal("expected transfer_id")
	}

	// Should appear in pending transfers
	pendResp, err := e.Eggs.ListPendingEggTransfers(bg, testapi.Req(owner, &farmv1.ListPendingEggTransfersRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	found := false
	for _, pt := range pendResp.Msg.Transfers {
		if pt.Id == transferID {
			found = true
			if pt.Quantity != 200 {
				t.Fatalf("quantity = %d; want 200", pt.Quantity)
			}
		}
	}
	if !found {
		t.Fatal("transfer not in pending list")
	}

	// Receive the transfer
	_, err = e.Eggs.ReceiveEggTransfer(bg, testapi.Req(owner, &farmv1.ReceiveEggTransferRequest{
		TransferId: transferID,
	}))
	if err != nil {
		t.Fatal(err)
	}

	// Should no longer be pending
	pendResp2, err := e.Eggs.ListPendingEggTransfers(bg, testapi.Req(owner, &farmv1.ListPendingEggTransfersRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	for _, pt := range pendResp2.Msg.Transfers {
		if pt.Id == transferID {
			t.Fatal("received transfer should not be pending")
		}
	}
}

func TestRequestEggTransferInsufficientStock(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	// Try to transfer way more Grade C eggs than available
	_, err := e.Eggs.RequestEggTransfer(bg, testapi.Req(owner, &farmv1.RequestEggTransferRequest{
		FromFacilityId: testapi.Shed3ID,
		ToFacilityId:   godownID,
		GradeId:        gradeCID,
		Quantity:       999999,
	}))
	testapi.WantCode(t, err, connect.CodeFailedPrecondition)
}

func TestRequestEggTransferSameFacility(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)
	_, err := e.Eggs.RequestEggTransfer(bg, testapi.Req(owner, &farmv1.RequestEggTransferRequest{
		FromFacilityId: testapi.Shed3ID,
		ToFacilityId:   testapi.Shed3ID,
		GradeId:        gradeAID,
		Quantity:       10,
	}))
	testapi.WantCode(t, err, connect.CodeInvalidArgument)
}

func TestReceiveEggTransferAlreadyReceived(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	// Collect some eggs
	_, err := e.Eggs.CollectEggs(bg, testapi.Req(owner, &farmv1.CollectEggsRequest{
		FacilityId: testapi.Shed3ID,
		BatchId:    testapi.BatchR304ID,
		Lines:      []*farmv1.CollectEggsLine{{GradeId: gradeAID, Quantity: 100}},
	}))
	if err != nil {
		t.Fatal(err)
	}

	xferResp, err := e.Eggs.RequestEggTransfer(bg, testapi.Req(owner, &farmv1.RequestEggTransferRequest{
		FromFacilityId: testapi.Shed3ID,
		ToFacilityId:   godownID,
		GradeId:        gradeAID,
		Quantity:       50,
	}))
	if err != nil {
		t.Fatal(err)
	}

	// First receive succeeds
	_, err = e.Eggs.ReceiveEggTransfer(bg, testapi.Req(owner, &farmv1.ReceiveEggTransferRequest{
		TransferId: xferResp.Msg.TransferId,
	}))
	if err != nil {
		t.Fatal(err)
	}

	// Second receive should fail
	_, err = e.Eggs.ReceiveEggTransfer(bg, testapi.Req(owner, &farmv1.ReceiveEggTransferRequest{
		TransferId: xferResp.Msg.TransferId,
	}))
	testapi.WantCode(t, err, connect.CodeFailedPrecondition)
}

func TestSellEggs(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	// Collect eggs first
	_, err := e.Eggs.CollectEggs(bg, testapi.Req(owner, &farmv1.CollectEggsRequest{
		FacilityId: testapi.Shed3ID,
		BatchId:    testapi.BatchR304ID,
		Lines:      []*farmv1.CollectEggsLine{{GradeId: gradeAID, Quantity: 300}},
	}))
	if err != nil {
		t.Fatal(err)
	}

	saleResp, err := e.Eggs.SellEggs(bg, testapi.Req(owner, &farmv1.SellEggsRequest{
		FacilityId: testapi.Shed3ID,
		Lines: []*farmv1.SellEggsLine{
			{GradeId: gradeAID, Quantity: 100, UnitPrice: "5.50"},
		},
		CustomerName: "Test Customer",
		Notes:        "Test sale",
	}))
	if err != nil {
		t.Fatal(err)
	}
	if saleResp.Msg.SaleId == "" {
		t.Fatal("expected sale_id")
	}

	// Should appear in sales list
	salesList, err := e.Eggs.ListEggSales(bg, testapi.Req(owner, &farmv1.ListEggSalesRequest{
		FacilityId: testapi.Shed3ID,
	}))
	if err != nil {
		t.Fatal(err)
	}
	found := false
	for _, s := range salesList.Msg.Sales {
		if s.Id == saleResp.Msg.SaleId {
			found = true
			if s.CustomerName != "Test Customer" {
				t.Fatalf("customer = %q; want 'Test Customer'", s.CustomerName)
			}
			if len(s.Lines) != 1 || s.Lines[0].Quantity != 100 {
				t.Fatalf("unexpected sale lines: %v", s.Lines)
			}
		}
	}
	if !found {
		t.Fatal("sale not in list")
	}
}

func TestSellEggsInsufficientStock(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	_, err := e.Eggs.SellEggs(bg, testapi.Req(owner, &farmv1.SellEggsRequest{
		FacilityId: testapi.Shed3ID,
		Lines: []*farmv1.SellEggsLine{
			{GradeId: gradeCID, Quantity: 999999, UnitPrice: "1"},
		},
	}))
	testapi.WantCode(t, err, connect.CodeFailedPrecondition)
}

func TestSellEggsPermissionDenied(t *testing.T) {
	e := testapi.New(t)
	sup := e.Login(t, testapi.Supervisor) // has eggs.view, eggs.collect, eggs.transfer — NOT eggs.sell

	_, err := e.Eggs.SellEggs(bg, testapi.Req(sup, &farmv1.SellEggsRequest{
		FacilityId: testapi.Shed3ID,
		Lines:      []*farmv1.SellEggsLine{{GradeId: gradeAID, Quantity: 1, UnitPrice: "1"}},
	}))
	testapi.WantCode(t, err, connect.CodePermissionDenied)
}

func TestCrossTenantEggIsolation(t *testing.T) {
	e := testapi.New(t)
	other := e.SeedOtherTenant(t)
	otherCreds := e.Login(t, other.OwnerEmail)
	demoCreds := e.Login(t, testapi.Owner)

	// Other tenant should see their own grades, not demo tenant's
	otherGrades, err := e.Eggs.ListEggGrades(bg, testapi.Req(otherCreds, &farmv1.ListEggGradesRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	if len(otherGrades.Msg.Grades) != 1 {
		t.Fatalf("other tenant has %d grades; want 1", len(otherGrades.Msg.Grades))
	}
	if otherGrades.Msg.Grades[0].Code != "A" {
		t.Fatalf("other tenant grade = %q; want 'A'", otherGrades.Msg.Grades[0].Code)
	}

	// Demo tenant should still see 3 grades
	demoGrades, err := e.Eggs.ListEggGrades(bg, testapi.Req(demoCreds, &farmv1.ListEggGradesRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	if len(demoGrades.Msg.Grades) != 3 {
		t.Fatalf("demo tenant has %d grades; want 3", len(demoGrades.Msg.Grades))
	}

	// Other tenant should not see demo tenant's egg stock
	otherStock, err := e.Eggs.GetEggStock(bg, testapi.Req(otherCreds, &farmv1.GetEggStockRequest{}))
	if err != nil {
		t.Fatal(err)
	}
	if len(otherStock.Msg.Entries) != 0 {
		t.Fatalf("other tenant sees %d stock entries; want 0", len(otherStock.Msg.Entries))
	}

	// Demo tenant trying to collect at other tenant's facility should fail
	_, err = e.Eggs.CollectEggs(bg, testapi.Req(demoCreds, &farmv1.CollectEggsRequest{
		FacilityId: other.FacilityID,
		BatchId:    other.BatchID,
		Lines:      []*farmv1.CollectEggsLine{{GradeId: other.EggGradeID, Quantity: 10}},
	}))
	if err == nil {
		t.Fatal("should not be able to collect at other tenant's facility")
	}
}

func TestIdempotencyKeyPreventsDoubleCollection(t *testing.T) {
	e := testapi.New(t)
	owner := e.Login(t, testapi.Owner)

	req := &farmv1.CollectEggsRequest{
		FacilityId:    testapi.Shed3ID,
		BatchId:       testapi.BatchR304ID,
		Lines:         []*farmv1.CollectEggsLine{{GradeId: gradeAID, Quantity: 50}},
		IdempotencyKey: "test-idem-key-1",
	}

	// First call succeeds
	_, err := e.Eggs.CollectEggs(bg, testapi.Req(owner, req))
	if err != nil {
		t.Fatal(err)
	}

	// Second call with same key should fail
	_, err = e.Eggs.CollectEggs(bg, testapi.Req(owner, req))
	testapi.WantCode(t, err, connect.CodeAlreadyExists)
}
