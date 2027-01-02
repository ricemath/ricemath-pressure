# Blood performance baseline

Developer performance reference for the native Blood package `ricemath_pressure` (`blood/pressure/`)
and its benchmark workspace member `bench` (`blood/bench/`).

## Environment

- Compiler: `blood 0.0.25 (store vintage #e480e909)`
- Operating system: `Linux 7.0.0-44-generic #44-Ubuntu SMP PREEMPT_DYNAMIC Fri Nov 6 02:38:04 UTC 2026`
- Processor architecture: `x86_64` (`cpu=intel-f6m79`, default Blood target `x86-64-v3`)
- Line samples (`blood profile --lines`) were not available on this machine (`perf_event_paranoid = 4`),
  so baseline hotspots were established from two `blood bench` runs, `blood profile --alloc`, and code
  inspection.

## How to run benchmarks and profiles

All `blood` commands run in a fresh work copy (`target/blood/work`) with no pre-existing `.blood`
compiler store, offline, and with the same resource limits as the Blood gate step:

```sh
node blood/policy.mjs work
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood check)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood bench --save before)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood bench)
```

After changing library code in a later task, compare against the saved baseline in the same work copy:

```sh
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood bench --compare before)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood bench --save after)
```

To profile allocations on the replay and example binaries:

```sh
nice -n 10 cargo run --offline --locked --quiet -j 2 --example blood_table > target/blood/table.tsv
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood profile check.main --alloc -- ../table.tsv)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood profile example.main --alloc)
```

All tool-generated benchmark and profile files (`.blood/bench/*.jsonl`, `target/blood/*`) remain
outside Git. The Blood gate step compiles `blood/bench/` with `blood check` only and never runs
benchmarks or enforces timing thresholds.

## Baseline measurements (before optimization)

Measured on the unchanged library (`blood bench --save before` followed by a second `blood bench`
run on the same machine, `-O3`, 40 benchmarks). Fixed inputs are taken from `examples/blood_table.rs`
and `examples/blood_functions/*.rs`; batch benchmarks operate on 200-element slices. When the two
runs differ by more than 10 %, the `Baseline` column reports the `min..max` range rather than a
single number.

