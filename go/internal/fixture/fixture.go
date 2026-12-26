// Package fixture reads the reference data of tests/data in place.
package fixture

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
	"strings"
)

// Row is one line of a reference file.
type Row struct {
	Function, Case, Option, Output string
	Inputs                         []float64
	Value                          float64
	Gradient                       []float64
}

func floats(s string) ([]float64, error) {
	if s == "-" || s == "" {
		return nil, nil
	}
	var out []float64
	for _, p := range strings.Split(s, ";") {
		f, err := strconv.ParseFloat(p, 64)
		if err != nil {
			return nil, err
		}
		out = append(out, f)
	}
	return out, nil
}

// Read reads a reference file with the columns function, case, option, inputs, output, value, gradient.
func Read(path string) ([]Row, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer func() { _ = f.Close() }()
	var rows []Row
	sc := bufio.NewScanner(f)
	sc.Buffer(make([]byte, 1<<20), 1<<20)
	for n := 0; sc.Scan(); n++ {
		if n == 0 || strings.TrimSpace(sc.Text()) == "" {
			continue
		}
		c := strings.Split(sc.Text(), "\t")
		if len(c) != 7 {
			return nil, fmt.Errorf("%s:%d: %d columns, want 7", path, n+1, len(c))
		}
		in, err := floats(c[3])
		if err != nil {
			return nil, fmt.Errorf("%s:%d: %w", path, n+1, err)
		}
		val, err := strconv.ParseFloat(c[5], 64)
		if err != nil {
			return nil, fmt.Errorf("%s:%d: %w", path, n+1, err)
		}
		g, err := floats(c[6])
		if err != nil {
			return nil, fmt.Errorf("%s:%d: %w", path, n+1, err)
		}
		rows = append(rows, Row{c[0], c[1], c[2], c[4], in, val, g})
	}
	return rows, sc.Err()
}
