package pressure_test

import (
	"errors"
	"math"
	"testing"

	pressure "github.com/ricemath/ricemath-pressure/go"
)

func criterionOf(s string) pressure.Criterion {
	if s == "mises" {
		return pressure.VonMisesClosedEnds
	}
	return pressure.Tresca
}

// plain1 builds the replay entry of a function with one output.
func plain1(x []float64, name string, f func([]float64) (float64, error), prop func(x, sd []float64) (pressure.Propagated, error)) (named, error) {
	v, err := f(x)
	return single(v, err, name, func(sd []float64) (pressure.Propagated, error) { return prop(x, sd) })
}

func callLimitPiping(fn, opt string, x []float64) (named, error) {
	c := criterionOf(opt)
	switch fn {
	case "autofrettage_pressure":
		return plain1(x, "p", func(x []float64) (float64, error) { return pressure.AutofrettagePressure(x[0], x[1], x[2], x[3], c) },
			func(x, sd []float64) (pressure.Propagated, error) {
				return pressure.AutofrettagePressurePropagate(x, sd, nil, c)
			})
	case "full_yield_pressure":
		return plain1(x, "p", func(x []float64) (float64, error) { return pressure.FullYieldPressure(x[0], x[1], x[2], c) },
			func(x, sd []float64) (pressure.Propagated, error) {
				return pressure.FullYieldPressurePropagate(x, sd, nil, c)
			})
	case "autofrettage_residual_stresses":
		r, err := pressure.AutofrettageResidualStresses(x[0], x[1], x[2], x[3], c, x[4])
		return setOf([]string{"radial", "hoop"}, []float64{r.Radial, r.Hoop}, err, func(sd []float64) (pressure.PropagatedSet, error) {
			return pressure.AutofrettageResidualStressesPropagate(x, sd, nil, c)
		})
	case "thick_cylinder_thermal_stress":
		r, err := pressure.ThickCylinderThermalStress(x[0], x[1], x[2], x[3], x[4], x[5], x[6])
		return setOf([]string{"radial", "hoop", "axial"}, []float64{r.Radial, r.Hoop, r.Axial}, err, func(sd []float64) (pressure.PropagatedSet, error) {
			return pressure.ThickCylinderThermalStressPropagate(x, sd, nil)
		})
	case "pipe_sustained_check":
		r, err := pressure.PipeSustainedCheck(x[0], x[1])
		return setOf([]string{"ratio", "margin"}, []float64{r.Ratio, r.Margin}, err, func(sd []float64) (pressure.PropagatedSet, error) {
			return pressure.PipeSustainedCheckPropagate(x, sd, nil)
		})
	case "saddle_bending_moments":
		r, err := pressure.SaddleBendingMoments(x[0], x[1], x[2], x[3], x[4])
		return setOf([]string{"midspan", "saddle"}, []float64{r.Midspan, r.Saddle}, err, func(sd []float64) (pressure.PropagatedSet, error) {
			return pressure.SaddleBendingMomentsPropagate(x, sd, nil)
		})
	}
	if e, ok := singlePiping[fn]; ok {
		return plain1(x, pipeOutput(fn), e.plain, e.prop)
	}
	return named{}, errors.New("not a function of this replay")
}

// pipeOutput is the output name of the reference rows of a piping function.
func pipeOutput(fn string) string {
	switch fn {
	case "pipe_pressure_thickness", "pipe_pressure_thickness_simple", "pipe_thickness_with_allowances", "pipe_order_thickness":
		return "t"
	case "pipe_pressure_from_thickness":
		return "p"
	}
	return "s"
}

type pipeFn struct {
	plain func(x []float64) (float64, error)
	prop  func(x, sd []float64) (pressure.Propagated, error)
}

