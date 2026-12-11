// Package ratelimit is an in-memory sliding-window limiter for failed logins.
//
// LIMITATION: state lives in process memory. It is correct for a single API
// instance only; with N replicas an attacker gets N times the budget, and a
// restart clears all counters. A shared store (e.g. Redis) is needed before
// running more than one replica.
package ratelimit

import (
	"strings"
	"sync"
	"time"
)

const (
	// MaxFailures is the number of failed attempts allowed inside Window; the
	// attempt after that is refused without checking the password.
	MaxFailures = 5
	Window      = 15 * time.Minute

	// sweepInterval bounds how often the whole map is scanned for stale keys.
	// The checked key is always pruned; the full sweep is throttled so a flood
	// of distinct keys cannot turn every check into an O(n) scan.
	sweepInterval = 30 * time.Second
)

type Limiter struct {
	mu        sync.Mutex
	now       func() time.Time
	failures  map[string][]time.Time
	lastSweep time.Time
}

func New() *Limiter {
	return NewWithClock(time.Now)
}

func NewWithClock(now func() time.Time) *Limiter {
	return &Limiter{now: now, failures: make(map[string][]time.Time), lastSweep: now()}
}

// Key builds the limiter key from the login email (case-insensitive) and the
// caller's remote IP.
func Key(email, ip string) string {
	return strings.ToLower(strings.TrimSpace(email)) + "|" + ip
}

// Allow reports whether another attempt may be evaluated for key. It does not
// record anything; call RecordFailure after a failed attempt.
func (l *Limiter) Allow(key string) bool {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := l.now()
	l.sweepLocked(now)
	return len(l.pruneLocked(key, now)) < MaxFailures
}

// RecordFailure registers a failed attempt for key.
func (l *Limiter) RecordFailure(key string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := l.now()
	l.failures[key] = append(l.pruneLocked(key, now), now)
}

// Reset clears the counter for key (called after a successful login).
func (l *Limiter) Reset(key string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	delete(l.failures, key)
}

// Len returns the number of tracked keys (for tests/metrics).
func (l *Limiter) Len() int {
	l.mu.Lock()
	defer l.mu.Unlock()
	return len(l.failures)
}

// pruneLocked drops entries for key older than Window and returns what remains.
func (l *Limiter) pruneLocked(key string, now time.Time) []time.Time {
	times, ok := l.failures[key]
	if !ok {
		return nil
	}
	cutoff := now.Add(-Window)
	i := 0
	for i < len(times) && !times[i].After(cutoff) {
		i++
	}
	times = times[i:]
	if len(times) == 0 {
		delete(l.failures, key)
		return nil
	}
	l.failures[key] = times
	return times
}

func (l *Limiter) sweepLocked(now time.Time) {
	if now.Sub(l.lastSweep) < sweepInterval {
		return
	}
	l.lastSweep = now
	for key := range l.failures {
		l.pruneLocked(key, now)
	}
}
