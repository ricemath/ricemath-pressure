# Changelog

## Unreleased

- Fortran module `ricemath_pressure` (`fortran/`, fpm): all functions of the C header, `measured` and `_propagate` forms, `settings_t`, the calls on arrays; `tools/gen_fortran.py` writes the code and the gate builds it with `-std=f2018 -Wall -Wextra -Werror` and runs the tests.

- MATLAB and GNU Octave package `matlab/` (`ricemath.pressure`, not published): one `.m` file for each function over one MEX gateway, written by `tools/gen_matlab.py`; arrays, uncertain numbers, settings, Octave tests and the user page `matlab/README.md`.
- Excel package `excel/` (Office.js custom functions `RICEMATH.PRESSURE.*` over `wasm/js/`): `_U` forms, settings functions, `tools/gen_excel.py`, Node tests and the user page `excel/README.md`.
- COBOL package `cobol/` (not published): copybooks, GnuCOBOL tests that replay the reference data and `spec/config_cases.tsv`, the generator `tools/gen_cobol.py`, gate steps and a user page `cobol/README.md`.
- Perl package `Math::RiceMath::Pressure` (`perl/`): FFI::Platypus over the C library, settings, uncertain forms, replay tests, `tools/gen_perl.py` and gate steps (perlcritic, perltidy, prove); see `perl/README.md`.
- R package `ricemathpressure` (`r/`): the functions over the C library with vectors, `std_dev=` for uncertain results, `settings()` and the settings calls, errors of class `ricemath_pressure_error`, and the user page `r/README.md`; the gate installs it into a temporary library and runs testthat (`tools/check_r_package.sh`).
- Workflow files for tests on more platforms, Python wheels and C archives (`platform-tests.yml`, `platform-wheels.yml`, `c-release.yml`, with the callers `release-ci.yml` and `wheels.yml`); the test `tests/ci_workflows.rs`.
- Go library (`go/`): errors, uncertain numbers, `internal/fixture`, the Lame functions of `cylinder`, a replay test, a coverage test of the C header and a gate step; other modules are open.
- Python package: `Settings.describe()` (value, standard deviation, unit, citation and source of each key), the eight `_batch` calls on lists, `array.array` and buffers, the wheel contract test, and the user page `python/README.md` with checked examples.
- Python package: a wrapper for each public function (`_functions.py`, written by `tools/gen_python_functions.py`), one name for the plain and the uncertain call, enums, `correlation=`, `settings=` and `calibrations()`; see `docs/python.md`.

- Python package `pyrmathpressure` (`python/`): `Settings`, the module object `settings`, `load_env_file` and errors that are a `ValueError`; see `docs/python.md`.

- The rules of the library: settings with cited constants (`spec/settings.md`), uncertainty and exact numbers (`spec/uncertainty.md`), the first set of constants and the planner records of the calibrations.
- The modules `error`, `uncertain`, `settings` and `config`: the types of the uncertainty rules, `Settings` with the CODATA 2022 constants, and the `.yml` and `.env` config text.
- The module `exact` (`fraction`), fractions `p/q` in config text, `Settings::set_fraction`, and the gate check `tools/check_exact_numbers.py` (`spec/exact.md`).
- The module `cylinder`: membrane stresses, Lame stresses of thick cylinders and spheres, axial stress, radial displacement, bore check (von Mises, Tresca), required thin-wall thickness and shrink-fitted cylinders, each with the plain, `_u` and `_propagate` forms.
- The module `thickness`: thickness and pressure of cylinders, spheres, ellipsoidal heads, cones and flat covers, the area balance of an opening and flange bolt loads, each with the plain, `_u` and `_propagate` forms.
- The modules `external` and `limit`: elastic collapse under external pressure, longest unsupported length, autofrettage pressure and residual stresses, full-yield pressure and thermal stress of a thick cylinder, each with the plain, `_u` and `_propagate` forms where the result is a real number.
- The module `piping`: pipe wall thickness and pressure, allowances, pipe bending, torsion, combined and sustained stress, the sustained check, bending moments of a vessel on two saddles, and the longitudinal and shear stress of the shell, each with the plain, `_u` and `_propagate` forms.
- The C library `capi/` (crate `ricemath-pressure-capi`, header `capi/include/ricemath_pressure.h`): status codes for each error kind, and the settings record with its get, set, config text, fingerprint, validate and info calls.
- C library: plain calls of the modules `cylinder` and `thickness` (`rm_pressure_<function>`), with enums as `int32_t` constants and result structs. These modules use no settings, so there are no `_with` calls.
- The C library calls of the modules `external`, `limit` and `piping`: the plain call of each public function (these modules use no setting, so there are no `_with` calls), with `RM_PRESSURE_CRITERION_*`, `RM_PRESSURE_COLLAPSE_*` and `RM_PRESSURE_LENGTH_*` constants.
- The C library calls with uncertainty: `rm_pressure_<function>_u` (inputs as `rm_pressure_measured`) and `rm_pressure_<function>_propagate` (values, standard deviations, an optional correlation matrix row by row, and a gradient buffer) for each of the 46 functions of the modules `cylinder`, `thickness`, `external`, `limit` and `piping`. A warning is a field of the result; an output that is not available has the field status `RM_PRESSURE_ERR_UNAVAILABLE` and its reason in the detail struct. The crate has no `_budget` function yet, so there is no budget export.
- The C library batch calls `rm_pressure_<function>_batch` for the eight batch functions, the feature `simd` of the crate `capi`, `docs/c-api.md` and the checked example `capi/examples/batch.c`.
- The Excel add-in `excel-xll/` (`.xll` for 64-bit Windows, not published): the plain and `_U` form of each function of the C header as `PRESSURE_<NAME>`, `tools/gen_excel_xll.py`, a host replay of the reference data, the settings functions `PRESSURE_SETTINGS_*`, a user page. The correlation (`_propagate`) and batch calls are open.
- The WebAssembly build `wasm/` (crate `ricemath-pressure-wasm`, `wasm/build.sh`, `docs/wasm.md`): the exports of the C library by name, the calls `rm_pressure_wasm_alloc` and `rm_pressure_wasm_free` for the memory of the caller, host tests and a Node replay of the reference rows and the config cases.
- The module `batch`: eight batch calls (slices in, a slice out, typed length errors) for pipe, saddle and cylinder-thickness functions, with scalar kernels that give the bits of the plain functions.
- The gate builds the library for a microcontroller (Rust target `thumbv7em-none-eabihf`, without the standard library, with and without the `simd` feature).
- The JavaScript package `wasm/js/` (`@ricemath/pressure`, not published): camelCase functions with plain or uncertain arguments, the class `Settings`, the error class `PressureError`, TypeScript types, a user page `wasm/js/README.md`, and the generator `tools/gen_js.py`.
