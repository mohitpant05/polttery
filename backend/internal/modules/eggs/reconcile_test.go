package eggs

import (
	"testing"

	"github.com/google/uuid"
)

func TestStockByItemFacility(t *testing.T) {
	itemA := uuid.MustParse("aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")
	itemB := uuid.MustParse("bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb")
	fac1 := uuid.MustParse("11111111-1111-1111-1111-111111111111")
	fac2 := uuid.MustParse("22222222-2222-2222-2222-222222222222")

	tests := []struct {
		name       string
		movements  []StockMovement
		wantCounts map[[2]uuid.UUID]int64
	}{
		{
			name:       "empty movements",
			movements:  nil,
			wantCounts: map[[2]uuid.UUID]int64{},
		},
		{
			name: "single collection",
			movements: []StockMovement{
				{ItemID: itemA, FacilityID: fac1, Quantity: 100},
			},
			wantCounts: map[[2]uuid.UUID]int64{
				{itemA, fac1}: 100,
			},
		},
		{
			name: "collection then sale at same location",
			movements: []StockMovement{
				{ItemID: itemA, FacilityID: fac1, Quantity: 100},
				{ItemID: itemA, FacilityID: fac1, Quantity: -30}, // sale
			},
			wantCounts: map[[2]uuid.UUID]int64{
				{itemA, fac1}: 70,
			},
		},
		{
			name: "transfer moves stock between facilities",
			movements: []StockMovement{
				{ItemID: itemA, FacilityID: fac1, Quantity: 100},  // collected at shed
				{ItemID: itemA, FacilityID: fac1, Quantity: -50},  // transferred out
				{ItemID: itemA, FacilityID: fac2, Quantity: 50},   // received at godown
			},
			wantCounts: map[[2]uuid.UUID]int64{
				{itemA, fac1}: 50,
				{itemA, fac2}: 50,
			},
		},
		{
			name: "multiple items at same facility",
			movements: []StockMovement{
				{ItemID: itemA, FacilityID: fac1, Quantity: 100},
				{ItemID: itemB, FacilityID: fac1, Quantity: 200},
			},
			wantCounts: map[[2]uuid.UUID]int64{
				{itemA, fac1}: 100,
				{itemB, fac1}: 200,
			},
		},
		{
			name: "zero balance omitted",
			movements: []StockMovement{
				{ItemID: itemA, FacilityID: fac1, Quantity: 50},
				{ItemID: itemA, FacilityID: fac1, Quantity: -50},
			},
			wantCounts: map[[2]uuid.UUID]int64{},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := StockByItemFacility(tt.movements)
			if len(got) != len(tt.wantCounts) {
				t.Fatalf("length = %d; want %d\ngot: %v", len(got), len(tt.wantCounts), got)
			}
			for k, want := range tt.wantCounts {
				if g := got[k]; g != want {
					t.Errorf("key %v = %d; want %d", k, g, want)
				}
			}
		})
	}
}

func TestStockAtFacility(t *testing.T) {
	itemA := uuid.MustParse("aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")
	itemB := uuid.MustParse("bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb")
	fac1 := uuid.MustParse("11111111-1111-1111-1111-111111111111")
	fac2 := uuid.MustParse("22222222-2222-2222-2222-222222222222")

	movements := []StockMovement{
		{ItemID: itemA, FacilityID: fac1, Quantity: 100},
		{ItemID: itemA, FacilityID: fac2, Quantity: 50},
		{ItemID: itemB, FacilityID: fac1, Quantity: 200},
	}

	got := StockAtFacility(movements, fac1)
	if got[itemA] != 100 {
		t.Errorf("itemA at fac1 = %d; want 100", got[itemA])
	}
	if got[itemB] != 200 {
		t.Errorf("itemB at fac1 = %d; want 200", got[itemB])
	}
	if _, ok := got[uuid.MustParse("cccccccc-cccc-cccc-cccc-cccccccccccc")]; ok {
		t.Error("unexpected item in result")
	}
}

func TestTotalStockForItem(t *testing.T) {
	itemA := uuid.MustParse("aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")
	fac1 := uuid.MustParse("11111111-1111-1111-1111-111111111111")
	fac2 := uuid.MustParse("22222222-2222-2222-2222-222222222222")

	movements := []StockMovement{
		{ItemID: itemA, FacilityID: fac1, Quantity: 100},
		{ItemID: itemA, FacilityID: fac2, Quantity: 50},
		{ItemID: itemA, FacilityID: fac1, Quantity: -20},
	}

	got := TotalStockForItem(movements, itemA)
	if got != 130 {
		t.Errorf("total = %d; want 130", got)
	}
}

func TestReconcileEggs(t *testing.T) {
	tests := []struct {
		name string
		movements []CategorisedMovement
		want EggReconciliation
	}{
		{
			name:      "empty",
			movements: nil,
			want:      EggReconciliation{},
		},
		{
			name: "collection only",
			movements: []CategorisedMovement{
				{Category: CategoryCollection, Quantity: 500},
			},
			want: EggReconciliation{Collected: 500, NetAvailable: 500},
		},
		{
			name: "collection and rejection",
			movements: []CategorisedMovement{
				{Category: CategoryCollection, Quantity: 500},
				{Category: CategoryRejection, Quantity: -20}, // stored as negative
			},
			want: EggReconciliation{Collected: 500, Rejected: 20, NetAvailable: 480},
		},
		{
			name: "full lifecycle",
			movements: []CategorisedMovement{
				{Category: CategoryCollection, Quantity: 1000},
				{Category: CategoryRejection, Quantity: -50},
				{Category: CategoryTransferOut, Quantity: -400},
				{Category: CategoryTransferIn, Quantity: 400},
				{Category: CategorySale, Quantity: -300},
				{Category: CategoryAdjustment, Quantity: -10},
			},
			want: EggReconciliation{
				Collected:    1000,
				Rejected:     50,
				Transferred:  400,
				Received:     400,
				Sold:         300,
				Adjusted:     -10,
				NetAvailable: 1000 + 400 - 400 - 300 - 50 - 10, // 640
			},
		},
		{
			name: "positive adjustment adds stock",
			movements: []CategorisedMovement{
				{Category: CategoryCollection, Quantity: 100},
				{Category: CategoryAdjustment, Quantity: 20},
			},
			want: EggReconciliation{Collected: 100, Adjusted: 20, NetAvailable: 120},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := ReconcileEggs(tt.movements)
			if got != tt.want {
				t.Errorf("got %+v; want %+v", got, tt.want)
			}
		})
	}
}
