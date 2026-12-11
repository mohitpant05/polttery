package password

import (
	"errors"
	"fmt"
	"strings"
	"testing"

	"golang.org/x/crypto/argon2"
)

func TestHashFormatAndRoundTrip(t *testing.T) {
	h, err := Hash("Demo12345!")
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(h, "$argon2id$v=19$m=19456,t=2,p=1$") {
		t.Fatalf("unexpected encoding prefix: %q", h)
	}
	ok, err := Verify(h, "Demo12345!")
	if err != nil || !ok {
		t.Fatalf("Verify(correct) = %v, %v; want true, nil", ok, err)
	}
}

func TestVerifyWrongPassword(t *testing.T) {
	h, _ := Hash("right")
	ok, err := Verify(h, "wrong")
	if err != nil || ok {
		t.Fatalf("Verify(wrong) = %v, %v; want false, nil", ok, err)
	}
}

func TestHashUsesFreshSalt(t *testing.T) {
	a, _ := Hash("same")
	b, _ := Hash("same")
	if a == b {
		t.Fatal("two hashes of the same password are identical; salt is not random")
	}
}

// Verify must honour the parameters in the stored string, not the package
// constants: this hash uses m=8,t=1,p=1, which differ from the current ones.
func TestVerifyReadsParametersFromEncoding(t *testing.T) {
	salt := []byte("0123456789abcdef")
	key := argon2.IDKey([]byte("legacy-pw"), salt, 1, 8, 1, 16)
	enc := fmt.Sprintf("$argon2id$v=19$m=8,t=1,p=1$%s$%s", b64.EncodeToString(salt), b64.EncodeToString(key))

	ok, err := Verify(enc, "legacy-pw")
	if err != nil || !ok {
		t.Fatalf("Verify(non-default params) = %v, %v; want true, nil", ok, err)
	}
	if ok, _ := Verify(enc, "nope"); ok {
		t.Fatal("wrong password accepted for non-default-params hash")
	}
}

func TestVerifyMalformed(t *testing.T) {
	good, _ := Hash("x")
	parts := strings.Split(good, "$")
	cases := map[string]string{
		"empty":            "",
		"garbage":          "not-a-hash",
		"wrong algorithm":  strings.Replace(good, "argon2id", "argon2i", 1),
		"bad version":      strings.Replace(good, "v=19", "v=16", 1),
		"too few parts":    strings.Join(parts[:5], "$"),
		"bad params":       strings.Replace(good, "m=19456,t=2,p=1", "m=abc,t=2,p=1", 1),
		"zero memory":      strings.Replace(good, "m=19456", "m=0", 1),
		"huge memory":      strings.Replace(good, "m=19456", "m=4000000000", 1),
		"huge iterations":  strings.Replace(good, "t=2", "t=4000000", 1),
		"bad salt base64":  strings.Join([]string{"", parts[1], parts[2], parts[3], "!!!", parts[5]}, "$"),
		"bad hash base64":  strings.Join([]string{"", parts[1], parts[2], parts[3], parts[4], "!!!"}, "$"),
		"empty hash":       strings.Join([]string{"", parts[1], parts[2], parts[3], parts[4], ""}, "$"),
		"trailing section": good + "$extra",
	}
	for name, enc := range cases {
		t.Run(name, func(t *testing.T) {
			ok, err := Verify(enc, "x")
			if ok {
				t.Fatal("malformed hash verified as true")
			}
			if !errors.Is(err, ErrMalformedHash) {
				t.Fatalf("err = %v; want ErrMalformedHash", err)
			}
		})
	}
}