| Benchmark | Baseline (median ns/iter) | Run 1 (ns/iter) | Run 2 (ns/iter) | Spread | Peak RSS |
|---|---:|---:|---:|---:|---:|
| `bench_autofrettage_pressure` | 921.5 | 921.5 | 926.0 | 0.5% | 2.2–2.3 MiB |
| `bench_autofrettage_residual_stresses` | 3377.0–4146.9 | 4146.9 | 3377.0 | 22.8% | 2.2–2.3 MiB |
| `bench_conical_shell_stresses` | 25.58 | 25.58 | 23.51 | 8.8% | 2.2 MiB |
| `bench_conical_shell_thickness` | 64.38–83.70 | 83.70 | 64.38 | 30.0% | 2.1–2.3 MiB |
| `bench_cylinder_pressure_hoop` | 15.52–28.49 | 28.49 | 15.52 | 83.6% | 2.2–2.3 MiB |
| `bench_cylinder_pressure_hoop_batch` | 5461.0–8554.0 | 8554.0 | 5461.0 | 56.6% | 2.2–2.3 MiB |
| `bench_cylinder_thickness_hoop` | 42.74–47.67 | 42.74 | 47.67 | 11.5% | 2.2–2.3 MiB |
| `bench_cylinder_thickness_hoop_batch` | 5746.5 | 5746.5 | 5899.3 | 2.7% | 2.2–2.3 MiB |
| `bench_ellipsoidal_head_stresses` | 3.08 | 3.08 | 3.04 | 1.3% | 2.2–2.3 MiB |
| `bench_ellipsoidal_head_thickness` | 22.21–30.03 | 22.21 | 30.03 | 35.2% | 2.2 MiB |
| `bench_external_collapse` | 2076.8 | 2076.8 | 2069.9 | 0.3% | 2.2–2.3 MiB |
| `bench_external_collapse_finite` | 1418.9–1693.5 | 1693.5 | 1418.9 | 19.4% | 2.2–2.3 MiB |
| `bench_external_collapse_long` | 703.1–909.2 | 909.2 | 703.1 | 29.3% | 2.2–2.3 MiB |
| `bench_external_strain_factor` | 2071.5–2529.3 | 2529.3 | 2071.5 | 22.1% | 2.2–2.3 MiB |
| `bench_fingerprint` | 767839 | 767839 | 826051 | 7.6% | 2.2–2.3 MiB |
| `bench_flange_bolt_loads` | 3.02–39.82 | 3.02 | 39.82 | 1218.5% | 2.2–2.3 MiB |
| `bench_flat_circular_cover_thickness` | 31.71–51.22 | 31.71 | 51.22 | 61.5% | 2.2–2.3 MiB |
| `bench_fraction` | 5.85 | 5.85 | 6.23 | 6.5% | 2.2 MiB |
| `bench_full_yield_pressure` | 472.3–529.8 | 472.3 | 529.8 | 12.2% | 2.2–2.3 MiB |
| `bench_largest_unsupported_length` | 884.3 | 884.3 | 830.4 | 6.5% | 2.2–2.3 MiB |
| `bench_linear_from_log10` | 65.67–75.20 | 75.20 | 65.67 | 14.5% | 2.2–2.3 MiB |
| `bench_log10_from_linear` | 2.45 | 2.45 | 2.56 | 4.5% | 2.2–2.3 MiB |
| `bench_pipe_bending_stress` | 35.23–40.26 | 35.23 | 40.26 | 14.3% | 2.2–2.3 MiB |
| `bench_pipe_bending_stress_batch` | 7502.3–8524.0 | 7502.3 | 8524.0 | 13.6% | 2.2–2.3 MiB |
| `bench_pipe_displacement_stress` | 28.97–57.31 | 28.97 | 57.31 | 97.8% | 2.2–2.3 MiB |
| `bench_pipe_displacement_stress_batch` | 2733.1–3140.5 | 2733.1 | 3140.5 | 14.9% | 2.2–2.3 MiB |
| `bench_pipe_order_thickness` | 19.37–29.99 | 29.99 | 19.37 | 54.8% | 2.2–2.3 MiB |
| `bench_pipe_pressure_thickness` | 34.33 | 34.33 | 36.51 | 6.4% | 2.1–2.3 MiB |
| `bench_pipe_pressure_thickness_batch` | 6611.2 | 6611.2 | 7239.1 | 9.5% | 2.2–2.3 MiB |
| `bench_pipe_pressure_thickness_simple` | 2.54–9.69 | 9.69 | 2.54 | 281.5% | 2.2–2.3 MiB |
| `bench_pipe_pressure_thickness_simple_batch` | 1700.9–2236.6 | 1700.9 | 2236.6 | 31.5% | 2.2–2.3 MiB |
| `bench_pipe_sustained_stress` | 171.7 | 171.7 | 162.5 | 5.7% | 2.2–2.3 MiB |
| `bench_pipe_thickness_with_allowances` | 2.58–10.41 | 10.41 | 2.58 | 303.5% | 2.2–2.3 MiB |
| `bench_saddle_longitudinal_stress` | 2.60–16.03 | 16.03 | 2.60 | 516.5% | 2.2–2.3 MiB |
| `bench_saddle_longitudinal_stress_batch` | 3405.8–7207.1 | 3405.8 | 7207.1 | 111.6% | 2.2–2.3 MiB |
| `bench_saddle_shear_stress` | 13.51–27.88 | 13.51 | 27.88 | 106.4% | 2.2–2.3 MiB |
| `bench_saddle_shear_stress_batch` | 2506.7–3625.9 | 3625.9 | 2506.7 | 44.6% | 2.2–2.3 MiB |
| `bench_sphere_thickness` | 52.62–68.57 | 52.62 | 68.57 | 30.3% | 2.2 MiB |
| `bench_thick_cylinder_thermal_stress` | 2802.8 | 2802.8 | 2914.5 | 4.0% | 2.2–2.3 MiB |
| `bench_yaml` | 611249–808145 | 611249 | 808145 | 32.2% | 2.2–2.3 MiB |

## Allocation profile summary

- `blood profile check.main --alloc -- ../table.tsv`: median wall `198.18 ms`, `426.0K` heap
  allocations (`68.8 MiB`, `169.3 B/alloc`), `47` buffer copies, instrumentation RSS `22.1 MiB`.
  Library static allocation sites appearing in the top 15:
  - `ricemath_pressure.limit.autofrettage_pressure` (31 `buf_alloc_zeroed_buf` relocs)
  - `ricemath_pressure.external.finite_dual` (19 `buf_alloc_zeroed_buf` relocs)
  - `ricemath_pressure.external.external_collapse_finite` (16 `buf_alloc_zeroed_buf` relocs)
- `blood profile example.main --alloc`: median wall `1.64 ms`, `4` heap allocations (`256 B`,
  `64.0 B/alloc`), `0` buffer copies, instrumentation RSS `1.5 MiB` (only `std.push_f64_ryu`,
  `Error.message`, and `Show_for_str` allocate).

## Measured hotspots

1. **`ricemath_pressure.config` (`yaml`: 611–808 us/iter; `fingerprint`: 768–826 us/iter):**
   `yaml` builds the output with repeated `str` pushes and per-number formatting, and `fingerprint`
   calls `yaml(settings)` to materialize the full `str` before hashing byte-by-byte via `text.byte(i)`
   on an owned `str` (instead of a `[u8]` view or `std.bytes.Bytes` buffer).
