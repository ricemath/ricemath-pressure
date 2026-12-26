package pressure_test

import (
	"errors"
	"math"
	"strings"
	"testing"

	pressure "github.com/ricemath/ricemath-pressure/go"
	"github.com/ricemath/ricemath-pressure/go/internal/fixture"
)

func endsOf(s string) pressure.EndCondition {
	switch s {
	case "open":
		return pressure.EndOpen
	case "closed":
		return pressure.EndClosed
	}
	return pressure.EndPlaneStrain
}

func shapeOf(s string) pressure.Shape {
	if s == "sphere" {
		return pressure.ShapeSphere
	}
	return pressure.ShapeCylinder
}

// named holds the plain values of the outputs of one call, in the order of the fixture output names.
type named struct {
	names []string
	plain []float64
	prop  func(sd []float64) ([]float64, [][]float64, error)
}

func single(plain float64, err error, name string, prop func(sd []float64) (pressure.Propagated, error)) (named, error) {
	if err != nil {
		return named{}, err
	}
	return named{[]string{name}, []float64{plain}, func(sd []float64) ([]float64, [][]float64, error) {
		p, e := prop(sd)
		return []float64{p.Output.Value}, [][]float64{p.Gradient}, e
	}}, nil
}

func setOf(names []string, plain []float64, err error, prop func(sd []float64) (pressure.PropagatedSet, error)) (named, error) {
	if err != nil {
		return named{}, err
	}
	return named{names, plain, func(sd []float64) ([]float64, [][]float64, error) {
		p, e := prop(sd)
		if e != nil {
			return nil, nil, e
		}
		vals := make([]float64, len(p.Outputs))
		for i, o := range p.Outputs {
			vals[i] = o.Value
		}
		return vals, p.Gradient, nil
	}}, nil
}

// call runs the plain and Propagate form of a function with the inputs x and the option of a row.
func call(fn, opt string, x []float64) (named, error) {
	x = append([]float64(nil), x...)
	switch fn {
	case "thick_cylinder_axial_stress":
		v, err := pressure.ThickCylinderAxialStress(x[0], x[1], x[2], x[3], x[4], endsOf(opt))
		return single(v, err, "axial", func(sd []float64) (pressure.Propagated, error) {
			return pressure.ThickCylinderAxialStressPropagate(x, sd, nil, endsOf(opt))
		})
	case "lame_radial_displacement":
		v, err := pressure.LameRadialDisplacement(x[0], x[1], x[2], x[3], x[4], x[5], x[6], endsOf(opt))
		return single(v, err, "u", func(sd []float64) (pressure.Propagated, error) {
			return pressure.LameRadialDisplacementPropagate(x, sd, nil, endsOf(opt))
		})
	case "thin_wall_required_thickness":
		v, err := pressure.ThinWallRequiredThickness(x[0], x[1], x[2], x[3], shapeOf(opt))
		return single(v, err, "t", func(sd []float64) (pressure.Propagated, error) {
			return pressure.ThinWallRequiredThicknessPropagate(x, sd, nil, shapeOf(opt))
		})
	case "compound_cylinder_interface_pressure":
		v, err := pressure.CompoundCylinderInterfacePressure(x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7])
		return single(v, err, "pc", func(sd []float64) (pressure.Propagated, error) {
			return pressure.CompoundCylinderInterfacePressurePropagate(x, sd, nil)
		})
	case "external_collapse_long":
		v, err := pressure.ExternalCollapseLong(x[0], x[1], x[2], x[3])
		return single(v, err, "p", func(sd []float64) (pressure.Propagated, error) {
			return pressure.ExternalCollapseLongPropagate(x, sd, nil)
		})
	case "external_collapse_finite":
		v, err := pressure.ExternalCollapseFinite(x[0], x[1], x[2], x[3], x[4])
		return single(v, err, "p", func(sd []float64) (pressure.Propagated, error) {
			return pressure.ExternalCollapseFinitePropagate(x, sd, nil)
		})
	case "external_strain_factor":
		v, err := pressure.ExternalStrainFactor(x[0], x[1], x[2], x[3])
		return single(v, err, "strain", func(sd []float64) (pressure.Propagated, error) {
			return pressure.ExternalStrainFactorPropagate(x, sd, nil)
		})
	case "thin_wall_membrane_stresses":
		sh, en, _ := strings.Cut(opt, ":")
		m, err := pressure.ThinWallMembraneStresses(x[0], x[1], x[2], shapeOf(sh), endsOf(en))
		return setOf([]string{"hoop", "axial", "radial"}, []float64{m.Hoop, m.Axial, m.Radial}, err,
			func(sd []float64) (pressure.PropagatedSet, error) {
				return pressure.ThinWallMembraneStressesPropagate(x, sd, nil, shapeOf(sh), endsOf(en))
			})
	case "thick_cylinder_bore_check":
		b, err := pressure.ThickCylinderBoreCheck(x[0], x[1], x[2], x[3], x[4], x[5], endsOf(opt))
		return setOf([]string{"radial", "hoop", "axial", "von_mises", "tresca", "safety_factor"},
			[]float64{b.Radial, b.Hoop, b.Axial, b.VonMises, b.Tresca, b.SafetyFactor}, err,
			func(sd []float64) (pressure.PropagatedSet, error) {
				return pressure.ThickCylinderBoreCheckPropagate(x, sd, nil, endsOf(opt))
			})
	case "compound_cylinder_stresses":
		c, err := pressure.CompoundCylinderStresses(x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7], x[8], x[9], x[10])
		return setOf([]string{"radial", "hoop"}, []float64{c.Radial, c.Hoop}, err,
			func(sd []float64) (pressure.PropagatedSet, error) {
				return pressure.CompoundCylinderStressesPropagate(x, sd, nil)
			})
	}
	if r, err := callLimitPiping(fn, opt, x); err == nil || err.Error() != "not a function of this replay" {
		return r, err
	}
	return callThickness(fn, opt, x)
}

