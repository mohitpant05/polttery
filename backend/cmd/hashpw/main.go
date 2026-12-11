// Command hashpw prints the argon2id encoding of a password read from stdin.
// It exists to produce the demo password hash embedded in seeds/dev_seed.sql:
//
//	printf '%s' 'Demo12345!' | go run ./cmd/hashpw
package main

import (
	"fmt"
	"io"
	"os"
	"strings"

	"farmops/internal/platform/auth/password"
)

func main() {
	raw, err := io.ReadAll(os.Stdin)
	if err != nil {
		fmt.Fprintln(os.Stderr, "read stdin:", err)
		os.Exit(1)
	}
	pw := strings.TrimRight(string(raw), "\r\n")
	if pw == "" {
		fmt.Fprintln(os.Stderr, "empty password")
		os.Exit(1)
	}
	h, err := password.Hash(pw)
	if err != nil {
		fmt.Fprintln(os.Stderr, "hash:", err)
		os.Exit(1)
	}
	fmt.Println(h)
}
