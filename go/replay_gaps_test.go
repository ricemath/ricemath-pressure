package pressure_test

import (
	"errors"
	"math"
	"os"
	"path/filepath"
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
	data, err := os.ReadFile(dataDir + "go/go_settings_yaml.tsv")
	must(t, err)
	for _, line := range strings.Split(string(data), "\n") {
		if line == "" || strings.HasPrefix(line, "id\t") {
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
			if c[4] != "-" {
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

// Given generated defaults and canonical text, settings match the specification bit for bit.
func TestReplaySettingsDefaults(t *testing.T) {
	rows, err := fixture.Read(dataDir + "go/go_settings_constants.tsv")
	must(t, err)
	s := pressure.SettingsDefault()
	for _, row := range rows {
		got, err := pressure.SettingsGet(s, row.Output)
		must(t, err)
		if got.Value != row.Value || got.StdDev != row.Gradient[0] {
			t.Fatalf("%s: %+v", row.Case, got)
		}
	}
	data, err := os.ReadFile(dataDir + "go/go_settings_fingerprint.tsv")
	must(t, err)
	cells := strings.Split(strings.Split(strings.TrimSpace(string(data)), "\n")[1], "\t")
	yaml := strings.ReplaceAll(cells[0], `\n`, "\n")
	want, err := strconv.ParseUint(cells[1], 10, 64)
	must(t, err)
	if pressure.SettingsYAML(s) != yaml {
		t.Fatalf("canonical YAML differs:\n%s", pressure.SettingsYAML(s))
	}
	if got := pressure.SettingsFingerprint(s); got != want {
		t.Fatalf("fingerprint %d want %d", got, want)
	}
}

// Given exact-number oracle fractions, setters and YAML preserve their reference bits.
func TestReplaySettingsFractions(t *testing.T) {
	data, err := os.ReadFile("../tests/fixtures/exact_numbers.tsv")
	must(t, err)
	for _, line := range strings.Split(string(data), "\n")[1:] {
		if line == "" {
			continue
		}
		cells := strings.Split(line, "\t")
		if cells[1] == "-" {
			continue
		}
		num, err := strconv.ParseInt(cells[1], 10, 64)
		must(t, err)
		den, err := strconv.ParseInt(cells[2], 10, 64)
		must(t, err)
		bits, err := strconv.ParseUint(cells[3], 16, 64)
		must(t, err)
		t.Run(cells[0], func(t *testing.T) {
			s := pressure.SettingsDefault()
			key := "constants.speed_of_light"
			err := pressure.SettingsSetFraction(&s, key, num, den)
			if num <= 0 {
				if err == nil {
					t.Fatal("nonpositive constant accepted")
				}
				return
			}
			must(t, err)
			v, err := pressure.SettingsGet(s, key)
			must(t, err)
			if math.Float64bits(v.Value) != bits || v.StdDev != 0 {
				t.Fatal(v)
			}
			other := pressure.SettingsDefault()
			_, err = pressure.SettingsApplyYAML(&other, pressure.SettingsYAML(s))
			must(t, err)
			if s != other {
				t.Fatal("fraction roundtrip")
			}
		})
	}
}

// Given shared formula fixtures, their schema and function names must remain usable by every language.
func TestSharedFormulaFixtures(t *testing.T) {
	files, err := filepath.Glob(dataDir + "*.tsv")
	must(t, err)
	if len(files) == 0 {
		t.Fatal("no shared formula fixtures")
	}
	known := map[string]bool{}
	for _, name := range pressure.Implemented() {
		known[name] = true
	}
	for _, file := range files {
		if filepath.Base(file) == "plain_api.tsv" {
			continue // Plain-call pins have their own schema and reader.
		}
		t.Run(filepath.Base(file), func(t *testing.T) {
			data, err := os.ReadFile(file)
			must(t, err)
			header, _, _ := strings.Cut(string(data), "\n")
			if header != "function\tcase\toption\tinputs\toutput\tvalue\tgradient" {
				t.Fatalf("shared formula schema differs: %s", header)
			}
			rows, err := fixture.Read(file)
			must(t, err)
			for _, row := range rows {
				if !known[row.Function] {
					t.Errorf("%s is not a shared formula", row.Function)
				}
			}
		})
	}
}
