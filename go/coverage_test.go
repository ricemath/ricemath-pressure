package pressure_test

import (
	"os"
	"regexp"
	"sort"
	"strings"
	"testing"

	pressure "github.com/ricemath/ricemath-pressure/go"
)

// baseNames reads the function names from the C header and drops the _u, _propagate and _batch forms.
func baseNames(t *testing.T) []string {
	t.Helper()
	b, err := os.ReadFile("../capi/include/ricemath_pressure.h")
	if err != nil {
		t.Fatal(err)
	}
	re := regexp.MustCompile(`rm_pressure_([a-z_0-9]+)\(`)
	seen := map[string]bool{}
	for _, m := range re.FindAllStringSubmatch(string(b), -1) {
		n := m[1]
		if strings.HasPrefix(n, "settings_") {
			continue
		}
		for _, suf := range []string{"_propagate", "_batch", "_u"} {
			n = strings.TrimSuffix(n, suf)
		}
		seen[n] = true
	}
	var out []string
	for n := range seen {
		out = append(out, n)
	}
	sort.Strings(out)
	return out
}

// TestCoverage reads the header. It fails when no name is found or when the port has a name that the
// header lacks. It fails for a missing function when RICEMATH_GO_STRICT=1 (the port is not complete yet).
func TestCoverage(t *testing.T) {
	names := baseNames(t)
	if len(names) == 0 {
		t.Fatal("no function found in the C header")
	}
	inHeader := map[string]bool{}
	for _, n := range names {
		inHeader[n] = true
	}
	have := map[string]bool{}
	for _, n := range pressure.Implemented() {
		if !inHeader[n] {
			t.Errorf("%s is not in the C header", n)
		}
		have[n] = true
	}
	var missing []string
	for _, n := range names {
		if !have[n] {
			missing = append(missing, n)
		}
	}
	t.Logf("%d of %d functions ported; open: %s", len(have), len(names), strings.Join(missing, " "))
	if len(missing) > 0 && os.Getenv("RICEMATH_GO_STRICT") == "1" {
		t.Errorf("not ported: %s", strings.Join(missing, " "))
	}
}
