package pressure_test

import (
	"errors"
	"math"
	"os"
	"strconv"
	"strings"
	"testing"

	pressure "github.com/ricemath/ricemath-pressure/go"
	"github.com/ricemath/ricemath-pressure/go/internal/fixture"
)

// Given generated oracle rows, each batch must replay them and match the scalar bits.
func TestReplayBatches(t *testing.T) {
	batches := map[string]func([][]float64, []float64) (*pressure.ElementError, error){
		"cylinder_pressure_hoop": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.CylinderPressureHoopBatch(x[0], x[1], x[2], x[3], out)
		},
		"cylinder_thickness_hoop": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.CylinderThicknessHoopBatch(x[0], x[1], x[2], x[3], out)
		},
		"pipe_bending_stress": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.PipeBendingStressBatch(x[0], x[1], x[2], x[3], x[4], out)
		},
		"pipe_displacement_stress": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.PipeDisplacementStressBatch(x[0], x[1], x[2], out)
		},
		"pipe_pressure_thickness": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.PipePressureThicknessBatch(x[0], x[1], x[2], out)
		},
		"pipe_pressure_thickness_simple": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.PipePressureThicknessSimpleBatch(x[0], x[1], x[2], out)
		},
		"saddle_longitudinal_stress": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.SaddleLongitudinalStressBatch(x[0], x[1], x[2], x[3], out)
		},
		"saddle_shear_stress": func(x [][]float64, out []float64) (*pressure.ElementError, error) {
			return pressure.SaddleShearStressBatch(x[0], x[1], x[2], out)
		},
	}
	for name, batch := range batches {
		t.Run(name, func(t *testing.T) {
			var rows []fixture.Row
			for _, file := range []string{"thickness.tsv", "piping.tsv"} {
				rr, err := fixture.Read(dataDir + file)
				must(t, err)
				for _, r := range rr {
					if r.Function == name {
						rows = append(rows, r)
					}
				}
			}
			if len(rows) == 0 {
				t.Fatal("no oracle rows")
			}
			x := make([][]float64, len(rows[0].Inputs))
			for j := range x {
				for _, r := range rows {
					x[j] = append(x[j], r.Inputs[j])
				}
			}
			out := make([]float64, len(rows))
			first, err := batch(x, out)
			must(t, err)
			if first != nil {
				t.Fatal(first)
			}
			for i, r := range rows {
				v, err := call(name, r.Option, r.Inputs)
				must(t, err)
				if math.Float64bits(out[i]) != math.Float64bits(v.plain[0]) || !close(out[i], r.Value) {
					t.Fatalf("%s: %v want %v", r.Case, out[i], r.Value)
				}
			}
			// Length errors leave the caller's output untouched.
			before := append([]float64(nil), out...)
			short := append([][]float64(nil), x...)
			short[0] = nil
			_, err = batch(short, out)
			var length *pressure.BatchError
			if !errors.As(err, &length) || length.Expected != len(out) || length.Found != 0 {
				t.Fatalf("length error: %v", err)
			}
			for i := range out {
				if out[i] != before[i] {
					t.Fatal("length mismatch wrote output")
				}
			}
			// Invalid elements become NaN; valid elements after them still run.
			x[0][0] = math.NaN()
			first, err = batch(x, out)
			must(t, err)
			if first == nil || first.Index != 0 || first.Err == nil || !math.IsNaN(out[0]) {
				t.Fatalf("invalid element: %v %v", first, out)
			}
			for i := 1; i < len(out); i++ {
				if out[i] != before[i] {
					t.Fatal("valid element changed")
				}
			}
			for j := range x {
				x[j] = nil
			}
			first, err = batch(x, nil)
			must(t, err)
			if first != nil {
				t.Fatal(first)
			}
		})
	}
}

