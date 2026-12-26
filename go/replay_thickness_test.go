package pressure_test

import (
	"errors"
	"math"
	"testing"

	pressure "github.com/ricemath/ricemath-pressure/go"
)

func edgeOf(s string) pressure.CoverEdge {
	if s == "clamped" {
		return pressure.CoverClamped
	}
	return pressure.CoverFreeTurning
}

type plainFn func(x []float64) (float64, error)
type propFn func(x, sd []float64) (pressure.Propagated, error)

// singleCases lists the single-output functions of the thickness module: plain call, Propagate call
// and the name of the output in tests/data/thickness.tsv.
func singleCases(opt string) map[string]struct {
	out   string
	plain plainFn
	prop  propFn
} {
	type c = struct {
		out   string
		plain plainFn
		prop  propFn
	}
	f4 := func(out string, p func(a, b, c, d float64) (float64, error), q func(v, s []float64, r [][]float64) (pressure.Propagated, error)) c {
		return c{out, func(x []float64) (float64, error) { return p(x[0], x[1], x[2], x[3]) },
			func(x, sd []float64) (pressure.Propagated, error) { return q(x, sd, nil) }}
	}
	f5 := func(out string, p func(a, b, c, d, e float64) (float64, error), q func(v, s []float64, r [][]float64) (pressure.Propagated, error)) c {
		return c{out, func(x []float64) (float64, error) { return p(x[0], x[1], x[2], x[3], x[4]) },
			func(x, sd []float64) (pressure.Propagated, error) { return q(x, sd, nil) }}
	}
	edge := edgeOf(opt)
	return map[string]c{
		"cylinder_thickness_hoop":    f4("t", pressure.CylinderThicknessHoop, pressure.CylinderThicknessHoopPropagate),
		"cylinder_pressure_hoop":     f4("p", pressure.CylinderPressureHoop, pressure.CylinderPressureHoopPropagate),
		"cylinder_thickness_axial":   f4("t", pressure.CylinderThicknessAxial, pressure.CylinderThicknessAxialPropagate),
		"cylinder_pressure_axial":    f4("p", pressure.CylinderPressureAxial, pressure.CylinderPressureAxialPropagate),
		"sphere_thickness":           f4("t", pressure.SphereThickness, pressure.SphereThicknessPropagate),
		"sphere_pressure":            f4("p", pressure.SpherePressure, pressure.SpherePressurePropagate),
		"ellipsoidal_head_thickness": f5("t", pressure.EllipsoidalHeadThickness, pressure.EllipsoidalHeadThicknessPropagate),
		"ellipsoidal_head_pressure":  f5("p", pressure.EllipsoidalHeadPressure, pressure.EllipsoidalHeadPressurePropagate),
		"conical_shell_thickness":    f5("t", pressure.ConicalShellThickness, pressure.ConicalShellThicknessPropagate),
		"conical_shell_pressure":     f5("p", pressure.ConicalShellPressure, pressure.ConicalShellPressurePropagate),
		"flat_circular_cover_thickness": f5("t",
			func(a, b, c, d, e float64) (float64, error) {
				return pressure.FlatCircularCoverThickness(a, b, c, d, e, edge)
			},
			func(v, s []float64, r [][]float64) (pressure.Propagated, error) {
				return pressure.FlatCircularCoverThicknessPropagate(v, s, r, edge)
			}),
		"flat_circular_cover_pressure": f5("p",
			func(a, b, c, d, e float64) (float64, error) {
				return pressure.FlatCircularCoverPressure(a, b, c, d, e, edge)
			},
			func(v, s []float64, r [][]float64) (pressure.Propagated, error) {
				return pressure.FlatCircularCoverPressurePropagate(v, s, r, edge)
			}),
	}
}

// callThickness is the part of call for the thickness module.
func callThickness(fn, opt string, x []float64) (named, error) {
	if c, ok := singleCases(opt)[fn]; ok {
		v, err := c.plain(x)
		return single(v, err, c.out, func(sd []float64) (pressure.Propagated, error) { return c.prop(x, sd) })
	}
	switch fn {
	case "ellipsoidal_head_stresses":
		r, err := pressure.EllipsoidalHeadStresses(x[0], x[1], x[2], x[3])
		return setOf([]string{"crown", "equator_meridian", "equator_hoop"}, []float64{r.Crown, r.EquatorMeridian, r.EquatorHoop}, err,
			func(sd []float64) (pressure.PropagatedSet, error) {
				return pressure.EllipsoidalHeadStressesPropagate(x, sd, nil)
			})
	case "conical_shell_stresses":
		r, err := pressure.ConicalShellStresses(x[0], x[1], x[2], x[3])
		return setOf([]string{"hoop", "meridian"}, []float64{r.Hoop, r.Meridian}, err,
			func(sd []float64) (pressure.PropagatedSet, error) {
				return pressure.ConicalShellStressesPropagate(x, sd, nil)
			})
	case "opening_area_balance":
		r, err := pressure.OpeningAreaBalance(x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7])
		return setOf([]string{"removed", "shell", "nozzle", "extra", "spare", "difference"},
			[]float64{r.Removed, r.Shell, r.Nozzle, r.Extra, r.Spare, r.Difference}, err,
			func(sd []float64) (pressure.PropagatedSet, error) {
				return pressure.OpeningAreaBalancePropagate(x, sd, nil)
			})
	case "flange_bolt_loads":
		r, err := pressure.FlangeBoltLoads(x[0], x[1], x[2], x[3], x[4], x[5])
		return setOf([]string{"operating", "seating", "governing", "bolt_area"},
			[]float64{r.Operating, r.Seating, r.Governing, r.BoltArea}, err,
			func(sd []float64) (pressure.PropagatedSet, error) {
				return pressure.FlangeBoltLoadsPropagate(x, sd, nil)
			})
	}
	return named{}, errors.New("not a function of this replay")
}

