package pressure_test

import (
	"errors"
	"math"
	"testing"

	pressure "github.com/ricemath/ricemath-pressure/go"
	"github.com/ricemath/ricemath-pressure/go/internal/fixture"
)

const dataDir = "../tests/data/"

func close(a, b float64) bool {
	if a == b {
		return true
	}
	return math.Abs(a-b) <= 1e-9*math.Max(math.Abs(a), math.Abs(b))+1e-12
}

// plain gives the plain value of one output of a function with the inputs of a row.
func plain(t *testing.T, fn, output string, x []float64) (float64, bool) {
	t.Helper()
	switch fn {
	case "lame_radial_stress":
		v, err := pressure.LameRadialStress(x[0], x[1], x[2], x[3], x[4])
		must(t, err)
		return v, true
	case "lame_hoop_stress":
		v, err := pressure.LameHoopStress(x[0], x[1], x[2], x[3], x[4])
		must(t, err)
		return v, true
	case "thick_sphere_stresses":
		s, err := pressure.ThickSphereStresses(x[0], x[1], x[2], x[3], x[4])
		must(t, err)
		if output == "radial" {
			return s.Radial, true
		}
		return s.Hoop, true
	}
	return 0, false
}

func gradient(t *testing.T, fn, output string, x []float64) []float64 {
	t.Helper()
	sd := make([]float64, len(x))
	switch fn {
	case "lame_radial_stress":
		p, err := pressure.LameRadialStressPropagate(x, sd, nil)
		must(t, err)
		return p.Gradient
	case "lame_hoop_stress":
		p, err := pressure.LameHoopStressPropagate(x, sd, nil)
		must(t, err)
		return p.Gradient
	}
	r, h, err := pressure.ThickSphereStressesPropagate(x, sd, nil)
	must(t, err)
	if output == "radial" {
		return r.Gradient
	}
	return h.Gradient
}

func must(t *testing.T, err error) {
	t.Helper()
	if err != nil {
		t.Fatal(err)
	}
}

func TestReplayCylinder(t *testing.T) {
	rows, err := fixture.Read(dataDir + "cylinder.tsv")
	must(t, err)
	n := 0
	for _, row := range rows {
		v, ok := plain(t, row.Function, row.Output, row.Inputs)
		if !ok {
			continue
		}
		n++
		if !close(v, row.Value) {
			t.Errorf("%s %s %s: value %v, want %v", row.Function, row.Case, row.Output, v, row.Value)
		}
		g := gradient(t, row.Function, row.Output, row.Inputs)
		// A gradient entry that is 0 in the reference is zero up to rounding of the row scale.
		scale := 0.0
		for _, x := range row.Gradient {
			scale = math.Max(scale, math.Abs(x))
		}
		for i := range row.Gradient {
			if !close(g[i], row.Gradient[i]) && math.Abs(g[i]-row.Gradient[i]) > 1e-9*scale {
				t.Errorf("%s %s %s: gradient[%d] %v, want %v", row.Function, row.Case, row.Output, i, g[i], row.Gradient[i])
			}
		}
	}
	if n == 0 {
		t.Fatal("no row was replayed")
	}
}

func TestInvalidInput(t *testing.T) {
	bad := [][]float64{{1, 0, 0.1, 0.05, 0.07}, {1, 0, 0.05, 0.1, 0.2}, {math.NaN(), 0, 0.05, 0.1, 0.07}}
	for _, x := range bad {
		_, e1 := pressure.LameRadialStress(x[0], x[1], x[2], x[3], x[4])
		_, e2 := pressure.LameHoopStress(x[0], x[1], x[2], x[3], x[4])
		_, e3 := pressure.ThickSphereStresses(x[0], x[1], x[2], x[3], x[4])
		for _, err := range []error{e1, e2, e3} {
			if !errors.Is(err, pressure.ErrOutOfRange) {
				t.Errorf("%v: want out of range, got %v", x, err)
			}
			var pe *pressure.Error
			if !errors.As(err, &pe) || pe.Name == "" {
				t.Errorf("%v: error carries no argument name: %v", x, err)
			}
		}
	}
}

func TestUncertainRules(t *testing.T) {
	m := pressure.Exact
	exact, err := pressure.LameHoopStressU(m(50e6), m(0), m(0.05), m(0.1), m(0.05))
	must(t, err)
	plainV, _ := pressure.LameHoopStress(50e6, 0, 0.05, 0.1, 0.05)
	if exact.Value != plainV || exact.StdDev != 0 {
		t.Errorf("exact inputs: %+v", exact)
	}
	pm, err := pressure.NewMeasured(50e6, 1e6)
	must(t, err)
	u, err := pressure.LameHoopStressU(pm, m(0), m(0.05), m(0.1), m(0.05))
	must(t, err)
	if !close(u.StdDev, 1e6*1.6666666666666667) {
		t.Errorf("std dev %v", u.StdDev)
	}
	if _, err := pressure.NewMeasured(1, -1); !errors.Is(err, pressure.ErrBadStdDev) {
		t.Errorf("negative std dev: %v", err)
	}
	x := []float64{1e6, 0, 0.05, 0.1, 0.07}
	s := []float64{1, 0, 0, 0, 0}
	for _, r := range [][][]float64{
		{{1, 0.5, 0, 0, 0}, {0.4, 1, 0, 0, 0}, {0, 0, 1, 0, 0}, {0, 0, 0, 1, 0}, {0, 0, 0, 0, 1}},
		{{2, 0, 0, 0, 0}, {0, 1, 0, 0, 0}, {0, 0, 1, 0, 0}, {0, 0, 0, 1, 0}, {0, 0, 0, 0, 1}},
		{{1, 2, 0, 0, 0}, {2, 1, 0, 0, 0}, {0, 0, 1, 0, 0}, {0, 0, 0, 1, 0}, {0, 0, 0, 0, 1}},
	} {
		if _, err := pressure.LameHoopStressPropagate(x, s, r); !errors.Is(err, pressure.ErrBadCorrelation) {
			t.Errorf("correlation %v: %v", r, err)
		}
	}
	// Correlated inputs: perfectly correlated p_i and p_o with equal std dev.
	r := [][]float64{{1, 1, 0, 0, 0}, {1, 1, 0, 0, 0}, {0, 0, 1, 0, 0}, {0, 0, 0, 1, 0}, {0, 0, 0, 0, 1}}
	p, err := pressure.LameHoopStressPropagate(x, []float64{1e3, 1e3, 0, 0, 0}, r)
	must(t, err)
	want := math.Abs(p.Gradient[0]+p.Gradient[1]) * 1e3
	if !close(p.Output.StdDev, want) {
		t.Errorf("correlated std dev %v, want %v", p.Output.StdDev, want)
	}
}
