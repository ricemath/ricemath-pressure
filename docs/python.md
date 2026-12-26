# Python package

The package `pyrmathpressure` (folder `python/`) calls the C library with `ctypes`. It has no dependency and
needs Python 3.10 or later. The loader looks in `python/pyrmathpressure/_lib/` first, then in `target/release/`
and `target/debug/` of a source checkout (`cargo build --release -p ricemath-pressure-capi`). A built library is
package data and is never a tracked file.

```python
from fractions import Fraction
import pyrmathpressure as rm

s = rm.Settings.from_file("ricemath.yml")      # also Settings(), Settings.from_env(), rm.load_env_file(".env")
s.constants__speed_of_light = (3e8, 10.0)      # value and standard deviation
s.set("constants.gravitational_constant", Fraction(1, 3))   # exact: goes through the fraction call
print(s.yaml(), s.fingerprint(), s.copy())
```

Each key is an attribute; `.` of a key is written `__` (`constants__speed_of_light`). A number set without
standard deviation is exact; a `str` selects a named set. Python opens files and reads the environment; the C
library parses the text, so all languages accept the same text.

## Sources

At import the module object `rm.settings` reads the file that `RICEMATH_CONFIG` names, then the variables
`RICEMATH_PRESSURE_*`. It never searches a folder for a file. Order: defaults, file, environment, values that the
program sets on `rm.settings`, the argument `settings=` of one call (`rm.effective(settings)`).
`load_env_file` does not change `os.environ`.

## Errors

`ConfigError` (a `ValueError`) has the fields `kind`, `line`, `key`, `reason` and `path`; each kind of
`spec/settings.md` section 3.4 has a subclass (`UnknownKeyError`, `DuplicateKeyError`, ...). A wrong file at
import raises an error whose text names the file and the line. A `Settings` object is not shared state: each
thread can have its own.

## Tests

`tests/python_settings.rs` runs `tools/check_python_settings.py`: each case of `spec/config_cases.tsv`, the
order of the sources, a wrong key, `RICEMATH_CONFIG` in a new process and 4 threads with their own `Settings`.

## Functions

Every public function of the crate has a wrapper with its Rust name and the keyword names of the Rust
arguments (`rm.lame_radial_stress(p_i=..., p_o=..., r_i=..., r_o=..., r=...)`). The wrappers are in
`python/pyrmathpressure/_functions.py`, written by `tools/gen_python_functions.py` from
`capi/include/ricemath_pressure.h`, `spec/functions/` and the reference rows; the gate fails when the file differs.
Each has type hints and a docstring with formula, units, range, source and one example.

```python
import pyrmathpressure as rm

rm.thin_wall_membrane_stresses(2e6, 0.4, 0.008, rm.Shape.CYLINDER, rm.Ends.OPEN).hoop      # float
rm.sphere_thickness(rm.Measured(1e6, 1e4), 1.0, 1.4e8, 1.0)   # Uncertain(value, std_dev, warning)
rm.sphere_thickness(rm.Measured(1e6, 1e4), rm.Measured(1.0, 0.01), 1.4e8, 1.0)
```

- A plain number gives a `float` (or a named tuple of floats for a function with several outputs). When one
  argument is a `Measured` (value and standard deviation) or an `Uncertain`, the same name gives an `Uncertain`
  (or a named tuple of `Uncertain`). `correlation=` takes the matrix, one row for each uncertain-capable number
  in the order of the arguments (enum arguments are not in it).
- Enums are `IntEnum` (`Shape`, `Ends`, `CoverEdge`, `Criterion`, `CollapseFormula`, `LengthLimitKind`,
  `WarningKind`); a call also accepts the lower-case member name as a `str`.
- A wrong input raises `CallError` (a `ValueError`) with `kind` (`OutOfRange`, `NotFinite`, `BadStdDev`,
  `BadCorrelation`, `Unavailable`) and the argument in `key`.
- `settings=` is accepted by each function and checked for its type. No formula reads a setting yet
  (`settings: none` in `spec/functions/`), so it changes no result.
- `calibrations()` gives the keys of the shipped calibration sets with their citation. No set is shipped yet,
  so it is an empty `dict`.
- Not in the package yet, because the C library has no such call: `budget=True` and the `_budget` functions
  (the crate has none), and the uncertain form of `external_collapse` and `largest_unsupported_length`
  (they raise `CallError` kind `Unavailable`).

`tests/python_functions.rs` runs `tools/check_python_functions.py`: each reference row of `tests/data/*.tsv`
(the result has the bits of the C call), an exact input gives the plain value, an uncertain input gives a
standard deviation, and one invalid input for each function.

## Describe, arrays and the user page

`Settings.describe(as_dict=False)` (and `rm.describe(settings=None, as_dict=False)`) lists each key with value, standard deviation, unit, citation (from `spec/constants.tsv` through `_describe_data.py`, written by `tools/gen_python_describe.py`) and its source. The `_batch` functions (`_batch.py`) take lists, `array.array` or buffers and give `array.array`; the field `index` of the error is the first bad item. `python/tests/test_wheel_contract.py` builds the wheel offline and checks it; `python/README.md` is the user page, and `tools/check_python_readme.py` runs its examples. `tests/python_user.rs` runs all of them. The wheel has the tag `py3-none-any`; a platform tag is open.

The Fortran module `ricemath_pressure` (`fortran/`) has the same function names, settings and errors as this package; see `fortran/README.md`.

The Java package `com.ricemath.pressure` (folder `java/`) has the same function names (in camel case), the same settings and the same errors; see `java/README.md`.

## C#

C# has the same functions, settings and errors as this package: see `csharp/README.md`.

## MATLAB and GNU Octave

The MATLAB and GNU Octave package `matlab/` has the same function names, settings and errors; see `matlab/README.md`.

The same calls exist in Excel as `RICEMATH.PRESSURE.<NAME>` (see `excel/README.md`): the Excel names are the Python names in capitals, the uncertain form has the ending `_U`, and the settings calls are `SETTINGS_RESET`, `SETTINGS_FROM_YAML`, `SETTINGS_FROM_ENV`, `SETTINGS_SET`, `SETTINGS_GET`, `SETTINGS_YAML` and `SETTINGS_DESCRIBE`.

The COBOL programs call the same C library: see `cobol/README.md`.

## Ada

The Ada library in `ada/` has the same function names, units and errors for the Lame functions of the module `cylinder` (plain, `_U` and `_Propagate` forms); see `ada/README.md`.

## Perl

The Perl package in `perl/` has the same function names, settings calls and errors as this package; see `perl/README.md`.

## Excel add-in

The Python functions are also in Excel as the add-in `excel-xll/` (names `PRESSURE_<FUNCTION>`, with the ending `_U` for an uncertain number); see `excel-xll/README.md`.
