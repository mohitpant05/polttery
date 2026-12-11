package batches

import (
	"testing"

	"github.com/google/uuid"
)

var (
	shedA = uuid.MustParse("00000000-0000-0000-0000-00000000000a")
	shedB = uuid.MustParse("00000000-0000-0000-0000-00000000000b")
	shedC = uuid.MustParse("00000000-0000-0000-0000-00000000000c")
)

func TestLiveCount(t *testing.T) {
	tests := []struct {
		name       string
		placements []Placement
		transfers  []Transfer
		want       map[uuid.UUID]int64
		wantTotal  int64
	}{
		{
			name:       "no placements: empty map and zero total",
			placements: nil,
			transfers:  nil,
			want:       map[uuid.UUID]int64{},
			wantTotal:  0,
		},
		{
			name:       "single placement only",
			placements: []Placement{{shedA, 12000}},
			want:       map[uuid.UUID]int64{shedA: 12000},
			wantTotal:  12000,
		},
		{
			name:       "received transfer moves birds from source to destination",
			placements: []Placement{{shedA, 12000}},
			transfers:  []Transfer{{shedA, shedB, 5000, StatusReceived}},
			want:       map[uuid.UUID]int64{shedA: 7000, shedB: 5000},
			wantTotal:  12000,
		},
		{
			name:       "source drained to exactly zero is omitted from the map",
			placements: []Placement{{shedA, 3000}},
			transfers:  []Transfer{{shedA, shedB, 3000, StatusReceived}},
			want:       map[uuid.UUID]int64{shedB: 3000},
			wantTotal:  3000,
		},
		{
			name:       "requested transfer changes nothing on either side",
			placements: []Placement{{shedA, 12000}},
			transfers:  []Transfer{{shedA, shedB, 5000, StatusRequested}},
			want:       map[uuid.UUID]int64{shedA: 12000},
			wantTotal:  12000,
		},
		{
			name:       "cancelled transfer changes nothing on either side",
			placements: []Placement{{shedA, 12000}},
			transfers:  []Transfer{{shedA, shedB, 5000, StatusCancelled}},
			want:       map[uuid.UUID]int64{shedA: 12000},
			wantTotal:  12000,
		},
		{
			name:       "unknown status never moves birds",
			placements: []Placement{{shedA, 100}},
			transfers:  []Transfer{{shedA, shedB, 50, "bogus"}},
			want:       map[uuid.UUID]int64{shedA: 100},
			wantTotal:  100,
		},
		{
			name:       "multiple partial transfers out of the same facility",
			placements: []Placement{{shedA, 10000}},
			transfers: []Transfer{
				{shedA, shedB, 2500, StatusReceived},
				{shedA, shedC, 1500, StatusReceived},
				{shedA, shedB, 1000, StatusReceived},
				{shedA, shedC, 9999, StatusRequested}, // ignored
			},
			want:      map[uuid.UUID]int64{shedA: 5000, shedB: 3500, shedC: 1500},
			wantTotal: 10000,
		},
		{
			name:       "transfer into a facility that also has its own placement sums",
			placements: []Placement{{shedA, 8000}, {shedB, 2000}},
			transfers:  []Transfer{{shedA, shedB, 3000, StatusReceived}},
			want:       map[uuid.UUID]int64{shedA: 5000, shedB: 5000},
			wantTotal:  10000,
		},
		{
			name:       "multiple placements at one facility sum",
			placements: []Placement{{shedA, 4000}, {shedA, 6000}},
			want:       map[uuid.UUID]int64{shedA: 10000},
			wantTotal:  10000,
		},
		{
			name:       "birds can be moved onward after being received",
			placements: []Placement{{shedA, 1000}},
			transfers: []Transfer{
				{shedA, shedB, 1000, StatusReceived},
				{shedB, shedC, 400, StatusReceived},
			},
			want:      map[uuid.UUID]int64{shedB: 600, shedC: 400},
			wantTotal: 1000,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := LiveCountByFacility(tt.placements, tt.transfers)
			if got == nil {
				t.Fatal("LiveCountByFacility returned a nil map; want a non-nil (possibly empty) map")
			}
			if len(got) != len(tt.want) {
				t.Fatalf("got %v; want %v", got, tt.want)
			}
			for id, n := range tt.want {
				if got[id] != n {
					t.Errorf("facility %s = %d; want %d (full result %v)", id, got[id], n, got)
				}
			}
			if total := TotalLiveCount(tt.placements, tt.transfers); total != tt.wantTotal {
				t.Errorf("TotalLiveCount = %d; want %d", total, tt.wantTotal)
			}
		})
	}
}

func TestLiveCountDoesNotMutateInputs(t *testing.T) {
	p := []Placement{{shedA, 10}}
	tr := []Transfer{{shedA, shedB, 4, StatusReceived}}
	_ = LiveCountByFacility(p, tr)
	if p[0].Quantity != 10 || tr[0].Quantity != 4 {
		t.Fatal("inputs were mutated")
	}
}
