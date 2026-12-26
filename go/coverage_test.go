package pressure_test

import (
	"os"
	"path/filepath"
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

// openModules lists the modules of src/ that the Go port has not finished. Remove a module from the
// list when its last function is ported: the test fails when a complete module is still listed.
var openModules = []string{"limit", "piping", "thickness"}

// moduleOf gives the module (file of src/) of each public function.
func moduleOf(t *testing.T) map[string]string {
	t.Helper()
	files, err := filepath.Glob("../src/*.rs")
	if err != nil || len(files) == 0 {
		t.Fatalf("no source files in ../src: %v", err)
	}
	re := regexp.MustCompile(`(?m)^pub fn ([a-z_0-9]+)[(<]`)
	out := map[string]string{}
	for _, f := range files {
		b, err := os.ReadFile(f)
		if err != nil {
			t.Fatal(err)
		}
		mod := strings.TrimSuffix(filepath.Base(f), ".rs")
		for _, m := range re.FindAllStringSubmatch(string(b), -1) {
			out[m[1]] = mod
		}
	}
	return out
}

// TestCoverage reads the C header and the module of each function in src/. It fails when the port has
// a name that the header lacks, when a function of a module that is not on the open list is missing,
// and when a module on the open list has all its functions.
func TestCoverage(t *testing.T) {
	names := baseNames(t)
	if len(names) == 0 {
		t.Fatal("no function found in the C header")
	}
	modules := moduleOf(t)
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
	open := map[string]bool{}
	for _, m := range openModules {
		open[m] = true
	}
	missingIn := map[string][]string{}
	total := map[string]int{}
	for _, n := range names {
		mod, ok := modules[n]
		if !ok {
			t.Errorf("%s is in the C header but no module of src/ has a function of this name", n)
			continue
		}
		total[mod]++
		if !have[n] {
			missingIn[mod] = append(missingIn[mod], n)
		}
	}
	for mod, miss := range missingIn {
		if !open[mod] {
			t.Errorf("module %s is not on the open list; not ported: %s", mod, strings.Join(miss, " "))
		}
	}
	for _, mod := range openModules {
		if total[mod] > 0 && len(missingIn[mod]) == 0 {
			t.Errorf("module %s is complete: remove it from the open list", mod)
		}
		if total[mod] == 0 {
			t.Errorf("module %s on the open list has no function in the C header", mod)
		}
	}
	t.Logf("%d of %d functions ported; open modules: %s", len(have), len(names), strings.Join(openModules, " "))
}
