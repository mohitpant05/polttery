package session

import (
	"net/http"
	"time"
)

const (
	SessionCookieName = "session"
	CSRFCookieName    = "csrf_token"
	CSRFHeader        = "X-CSRF-Token"
)

// NewSessionCookie builds the HttpOnly session cookie.
//
// secure must be true in every deployed environment: Secure cookies are only
// sent over HTTPS. Local development over plain http://localhost needs an
// escape hatch, which is the COOKIE_SECURE env var (default true, set false
// only in a developer's .env).
func NewSessionCookie(rawToken string, secure bool) *http.Cookie {
	return &http.Cookie{
		Name:     SessionCookieName,
		Value:    rawToken,
		Path:     "/",
		MaxAge:   int(TTL / time.Second),
		HttpOnly: true,
		Secure:   secure,
		SameSite: http.SameSiteLaxMode,
	}
}

// NewCSRFCookie builds the CSRF cookie. It is deliberately NOT HttpOnly: the
// frontend must read it and echo it in the X-CSRF-Token header (double submit).
func NewCSRFCookie(csrfToken string, secure bool) *http.Cookie {
	return &http.Cookie{
		Name:     CSRFCookieName,
		Value:    csrfToken,
		Path:     "/",
		MaxAge:   int(TTL / time.Second),
		HttpOnly: false,
		Secure:   secure,
		SameSite: http.SameSiteLaxMode,
	}
}

// ClearCookies returns cookies that make the browser delete both cookies.
// (net/http serialises MaxAge<0 as "Max-Age=0"; Expires is also set to the epoch.)
func ClearCookies(secure bool) []*http.Cookie {
	expire := func(name string, httpOnly bool) *http.Cookie {
		return &http.Cookie{
			Name: name, Value: "", Path: "/", MaxAge: -1,
			Expires:  time.Unix(0, 0).UTC(),
			HttpOnly: httpOnly, Secure: secure, SameSite: http.SameSiteLaxMode,
		}
	}
	return []*http.Cookie{expire(SessionCookieName, true), expire(CSRFCookieName, false)}
}

// TokenFromHeader extracts the raw session token from request headers.
func TokenFromHeader(h http.Header) string {
	c, err := (&http.Request{Header: h}).Cookie(SessionCookieName)
	if err != nil {
		return ""
	}
	return c.Value
}
