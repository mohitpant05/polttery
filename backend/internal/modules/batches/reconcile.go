// Bird reconciliation (AGENTS.md §5.3): a batch's live bird count is DERIVED
// from immutable records and is never a stored or editable value.
//
// The canonical §5.3 formula:
//
//	live(facility) = placements at facility
//	               + received transfers INTO facility
//	               - received transfers OUT OF facility
//	               - approved mortality at facility
//
// Mortality records must be APPROVED before they affect live counts.
// Unapproved/rejected mortality has no effect on reconciliation.
package batches

import "github.com/google/uuid"

// Transfer statuses as stored in batch_transfers.status.
const (
	StatusRequested = "requested"
	StatusReceived  = "received"
	StatusCancelled = "cancelled"
)

// Placement is an initial bird placement into a facility.
type Placement struct {
	FacilityID uuid.UUID
	Quantity   int64
}

// Transfer is a facility-to-facility movement of birds within one batch.
type Transfer struct {
	FromFacilityID uuid.UUID
	ToFacilityID   uuid.UUID
	Quantity       int64
	Status         string
}

// Mortality is an approved mortality record at a facility.
type Mortality struct {
	FacilityID uuid.UUID
	Quantity   int64
}

// LiveCountByFacility returns, for a batch, the current live bird count at
// each facility it has any birds in (only facilities with a nonzero count are
// included). Only `received` transfers move birds between facilities;
// `requested` transfers have not happened yet and must not affect either
// side's count; `cancelled` transfers never happened. Any other status is
// treated as not having happened (fail closed). Only APPROVED mortality
// subtracts from the count. The result is never nil.
func LiveCountByFacility(placements []Placement, transfers []Transfer, mortalities []Mortality) map[uuid.UUID]int64 {
	counts := make(map[uuid.UUID]int64)
	for _, p := range placements {
		counts[p.FacilityID] += p.Quantity
	}
	for _, t := range transfers {
		if t.Status != StatusReceived {
			continue
		}
		counts[t.FromFacilityID] -= t.Quantity
		counts[t.ToFacilityID] += t.Quantity
	}
	for _, m := range mortalities {
		counts[m.FacilityID] -= m.Quantity
	}
	for id, n := range counts {
		if n == 0 {
			delete(counts, id)
		}
	}
	return counts
}

// TotalLiveCount sums LiveCountByFacility.
func TotalLiveCount(placements []Placement, transfers []Transfer, mortalities []Mortality) int64 {
	var total int64
	for _, n := range LiveCountByFacility(placements, transfers, mortalities) {
		total += n
	}
	return total
}