func TestReplayThickness(t *testing.T) { replayFile(t, "thickness.tsv", 79) }

func TestInvalidInputThickness(t *testing.T) {
	nan := math.NaN()
	cases := []struct {
		name, arg string
		f         func() error
	}{
		{"cylinder_thickness_hoop", "p", func() error { _, e := pressure.CylinderThicknessHoop(200e6, 0.5, 138e6, 0.85); return e }},
		{"cylinder_pressure_hoop", "e", func() error { _, e := pressure.CylinderPressureHoop(0.01, 0.5, 138e6, 1.5); return e }},
		{"cylinder_thickness_axial", "r", func() error { _, e := pressure.CylinderThicknessAxial(1e6, 0, 138e6, 0.85); return e }},
		{"cylinder_pressure_axial", "t", func() error { _, e := pressure.CylinderPressureAxial(-1, 0.5, 138e6, 0.85); return e }},
		{"sphere_thickness", "p", func() error { _, e := pressure.SphereThickness(300e6, 0.5, 138e6, 0.85); return e }},
		{"sphere_pressure", "s", func() error { _, e := pressure.SpherePressure(0.01, 0.5, 0, 0.85); return e }},
		{"ellipsoidal_head_stresses", "t", func() error { _, e := pressure.EllipsoidalHeadStresses(1e6, 0.5, 0.25, 0); return e }},
		{"ellipsoidal_head_thickness", "b", func() error { _, e := pressure.EllipsoidalHeadThickness(1e6, 0.5, nan, 138e6, 0.85); return e }},
		{"ellipsoidal_head_pressure", "a", func() error { _, e := pressure.EllipsoidalHeadPressure(0.01, -1, 0.25, 138e6, 0.85); return e }},
		{"conical_shell_stresses", "alpha", func() error { _, e := pressure.ConicalShellStresses(1e6, 0.5, 0.01, math.Pi/2); return e }},
		{"conical_shell_thickness", "r", func() error { _, e := pressure.ConicalShellThickness(1e6, 0, 138e6, 0.85, 0.3); return e }},
		{"conical_shell_pressure", "e", func() error { _, e := pressure.ConicalShellPressure(0.01, 0.5, 138e6, 0, 0.3); return e }},
		{"flat_circular_cover_thickness", "nu", func() error {
			_, e := pressure.FlatCircularCoverThickness(1e6, 0.5, 138e6, 0.85, 0.7, pressure.CoverClamped)
			return e
		}},
		{"flat_circular_cover_pressure", "a", func() error {
			_, e := pressure.FlatCircularCoverPressure(0.01, 0, 138e6, 0.85, 0.3, pressure.CoverFreeTurning)
			return e
		}},
		{"opening_area_balance", "width", func() error {
			_, e := pressure.OpeningAreaBalance(0.2, 0.005, 0.01, 0.1, 0.01, 0.005, 0.05, 0)
			return e
		}},
		{"flange_bolt_loads", "bolt_stress", func() error { _, e := pressure.FlangeBoltLoads(0.3, 0.01, 1e6, 1e6, 1e6, 0); return e }},
	}
	for _, c := range cases {
		err := c.f()
		var pe *pressure.Error
		if !errors.Is(err, pressure.ErrOutOfRange) || !errors.As(err, &pe) || pe.Name != c.arg {
			t.Errorf("%s: want out of range for %q, got %v", c.name, c.arg, err)
		}
	}
}

func TestUncertainFormsThickness(t *testing.T) {
	m := pressure.Exact
	pm, _ := pressure.NewMeasured(2e6, 1e5)
	u, err := pressure.CylinderThicknessHoopU(pm, m(0.5), m(138e6), m(0.85))
	must(t, err)
	if u.StdDev <= 0 {
		t.Errorf("std dev %v", u.StdDev)
	}
	// Equal operating and seating loads: the governing load has no single derivative.
	gm, _ := pressure.NewMeasured(0.3, 1e-3)
	r, err := pressure.FlangeBoltLoadsU(gm, m(0.01), m(0), m(0), m(1e6), m(500e6))
	must(t, err)
	if r.Seating.Err != nil || r.Seating.StdDev <= 0 {
		t.Errorf("seating: %+v", r.Seating)
	}
	c, err := pressure.FlatCircularCoverThicknessU(pm, m(0.5), m(138e6), m(0.85), m(0.3), pressure.CoverFreeTurning)
	must(t, err)
	if c.StdDev <= 0 {
		t.Errorf("cover std dev %v", c.StdDev)
	}
}
