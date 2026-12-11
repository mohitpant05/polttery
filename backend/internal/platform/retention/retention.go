package retention

import (
	"context"
	"errors"
	"fmt"
	"sort"
	"sync"
	"time"
)

type Summary struct {
	Records int64
	Bytes   int64
}

type Purger interface {
	Purge(ctx context.Context, tenantID string, from, to *time.Time) (Summary, error)
}

type Registry struct {
	mu      sync.RWMutex
	purgers map[string]Purger
}

func NewRegistry() *Registry {
	return &Registry{purgers: make(map[string]Purger)}
}

func (r *Registry) Register(moduleName string, p Purger) error {
	if moduleName == "" || p == nil {
		return errors.New("retention: module name and purger are required")
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	if _, exists := r.purgers[moduleName]; exists {
		return fmt.Errorf("retention: purger already registered for module %q", moduleName)
	}
	r.purgers[moduleName] = p
	return nil
}

// Stops at the first failing module and returns the summaries gathered so far.
func (r *Registry) PurgeAll(ctx context.Context, tenantID string, from, to *time.Time) (map[string]Summary, error) {
	if tenantID == "" {
		return nil, errors.New("retention: tenant id is required")
	}
	if from != nil && to != nil && !from.Before(*to) {
		return nil, errors.New("retention: from must be before to")
	}

	r.mu.RLock()
	names := make([]string, 0, len(r.purgers))
	for name := range r.purgers {
		names = append(names, name)
	}
	r.mu.RUnlock()
	sort.Strings(names)

	results := make(map[string]Summary, len(names))
	for _, name := range names {
		r.mu.RLock()
		p := r.purgers[name]
		r.mu.RUnlock()

		summary, err := p.Purge(ctx, tenantID, from, to)
		if err != nil {
			return results, fmt.Errorf("purge module %q: %w", name, err)
		}
		results[name] = summary
	}
	return results, nil
}
