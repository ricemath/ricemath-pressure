# Go batch and settings parity

Go now has the eight batch functions named in the C header: `CylinderPressureHoopBatch`,
`CylinderThicknessHoopBatch`, `PipeBendingStressBatch`, `PipeDisplacementStressBatch`,
`PipePressureThicknessBatch`, `PipePressureThicknessSimpleBatch`,
`SaddleLongitudinalStressBatch` and `SaddleShearStressBatch`.
Each takes one `[]float64` for each scalar input, then `out []float64`, and returns
`(*ElementError, error)`. Unequal lengths write nothing; invalid elements become NaN.
The first invalid element is reported while remaining elements continue.

The settings signatures are:

```go
func SettingsDefault() Settings
func SettingsGet(s Settings, key string) (Measured, error)
func SettingsSet(s *Settings, key string, value Measured) error
func SettingsSetFraction(s *Settings, key string, num, den int64) error
func SettingsSetNamed(s *Settings, key, setKey string) error
func SettingsValidate(s Settings) error
func SettingsApplyYAML(s *Settings, text string) (int, error)
func SettingsYAML(s Settings) string
func SettingsFingerprint(s Settings) uint64
func SettingsInfoCount() int
func SettingsInfo(index int) (SettingInfo, error)
```

`go/replay_gaps_test.go` replays `tests/data/thickness.tsv` and `tests/data/piping.tsv`.
Batch outputs match the scalar bits exactly and the oracle rows within the existing Go
replay tolerance. It also tests empty slices, length mismatches, invalid elements and
continued evaluation. The shared YAML cases are generated into
`tests/data/go/go_settings_yaml.tsv` by `tools/oracle/go_settings.py`.
Generated defaults, canonical YAML and the FNV-1a fingerprint match exactly.
Fractions replay `tests/fixtures/exact_numbers.tsv` with exact binary64 bits.

All 19 requested gaps are filled. No Rust formula or C header changed. Go uses scalar
batch loops; SIMD and offset-overlapping output slices are outside this task.
Settings are passed as values or pointers without global mutable defaults. The formulas
currently use none of the physical constants. File and environment loaders are outside
this task; the caller supplies YAML text.

Go settings fixtures live in `tests/data/go/`: the shared top-level TSV files hold
formula replay rows for all language packages. `TestSharedFormulaFixtures` checks
the shared schema and function names to prevent settings data entering that stream.

Focused validation after the fixture move passed:

- `TestReplayBatches`, `TestReplaySettingsYAML`, `TestSettingsAccessAndRoundtrip`,
  `TestReplaySettingsDefaults`, `TestReplaySettingsFractions`, `TestCoverage` and
  `TestSharedFormulaFixtures` with Go's race detector (each below one second).
- `r/tests/testthat/test-functions.R` against the installed R package, including
  the formula replay and invalid-input cases reported by review.
- `tools/check_language_functions.py` (159 functions, 13 languages), with the Go
  gap list reduced from 19 entries on the base to zero and no new entries.
- All 16 `tools/gen_*.py --check` commands named by the gate, `tools/check_pages.py`,
  the lint baseline check and Ruff for the settings fixture generator.

The whole `tools/gate.sh` run is reserved for merge tests by the work packet's
execution instructions; its exit status remains to be checked there.
