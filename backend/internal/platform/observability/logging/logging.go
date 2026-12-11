package logging

import (
	"fmt"
	"io"
	"os"
	"strings"
	"time"

	"github.com/rs/zerolog"
)

type Logger interface {
	Debug(msg string, kv ...any)
	Info(msg string, kv ...any)
	Warn(msg string, kv ...any)
	Error(msg string, kv ...any)
	WithScope(name string) Logger
}

type logger struct {
	zl     zerolog.Logger
	floor  zerolog.Level
	scopes map[string]struct{}
	scope  string
}

func New(level, debugScopes string) (Logger, error) {
	return NewWithWriter(level, debugScopes, os.Stdout)
}

func NewWithWriter(level, debugScopes string, w io.Writer) (Logger, error) {
	floor, err := parseLevel(level)
	if err != nil {
		return nil, err
	}

	scopes := make(map[string]struct{})
	for _, s := range strings.Split(debugScopes, ",") {
		if s = strings.TrimSpace(s); s != "" {
			scopes[s] = struct{}{}
		}
	}

	zerolog.TimeFieldFormat = time.RFC3339Nano
	return &logger{
		zl:     zerolog.New(w).Level(zerolog.DebugLevel).With().Timestamp().Logger(),
		floor:  floor,
		scopes: scopes,
	}, nil
}

func parseLevel(level string) (zerolog.Level, error) {
	switch strings.ToLower(strings.TrimSpace(level)) {
	case "debug":
		return zerolog.DebugLevel, nil
	case "info", "":
		return zerolog.InfoLevel, nil
	case "warn":
		return zerolog.WarnLevel, nil
	case "error":
		return zerolog.ErrorLevel, nil
	default:
		return zerolog.NoLevel, fmt.Errorf("invalid LOG_LEVEL %q: must be debug, info, warn or error", level)
	}
}

func (l *logger) WithScope(name string) Logger {
	child := *l
	child.scope = name
	child.zl = l.zl.With().Str("scope", name).Logger()
	return &child
}

// warn and error bypass scope filtering so a scope override can never silence them.
func (l *logger) enabled(level zerolog.Level) bool {
	if level >= zerolog.WarnLevel || level >= l.floor {
		return true
	}
	_, ok := l.scopes[l.scope]
	return ok
}

func (l *logger) emit(level zerolog.Level, msg string, kv []any) {
	if !l.enabled(level) {
		return
	}
	if len(kv)%2 != 0 {
		kv = append(kv, "<missing>")
	}
	l.zl.WithLevel(level).Fields(kv).Msg(msg)
}

func (l *logger) Debug(msg string, kv ...any) { l.emit(zerolog.DebugLevel, msg, kv) }
func (l *logger) Info(msg string, kv ...any)  { l.emit(zerolog.InfoLevel, msg, kv) }
func (l *logger) Warn(msg string, kv ...any)  { l.emit(zerolog.WarnLevel, msg, kv) }
func (l *logger) Error(msg string, kv ...any) { l.emit(zerolog.ErrorLevel, msg, kv) }
