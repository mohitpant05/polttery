package ratelimit

import (
	"testing"
	"time"
)

type fakeClock struct{ t time.Time }

func (c *fakeClock) now() time.Time          { return c.t }
func (c *fakeClock) advance(d time.Duration) { c.t = c.t.Add(d) }

func newTest() (*Limiter, *fakeClock) {
	c := &fakeClock{t: time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)}
	return NewWithClock(c.now), c
}

func TestAllowsUpToLimitThenBlocksThenRecovers(t *testing.T) {
	l, clk := newTest()
	k := Key("A@Example.com", "1.2.3.4")

	for i := 1; i <= MaxFailures; i++ {
		if !l.Allow(k) {
			t.Fatalf("attempt %d blocked; want allowed", i)
		}
		l.RecordFailure(k)
	}
	if l.Allow(k) {
		t.Fatalf("attempt %d allowed; want blocked", MaxFailures+1)
	}

	clk.advance(Window - time.Second)
	if l.Allow(k) {
		t.Fatal("allowed just before the window elapsed")
	}
	clk.advance(2 * time.Second)
	if !l.Allow(k) {
		t.Fatal("still blocked after the window elapsed")
	}
}

func TestSlidingWindowExpiresOldestFirst(t *testing.T) {
	l, clk := newTest()
	k := Key("a@x.test", "ip")
	l.RecordFailure(k) // t=0
	clk.advance(10 * time.Minute)
	for i := 0; i < MaxFailures-1; i++ {
		l.RecordFailure(k) // t=10m
	}
	if l.Allow(k) {
		t.Fatal("expected block with 5 failures in window")
	}
	clk.advance(5*time.Minute + time.Second) // first failure now outside window
	if !l.Allow(k) {
		t.Fatal("expected allow once the oldest failure slid out")
	}
}

func TestKeyIsCaseInsensitiveOnEmailAndSeparatesIPs(t *testing.T) {
	if Key("Foo@Bar.com", "1") != Key("foo@bar.COM", "1") {
		t.Fatal("email case changed the key")
	}
	if Key("a@b.c", "1") == Key("a@b.c", "2") {
		t.Fatal("different IPs share a key")
	}
}

func TestResetClearsCounter(t *testing.T) {
	l, _ := newTest()
	k := Key("a@x.test", "ip")
	for i := 0; i < MaxFailures; i++ {
		l.RecordFailure(k)
	}
	l.Reset(k)
	if !l.Allow(k) {
		t.Fatal("blocked after Reset")
	}
}

func TestOtherKeysUnaffected(t *testing.T) {
	l, _ := newTest()
	for i := 0; i < MaxFailures; i++ {
		l.RecordFailure(Key("a@x.test", "ip"))
	}
	if !l.Allow(Key("b@x.test", "ip")) {
		t.Fatal("unrelated key was blocked")
	}
}

func TestStaleKeysAreEvicted(t *testing.T) {
	l, clk := newTest()
	for i := 0; i < 100; i++ {
		l.RecordFailure(Key("user"+string(rune('a'+i%26))+string(rune('a'+i/26))+"@x.test", "ip"))
	}
	if l.Len() != 100 {
		t.Fatalf("Len = %d; want 100", l.Len())
	}
	clk.advance(Window + sweepInterval)
	l.Allow(Key("trigger@x.test", "ip"))
	if l.Len() != 0 {
		t.Fatalf("Len = %d after window; want 0 (stale entries not evicted)", l.Len())
	}
}
