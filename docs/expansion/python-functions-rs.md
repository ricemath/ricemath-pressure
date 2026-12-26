# Python wrappers of the functions

New: `python/pyrmathpressure/_functions.py` (written by `tools/gen_python_functions.py`, checked by
`tools/gate.sh`), `python/pyrmathpressure/_call.py` (the helpers), `CallError`, `tools/check_python_functions.py`
and `tests/python_functions.rs`.

Signatures: each wrapper has the Rust name, the Rust argument names, `correlation=None` and `settings=None`.
It returns `float | Uncertain`, or a named tuple for a function with several outputs.

Measured: the wrappers give the bits of the C call for the 34 functions with one number as result
(`tools/check_python_functions.py`); the other results equal the reference rows to a relative 1e-9.

Left out: `budget=True` and `_budget` functions (the crate has none, so the C library has none); the uncertain
form of `external_collapse` and `largest_unsupported_length` (the C library has none: `CallError` `Unavailable`);
calibration sets (none is shipped, so `calibrations()` is empty); the `settings=` argument changes no result
because no formula reads a setting.
