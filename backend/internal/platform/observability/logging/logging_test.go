package logging

import (
	"bytes"
	"encoding/json"
	"strings"
	"testing"
)

func lines(t *testing.T, buf *bytes.Buffer) []map[string]any {
	t.Helper()
	var out []map[string]any
	for _, line := range strings.Split(strings.TrimSpace(buf.String()), "\n") {
		if line == "" {
			continue
		}
		var m map[string]any
		if err := json.Unmarshal([]byte(line), &m); err != nil {
			t.Fatalf("invalid log line %q: %v", line, err)
		}
		out = append(out, m)
	}
	return out
}

func TestLevelFloorSuppressesBelowFloor(t *testing.T) {
	var buf bytes.Buffer
	log, err := NewWithWriter("warn", "", &buf)
	if err != nil {
		t.Fatalf("NewWithWriter: %v", err)
	}
	log.Info("should be suppressed")
	log.Warn("should appear")
	got := lines(t, &buf)
	if len(got) != 1 {
		t.Fatalf("expected 1 log line, got %d: %+v", len(got), got)
	}
	if got[0]["message"] != "should appear" {
		t.Fatalf("expected warn message to survive, got %+v", got[0])
	}
}

func TestScopeOverrideRaisesVerbosityForNamedScopeOnly(t *testing.T) {
	var buf bytes.Buffer
	log, err := NewWithWriter("warn", "egg_production", &buf)
	if err != nil {
		t.Fatalf("NewWithWriter: %v", err)
	}
	scoped := log.WithScope("egg_production")
	other := log.WithScope("accounting")

	scoped.Debug("scoped debug should appear")
	other.Debug("unscoped debug should be suppressed")

	got := lines(t, &buf)
	if len(got) != 1 {
		t.Fatalf("expected exactly 1 line (only the allow-listed scope), got %d: %+v", len(got), got)
	}
	if got[0]["scope"] != "egg_production" {
		t.Fatalf("expected the egg_production scope to be the one that logged, got %+v", got[0])
	}
}

func TestScopeOverrideCannotSilenceWarnOrError(t *testing.T) {
	var buf bytes.Buffer
	log, err := NewWithWriter("error", "", &buf)
	if err != nil {
		t.Fatalf("NewWithWriter: %v", err)
	}
	notAllowListed := log.WithScope("some_other_module")
	notAllowListed.Warn("warn must still emit")

	got := lines(t, &buf)
	if len(got) != 1 {
		t.Fatalf("warn must emit regardless of scope/floor, got %d lines", len(got))
	}
}

func TestInvalidLevelIsRejected(t *testing.T) {
	if _, err := New("not-a-level", ""); err == nil {
		t.Fatal("expected an error for an invalid LOG_LEVEL value")
	}
}
