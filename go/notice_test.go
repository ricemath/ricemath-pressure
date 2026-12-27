package pressure_test

import (
	"bytes"
	"os"
	"testing"
)

// The NOTICE of the Go module is a copy of the root NOTICE: the licence texts of the
// compiled-in crates must travel with each copy of the library.
func TestNoticeCopyEqualsRoot(t *testing.T) {
	root, err := os.ReadFile("../NOTICE")
	if err != nil {
		t.Fatal(err)
	}
	copied, err := os.ReadFile("NOTICE")
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(root, copied) {
		t.Fatal("go/NOTICE differs from NOTICE; copy the root file over it")
	}
}
