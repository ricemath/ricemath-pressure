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

Acceptance evidence for review:

1. Given the implemented Go functions, when
   `python3 -I tools/check_language_functions.py` runs, then it exits zero and
   reports `languages: good, 159 functions, 13 languages`. None of the 19 task
   names remains in a Go gap list.
2. Given the shared oracle data, when `go/replay_gaps_test.go` runs, then
   `TestReplayBatches` proves all eight batch forms; `TestReplaySettingsYAML`,
   `TestSettingsAccessAndRoundtrip`, `TestReplaySettingsDefaults` and
   `TestReplaySettingsFractions` prove the eleven settings calls, including
   metadata, validation, errors and exact fractions. Each test passes with
   the race detector in less than one second.
3. Given the specified base commit's 19-line Go gap list, when the language
   checker rewrites the lists, then `tools/language_gaps/go.txt` is absent
   because all its entries are implemented. The diff of `tools/language_gaps/`
   contains only that deletion, with no new gap lines.
4. Given the final head, when merge tests run `tools/gate.sh`, then it must
   exit zero with final line `GATE GREEN`. This run does not claim that
   result: the execution instructions reserve the full gate for merge tests.

The three reviewed staticcheck findings in `go/settings_yaml.go` are resolved
by equivalent Boolean conditions. The focused command
`golangci-lint run --config .golangci.yml ./...` from `go/` reports `0 issues.`
with a writable cache. All 16 generator checks named by the gate and the
page checks pass without generated changes.
