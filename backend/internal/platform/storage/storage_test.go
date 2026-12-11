package storage

import (
	"context"
	"testing"
	"time"
)

func TestBuildKeyLayoutEnablesPrefixScopedDeletion(t *testing.T) {
	ts := time.Date(2026, time.March, 5, 10, 30, 0, 0, time.UTC)
	got := BuildKey("tenant-123", ts, "uploads", "obj-1")
	want := "tenants/tenant-123/2026/03/05/uploads/obj-1"
	if got != want {
		t.Fatalf("BuildKey() = %q, want %q", got, want)
	}

	// A day-level purge must be a clean prefix of the month, which must be a clean
	// prefix of the tenant root — this is what AGENTS.md §3.4 purge relies on.
	tenantPrefix := "tenants/tenant-123/"
	monthPrefix := "tenants/tenant-123/2026/03/"
	dayPrefix := "tenants/tenant-123/2026/03/05/"
	for _, prefix := range []string{tenantPrefix, monthPrefix, dayPrefix} {
		if len(got) < len(prefix) || got[:len(prefix)] != prefix {
			t.Fatalf("BuildKey() = %q does not start with expected prefix %q", got, prefix)
		}
	}
}

func TestBuildKeyNormalizesToUTCRegardlessOfInputZone(t *testing.T) {
	loc := time.FixedZone("UTC-5", -5*60*60)
	// 2026-03-05 23:30 in UTC-5 is 2026-03-06 04:30 UTC — the day boundary must follow UTC.
	ts := time.Date(2026, time.March, 5, 23, 30, 0, 0, loc)
	got := BuildKey("tenant-123", ts, "uploads", "obj-1")
	want := "tenants/tenant-123/2026/03/06/uploads/obj-1"
	if got != want {
		t.Fatalf("BuildKey() = %q, want %q (must normalize to UTC day)", got, want)
	}
}

func TestNewRejectsMissingEndpointOrBucket(t *testing.T) {
	if _, err := New(context.Background(), Config{}); err == nil {
		t.Fatal("expected an error when endpoint and bucket are empty")
	}
}