func indexOf(names []string, n string) int {
	for i, x := range names {
		if x == n {
			return i
		}
	}
	return -1
}

// replayFile replays each line of a reference file for the functions that call knows.
func replayFile(t *testing.T, file string, min int) {
	t.Helper()
	rows, err := fixture.Read(dataDir + file)
	must(t, err)
	n := 0
	for _, row := range rows {
		res, err := call(row.Function, row.Option, row.Inputs)
		if err != nil {
			if err.Error() == "not a function of this replay" {
				continue
			}
			t.Errorf("%s %s: %v", row.Function, row.Case, err)
			continue
		}
		k := indexOf(res.names, row.Output)
		if k < 0 {
			t.Errorf("%s: no output %s", row.Function, row.Output)
			continue
		}
		n++
		if !close(res.plain[k], row.Value) && math.Abs(res.plain[k]-row.Value) > 1e-6*boolTo(math.Abs(row.Value) < 1e-30) {
			t.Errorf("%s %s %s %s: value %v, want %v", row.Function, row.Case, row.Option, row.Output, res.plain[k], row.Value)
		}
		_, g, err := res.prop(make([]float64, len(row.Inputs)))
		must(t, err)
		scale := 0.0
		for _, x := range row.Gradient {
			scale = math.Max(scale, math.Abs(x))
		}
		for i := range row.Gradient {
			if !close(g[k][i], row.Gradient[i]) && math.Abs(g[k][i]-row.Gradient[i]) > 1e-9*scale {
				t.Errorf("%s %s %s %s: gradient[%d] %v, want %v", row.Function, row.Case, row.Option, row.Output, i, g[k][i], row.Gradient[i])
			}
		}
	}
	if n < min {
		t.Fatalf("%d rows replayed, want at least %d", n, min)
	}
}

func boolTo(b bool) float64 {
	if b {
		return 1
	}
	return 0
}

func TestReplayCylinderMore(t *testing.T) { replayFile(t, "cylinder.tsv", 100) }

func TestReplayExternal(t *testing.T) { replayFile(t, "external.tsv", 3) }

