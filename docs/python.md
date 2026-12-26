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
The wrappers of the calculation functions are not written yet; `effective` is the hook for `settings=`.