var singlePiping = map[string]pipeFn{
	"pipe_pressure_thickness": {func(x []float64) (float64, error) { return pressure.PipePressureThickness(x[0], x[1], x[2]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipePressureThicknessPropagate(x, sd, nil)
	}},
	"pipe_pressure_thickness_simple": {func(x []float64) (float64, error) { return pressure.PipePressureThicknessSimple(x[0], x[1], x[2]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipePressureThicknessSimplePropagate(x, sd, nil)
	}},
	"pipe_pressure_from_thickness": {func(x []float64) (float64, error) { return pressure.PipePressureFromThickness(x[0], x[1], x[2]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipePressureFromThicknessPropagate(x, sd, nil)
	}},
	"pipe_thickness_with_allowances": {func(x []float64) (float64, error) { return pressure.PipeThicknessWithAllowances(x[0], x[1]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipeThicknessWithAllowancesPropagate(x, sd, nil)
	}},
	"pipe_order_thickness": {func(x []float64) (float64, error) { return pressure.PipeOrderThickness(x[0], x[1]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipeOrderThicknessPropagate(x, sd, nil)
	}},
	"pipe_bending_stress": {func(x []float64) (float64, error) { return pressure.PipeBendingStress(x[0], x[1], x[2], x[3], x[4]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipeBendingStressPropagate(x, sd, nil)
	}},
	"pipe_torsion_stress": {func(x []float64) (float64, error) { return pressure.PipeTorsionStress(x[0], x[1]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipeTorsionStressPropagate(x, sd, nil)
	}},
	"pipe_displacement_stress": {func(x []float64) (float64, error) { return pressure.PipeDisplacementStress(x[0], x[1], x[2]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipeDisplacementStressPropagate(x, sd, nil)
	}},
	"pipe_sustained_stress": {func(x []float64) (float64, error) {
		return pressure.PipeSustainedStress(x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7], x[8], x[9], x[10])
	}, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.PipeSustainedStressPropagate(x, sd, nil)
	}},
	"saddle_longitudinal_stress": {func(x []float64) (float64, error) { return pressure.SaddleLongitudinalStress(x[0], x[1], x[2], x[3]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.SaddleLongitudinalStressPropagate(x, sd, nil)
	}},
	"saddle_shear_stress": {func(x []float64) (float64, error) { return pressure.SaddleShearStress(x[0], x[1], x[2]) }, func(x, sd []float64) (pressure.Propagated, error) {
		return pressure.SaddleShearStressPropagate(x, sd, nil)
	}},
}

func TestReplayLimit(t *testing.T) { replayFile(t, "external.tsv", 30) }

func TestReplayPiping(t *testing.T) { replayFile(t, "piping.tsv", 25) }

func TestInvalidInputLimitPiping(t *testing.T) {
	nan := math.NaN()
	cr := pressure.Tresca
	type c struct {
		want string
		f    func() error
	}
	cases := map[string]c{
		"largest_unsupported_length": {"p", func() error { _, e := pressure.LargestUnsupportedLength(0, 200e9, 0.3, 0.01, 1, 2); return e }},
		"autofrettage_pressure":      {"c", func() error { _, e := pressure.AutofrettagePressure(1, 2, 3, 300e6, cr); return e }},
		"full_yield_pressure":        {"r_o", func() error { _, e := pressure.FullYieldPressure(2, 1, 300e6, cr); return e }},
		"autofrettage_residual_stresses": {"r", func() error {
			_, e := pressure.AutofrettageResidualStresses(1, 2, 1.5, 300e6, cr, 3)
			return e
		}},
		"thick_cylinder_thermal_stress": {"dt", func() error {
			_, e := pressure.ThickCylinderThermalStress(200e9, 1.2e-5, 0.3, 0.1, 0.2, nan, 0.15)
			return e
		}},
		"pipe_pressure_thickness":        {"p", func() error { _, e := pressure.PipePressureThickness(2e8, 0.2, 1.38e8); return e }},
		"pipe_pressure_thickness_simple": {"d_o", func() error { _, e := pressure.PipePressureThicknessSimple(1e6, 0, 1.38e8); return e }},
		"pipe_pressure_from_thickness":   {"t", func() error { _, e := pressure.PipePressureFromThickness(0.2, 0.2, 1.38e8); return e }},
		"pipe_thickness_with_allowances": {"c", func() error { _, e := pressure.PipeThicknessWithAllowances(0.004, -1); return e }},
		"pipe_order_thickness":           {"tol", func() error { _, e := pressure.PipeOrderThickness(0.005, 1); return e }},
		"pipe_bending_stress":            {"z", func() error { _, e := pressure.PipeBendingStress(1, 1, 1, 1, 0); return e }},
		"pipe_torsion_stress":            {"z", func() error { _, e := pressure.PipeTorsionStress(1, -1); return e }},
		"pipe_displacement_stress":       {"s_b", func() error { _, e := pressure.PipeDisplacementStress(1, -1, 1); return e }},
		"pipe_sustained_stress": {"t", func() error {
			_, e := pressure.PipeSustainedStress(5e6, 0.2, 0.1, 0, 1, 1, 1, 1, 1, 0.005, 0.0002)
			return e
		}},
		"pipe_sustained_check":       {"s_h", func() error { _, e := pressure.PipeSustainedCheck(1, 0); return e }},
		"saddle_bending_moments":     {"a", func() error { _, e := pressure.SaddleBendingMoments(1e5, 10, 1, 0.5, 6); return e }},
		"saddle_longitudinal_stress": {"k1", func() error { _, e := pressure.SaddleLongitudinalStress(1, 1, 0.01, 0); return e }},
		"saddle_shear_stress":        {"t", func() error { _, e := pressure.SaddleShearStress(1, 1, nan); return e }},
	}
	for name, k := range cases {
		err := k.f()
		var pe *pressure.Error
		if !errors.Is(err, pressure.ErrOutOfRange) || !errors.As(err, &pe) || pe.Name != k.want {
			t.Errorf("%s: want out of range for %q, got %v", name, k.want, err)
		}
	}
}

func TestLargestUnsupportedLength(t *testing.T) {
	e, nu, th, d := 200e9, 0.3, 0.01, 1.0
	q := 1.5e6
	lim, err := pressure.LargestUnsupportedLength(q/2, e, nu, th, d, 2)
	must(t, err)
	if lim.AnyLength {
		t.Fatal("a length is expected")
	}
	b, err := pressure.ExternalCollapseFinite(e, nu, th, d, lim.Length)
	must(t, err)
	if math.Abs(b-q) >= 1e-6*q {
		t.Errorf("round trip %v, want %v", b, q)
	}
	lim, err = pressure.LargestUnsupportedLength(1e3, e, nu, th, d, 2)
	must(t, err)
	if !lim.AnyLength {
		t.Errorf("any length expected: %+v", lim)
	}
}

func TestLimitPipingUncertainForms(t *testing.T) {
	m := pressure.Exact
	u, err := pressure.PipePressureThicknessU(m(5e6), m(0.2191), m(138e6))
	must(t, err)
	v, _ := pressure.PipePressureThickness(5e6, 0.2191, 138e6)
	if u.Value != v || u.StdDev != 0 {
		t.Errorf("exact inputs: %+v", u)
	}
	pm, err := pressure.NewMeasured(5e6, 1e5)
	must(t, err)
	u, err = pressure.PipePressureThicknessSimpleU(pm, m(0.2191), m(138e6))
	must(t, err)
	if !close(u.StdDev, 1e5*0.2191/(2*138e6)) {
		t.Errorf("std dev %v", u.StdDev)
	}
	// Zero bending moments: the value exists, the standard deviation does not.
	sd := pressure.Measured{Value: 0, StdDev: 1}
	if _, err := pressure.PipeBendingStressU(sd, m(0), m(1), m(1), m(1)); !errors.Is(err, pressure.ErrUnavailable) {
		t.Errorf("zero root: %v", err)
	}
	a, err := pressure.AutofrettageResidualStressesU(m(1), m(2), m(1.5), m(300e6), pressure.Tresca, m(1.2))
	must(t, err)
	r, _ := pressure.AutofrettageResidualStresses(1, 2, 1.5, 300e6, pressure.Tresca, 1.2)
	if a.Radial.Value != r.Radial || a.Hoop.Value != r.Hoop {
		t.Errorf("residual U: %+v vs %+v", a, r)
	}
	if _, err := pressure.FullYieldPressureU(m(0.1), m(0.25), m(250e6), pressure.VonMisesClosedEnds); err != nil {
		t.Error(err)
	}
}
