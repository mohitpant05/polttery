// Egg stock reconciliation (AGENTS.md §5.4): egg stock is DERIVED from
// immutable stock_movements rows and is never a stored or editable value.
//
// Measures tracked separately per AGENTS.md §5.4:
//   collected, graded/accepted, rejected, transferred, received, sold, returned, adjusted
//
// The stock available for sale at a facility for a given grade is:
//   collected + received_transfers - outgoing_transfers - sold - rejected
// where "received_transfers" means the receiving side confirmed.
//
// All calculations are from stock_movements with signed quantities; this
// package only does the pure arithmetic.
package eggs

import "github.com/google/uuid"

// StockMovement represents one stock_movements row for egg reconciliation.
type StockMovement struct {
	ItemID     uuid.UUID // the inventory_item for the egg grade
	FacilityID uuid.UUID
	Quantity   int64 // signed: positive = in, negative = out
}

// StockByItemFacility returns the net stock quantity for each
// (item, facility) pair. Only non-zero entries are included.
func StockByItemFacility(movements []StockMovement) map[[2]uuid.UUID]int64 {
	result := make(map[[2]uuid.UUID]int64)
	for _, m := range movements {
		key := [2]uuid.UUID{m.ItemID, m.FacilityID}
		result[key] += m.Quantity
	}
	for k, v := range result {
		if v == 0 {
			delete(result, k)
		}
	}
	return result
}

// StockAtFacility returns the net stock quantity for each item at a specific
// facility. Only non-zero entries are included.
func StockAtFacility(movements []StockMovement, facilityID uuid.UUID) map[uuid.UUID]int64 {
	result := make(map[uuid.UUID]int64)
	for _, m := range movements {
		if m.FacilityID == facilityID {
			result[m.ItemID] += m.Quantity
		}
	}
	for k, v := range result {
		if v == 0 {
			delete(result, k)
		}
	}
	return result
}

// TotalStockForItem returns the total net quantity of a specific item across
// all facilities.
func TotalStockForItem(movements []StockMovement, itemID uuid.UUID) int64 {
	var total int64
	for _, m := range movements {
		if m.ItemID == itemID {
			total += m.Quantity
		}
	}
	return total
}

// EggReconciliation holds the separate egg measures per AGENTS.md §5.4.
type EggReconciliation struct {
	Collected    int64
	Rejected     int64
	Transferred  int64 // outgoing transfer requests
	Received     int64 // incoming transfer receipts
	Sold         int64
	Adjusted     int64
	NetAvailable int64 // derived: collected + received - transferred - sold - rejected + adjusted
}

// ReconcileEggs computes the separate egg measures from categorised movements.
// Each movement's reference_type determines which bucket it goes in. Positive
// quantities are "in", negative are "out".
func ReconcileEggs(movements []CategorisedMovement) EggReconciliation {
	var r EggReconciliation
	for _, m := range movements {
		switch m.Category {
		case CategoryCollection:
			r.Collected += m.Quantity
		case CategoryRejection:
			r.Rejected += abs(m.Quantity)
		case CategoryTransferOut:
			r.Transferred += abs(m.Quantity)
		case CategoryTransferIn:
			r.Received += m.Quantity
		case CategorySale:
			r.Sold += abs(m.Quantity)
		case CategoryAdjustment:
			r.Adjusted += m.Quantity
		}
	}
	r.NetAvailable = r.Collected + r.Received - r.Transferred - r.Sold - r.Rejected + r.Adjusted
	return r
}

// Movement categories for egg reconciliation.
const (
	CategoryCollection  = "collection"
	CategoryRejection   = "rejection"
	CategoryTransferOut = "transfer_out"
	CategoryTransferIn  = "transfer_in"
	CategorySale        = "sale"
	CategoryAdjustment  = "adjustment"
)

// CategorisedMovement is a stock movement with a reconciliation category.
type CategorisedMovement struct {
	Category string
	Quantity int64
}

func abs(x int64) int64 {
	if x < 0 {
		return -x
	}
	return x
}