func TestInvalidInputMore(t *testing.T) {
	nan := math.NaN()
	cases := map[string]func() error{
		"thick_cylinder_axial_stress": func() error {
			_, e := pressure.ThickCylinderAxialStress(1, 0, 0.05, 0.1, 0.9, pressure.EndClosed)
			return e
		},
		"lame_radial_displacement": func() error {
			_, e := pressure.LameRadialDisplacement(1, 0, 0.05, 0.1, 0.07, -1, 0.3, pressure.EndOpen)
			return e
		},
		"thin_wall_required_thickness": func() error {
			_, e := pressure.ThinWallRequiredThickness(1e6, 0.5, 100e6, 1.5, pressure.ShapeCylinder)
			return e
		},
		"compound_cylinder_interface_pressure": func() error {
			_, e := pressure.CompoundCylinderInterfacePressure(5e-5, 0, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3)
			return e
		},
		"thin_wall_membrane_stresses": func() error {
			_, e := pressure.ThinWallMembraneStresses(1e6, 0.5, nan, pressure.ShapeCylinder, pressure.EndClosed)
			return e
		},
		"thick_cylinder_bore_check": func() error {
			_, e := pressure.ThickCylinderBoreCheck(1e6, 0, 0.1, 0.05, 0.3, 250e6, pressure.EndOpen)
			return e
		},
		"compound_cylinder_stresses": func() error {
			_, e := pressure.CompoundCylinderStresses(5e-5, 1e6, 0, 0.02, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3, 0.5)
			return e
		},
		"external_collapse_long": func() error {
			_, e := pressure.ExternalCollapseLong(200e9, 0.3, 0.5, 0.1)
			return e
		},
		"external_collapse_finite": func() error {
			_, e := pressure.ExternalCollapseFinite(200e9, 0.3, 0.01, 1, -1)
			return e
		},
		"external_collapse": func() error {
			_, e := pressure.ExternalCollapse(200e9, 0.3, 0.01, 1, 0)
			return e
		},
		"external_strain_factor": func() error {
			_, e := pressure.ExternalStrainFactor(0.9, 1, 0.01, 1)
			return e
		},
	}
	want := map[string]string{
		"thick_cylinder_axial_stress": "nu", "lame_radial_displacement": "E", "thin_wall_required_thickness": "joint_efficiency",
		"compound_cylinder_interface_pressure": "r_i", "thin_wall_membrane_stresses": "t", "thick_cylinder_bore_check": "r_o",
		"compound_cylinder_stresses": "r", "external_collapse_long": "t", "external_collapse_finite": "length",
		"external_collapse": "length", "external_strain_factor": "nu",
	}
	for name, f := range cases {
		err := f()
		var pe *pressure.Error
		if !errors.Is(err, pressure.ErrOutOfRange) || !errors.As(err, &pe) || pe.Name != want[name] {
			t.Errorf("%s: want out of range for %q, got %v", name, want[name], err)
		}
	}
}

func TestExternalCollapseMode(t *testing.T) {
	long, _ := pressure.ExternalCollapseLong(200e9, 0.3, 0.01, 1)
	fin, _ := pressure.ExternalCollapseFinite(200e9, 0.3, 0.01, 1, 1)
	r, err := pressure.ExternalCollapse(200e9, 0.3, 0.01, 1, 1)
	must(t, err)
	if r.Governing != pressure.FiniteLength || r.Pressure != math.Max(long, fin) {
		t.Errorf("short tube: %+v", r)
	}
	r, err = pressure.ExternalCollapse(200e9, 0.3, 0.01, 1, 1e3)
	must(t, err)
	if r.Governing != pressure.LongTube || r.Pressure != long {
		t.Errorf("long tube: %+v", r)
	}
}

func TestUncertainFormsMore(t *testing.T) {
	m := pressure.Exact
	pm, _ := pressure.NewMeasured(1e6, 5e4)
	u, err := pressure.ThinWallRequiredThicknessU(pm, m(0.5), m(100e6), m(1), pressure.ShapeSphere)
	must(t, err)
	if u.StdDev <= 0 {
		t.Errorf("std dev %v", u.StdDev)
	}
	// With no load the von Mises stress is 0: no derivative, so no standard deviation.
	sy, _ := pressure.NewMeasured(250e6, 1e6)
	b, err := pressure.ThickCylinderBoreCheckU(m(0), m(0), m(0.05), m(0.1), m(0.3), sy, pressure.EndOpen)
	must(t, err)
	if !errors.Is(b.VonMises.Err, pressure.ErrUnavailable) {
		t.Errorf("von Mises: want unavailable, got %v", b.VonMises.Err)
	}
	b, err = pressure.ThickCylinderBoreCheckU(m(0), m(0), m(0.05), m(0.1), m(0.3), m(250e6), pressure.EndOpen)
	must(t, err)
	if b.VonMises.Err != nil || !math.IsInf(b.SafetyFactor.Value, 1) {
		t.Errorf("exact inputs: %+v", b)
	}
}