2. **`ricemath_pressure.external` and `ricemath_pressure.limit` (472–4147 ns/iter for scalar calls):**
   Both modules represent forward-mode dual numbers as `Dual { v: f64, d: Vec<f64> }`, allocating a
   new `Vec<f64>` on every arithmetic step (`dual_k`, `dual_var`, `dual_add`, `dual_sub`, `dual_mul`,
   `dual_div`, `dual_sqrt`, `dual_chain`). Replacing heap-allocated `Vec<f64>` with fixed-size
   stack dual types or analytic scalar gradient checks eliminates these allocations.
3. **`ricemath_pressure.batch` (1.70–8.55 us per 200-element call, 8.5–42.8 ns/element):**
   All eight batch functions loop scalar element-by-element, calling per-element helpers that pass
   temporary `[f64]` gradient arrays to `finite_ev` and perform scalar `sqrt`/division. These are
   direct candidates for hoisted checks and `std.simd` (`f64x4` on x86-64-v3 AVX2) kernels where
   bit-exactness with Rust is preserved.
4. **Scalar transcendental and multi-step formulas (`pipe_sustained_stress` 162–172 ns,
   `conical_shell_thickness` 64–84 ns, `linear_from_log10` 66–75 ns, `sphere_thickness` 53–69 ns):**
   Dominated by pure-Blood `libm` kernels (`thickness_cos`, `thickness_cbrt`, `uncertain_exp10`) and
   multi-argument gradient checks.

## Omitted public functions

`blood/pressure/` exports 94 `pub fn` items; 40 are benchmarked in `blood/bench/bench.blood` (all
functions used in `blood/example/main.blood`, all 8 computing batch functions, all 4 `external`
functions, all 5 `limit` functions, the most-referenced `thickness` and `piping` functions, and
key `exact`, `uncertain`, and `config` functions). The remaining 54 public functions are omitted
from the 40-benchmark cap:

- `ricemath_pressure.thickness` (7): `cylinder_thickness_axial`, `cylinder_pressure_axial`,
  `sphere_pressure`, `ellipsoidal_head_pressure`, `conical_shell_pressure`,
  `flat_circular_cover_pressure`, `opening_area_balance`
- `ricemath_pressure.piping` (4): `pipe_pressure_from_thickness`, `pipe_torsion_stress`,
  `pipe_sustained_check`, `saddle_bending_moments`
- `ricemath_pressure.batch` (2): `batch_kernel`, `BatchError.message`
- `ricemath_pressure.config` (7): `apply_yaml`, `apply_env_text`, `apply_env_var`, `from_yaml`,
  `ConfigError.message`, `ConfigErrorKind.message`, `ConfigErrorKind.name`
- `ricemath_pressure.settings` (20): `Constants.codata2022`, `Constants.by_key`, `Settings.new`,
  `Settings.info`, `Settings.get`, `Settings.set`, `Settings.set_fraction`, `Settings.set_named`,
  `Settings.validate`, `named_set_value`, `measured_exact`, `measured_parts`, `num_count`,
  `num_key`, `num_entry`, `num_get`, `num_put`, `num_in_range`, `set_entry`, `set_select`
- `ricemath_pressure.uncertain` (6): `Measured.new`, `Measured.exact`, `Measured.value`,
  `Measured.std_dev`, `Unavailable.message`, `UncertainError.message`
- `ricemath_pressure` (1): `Error.message`
- `ricemath_pressure.math_kernels` (7, internal module-bridge exports): `thickness_cbrt`,
  `thickness_cos`, `thickness_sin`, `thickness_tan`, `uncertain_exp10`, `uncertain_log10`,
  `limit_log`

## Unchanged library verification baseline

Recorded before any library code optimization so later tasks can verify zero regressions:

- Native Blood source tests (`blood test` / `node blood/policy.mjs check`): `131`
  (`picked=131 executed=131 passed=131 failed=0 skipped=0 refused=0`)
- Rust public functions accounted for (`node blood/policy.mjs coverage`): `172`
- Bit-exact replay table (`target/blood/replay target/blood/table.tsv`): `Compared 43245 lines`
- `// Not ported:` entries in `blood/pressure/` (`18`): `apply_text` (`config.blood`);
  `external_collapse_long_u`, `external_collapse_long_propagate`, `external_collapse_finite_u`,
  `external_collapse_finite_propagate`, `external_collapse_u`, `external_strain_factor_u`,
  `external_strain_factor_propagate` (`external.blood`); `largest_unsupported_length_u`,
  `autofrettage_pressure_u`, `autofrettage_pressure_propagate`, `full_yield_pressure_u`,
  `full_yield_pressure_propagate`, `autofrettage_residual_stresses_u`,
  `autofrettage_residual_stresses_propagate`, `thick_cylinder_thermal_stress_u`,
  `thick_cylinder_thermal_stress_propagate` (`limit.blood`); `from_parts` (`uncertain.blood`).