// Given the shared config cases, YAML application has the same values, errors and atomicity.
func TestReplaySettingsYAML(t *testing.T) {
	data, err := os.ReadFile("../spec/config_cases.tsv")
	must(t, err)
	for _, line := range strings.Split(string(data), "\n") {
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		c := strings.Split(line, "\t")
		if c[1] != "yaml" {
			continue
		}
		t.Run(c[0], func(t *testing.T) {
			s := pressure.SettingsDefault()
			before := s
			text := strings.NewReplacer(`\n`, "\n", `\r`, "\r", `\t`, "\t").Replace(c[2])
			n, err := pressure.SettingsApplyYAML(&s, text)
			expect := strings.Fields(c[3])
			if expect[0] == "ok" {
				must(t, err)
				want, _ := strconv.Atoi(expect[1])
				if n != want {
					t.Fatalf("applied %d want %d", n, want)
				}
			} else {
				var ce *pressure.ConfigError
				want, _ := strconv.Atoi(expect[2])
				if !errors.As(err, &ce) || ce.Kind != expect[1] || ce.Line != want {
					t.Fatalf("error %v want %s", err, c[3])
				}
				if s != before {
					t.Fatal("error changed settings")
				}
			}
			if c[4] != "" {
				for _, check := range strings.Split(c[4], ";") {
					parts := strings.SplitN(check, "=", 2)
					nums := strings.Fields(parts[1])
					v, _ := strconv.ParseFloat(nums[0], 64)
					sd, _ := strconv.ParseFloat(nums[1], 64)
					got, err := pressure.SettingsGet(s, parts[0])
					must(t, err)
					if got.Value != v || got.StdDev != sd {
						t.Fatalf("%s = %+v want %v %v", parts[0], got, v, sd)
					}
				}
			}
		})
	}
}

func TestSettingsAccessAndRoundtrip(t *testing.T) {
	s := pressure.SettingsDefault()
	must(t, pressure.SettingsValidate(s))
	if pressure.SettingsInfoCount() != 1 {
		t.Fatal("metadata count")
	}
	info, err := pressure.SettingsInfo(0)
	must(t, err)
	if info.Key != "constants" {
		t.Fatal(info)
	}
	if _, err := pressure.SettingsInfo(pressure.SettingsInfoCount()); err == nil {
		t.Fatal("metadata index accepted")
	}
	key := "constants.gravitational_constant"
	must(t, pressure.SettingsSetFraction(&s, key, 1, 3))
	v, err := pressure.SettingsGet(s, key)
	must(t, err)
	if v != pressure.Exact(1.0/3.0) {
		t.Fatal(v)
	}
	must(t, pressure.SettingsSet(&s, key+"_sd", pressure.Exact(1.0/8.0)))
	sd, err := pressure.SettingsGet(s, key+"_sd")
	must(t, err)
	if sd != pressure.Exact(1.0/8.0) {
		t.Fatal(sd)
	}
	text := pressure.SettingsYAML(s)
	other := pressure.SettingsDefault()
	_, err = pressure.SettingsApplyYAML(&other, text)
	must(t, err)
	if other != s || pressure.SettingsFingerprint(other) != pressure.SettingsFingerprint(s) {
		t.Fatal("roundtrip")
	}
	if pressure.SettingsFingerprint(s) == pressure.SettingsFingerprint(pressure.SettingsDefault()) {
		t.Fatal("fingerprint ignored changes")
	}
	before := s
	for _, change := range []func() error{
		func() error { return pressure.SettingsSetFraction(&s, key, 1, 0) },
		func() error { return pressure.SettingsSetFraction(&s, key, 1<<54, 1) },
		func() error { return pressure.SettingsSet(&s, key, pressure.Exact(math.NaN())) },
		func() error { return pressure.SettingsSet(&s, key, pressure.Measured{Value: 1, StdDev: -1}) },
		func() error { return pressure.SettingsSetNamed(&s, "constants", "unknown") },
		func() error { return pressure.SettingsSetNamed(&s, "unknown", "codata2022") },
	} {
		if err := change(); err == nil || s != before {
			t.Fatalf("mutation on failure: %v", err)
		}
	}
	if _, err := pressure.SettingsGet(s, "unknown"); err == nil {
		t.Fatal("unknown key accepted")
	}
	must(t, pressure.SettingsSetNamed(&s, "constants", "codata2022"))
	if s != pressure.SettingsDefault() {
		t.Fatal("named reset")
	}
	if err := pressure.SettingsValidate(pressure.Settings{}); err == nil {
		t.Fatal("invalid zero settings accepted")
	}
}
