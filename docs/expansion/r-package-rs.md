# R package `ricemathpressure` (folder `r/`)

New signatures: each public function of `docs/pages/functions.md` that has a C call, as `name(<numbers>, <options>, std_dev = NULL, correlation = NULL, settings = NULL)`. Numbers are vectors, recycled to the longest one. An option (`shape`, `ends`, `edge`, `criterion`) is a name or its C number. A plain call gives a numeric vector, or a named list for a result with several outputs. With `std_dev` (a named list or vector, by argument name) the result has `value`, `std_dev` and `warning`, from the `_propagate` call of the C library. A function without that call gives the error kind `Unavailable` (`external_collapse`, `largest_unsupported_length`).

Settings: `settings()`, `settings_from_file()`, `settings_from_env()`, `set_default_settings()`, `settings_yaml()`, `describe_settings()`, `settings_get()`, `settings_set()`, `settings_apply_yaml()`, `settings_apply_env_text()`, `settings_fingerprint()`. A settings object holds the block of the C library as a raw vector; each change gives a new object. At load the package reads the file of `RICEMATH_CONFIG`, then `RICEMATH_PRESSURE_*`. The parser is the one of the C library.

Layout: `tools/gen_r_functions.py` writes `r/src/functions.c` (one thunk for each C call and the table), `r/R/functions.R`, `r/R/describe_data.R`, `r/NAMESPACE`, the function man page and the function table of `r/README.md`. `r/src/glue.c` holds the registered `.Call` entries. `r/src/Makevars` reads the header and library folders from the variables `RM_R_CAPI_INCLUDE` and `RM_R_CAPI_LIB`; the gate sets them.

Accuracy: the R call gives the bits of the C call (the tests compare vector calls with scalar calls) and agrees with the reference rows of `tests/data/` to a relative 1e-9.

Left out: the batch calls with settings, `describe_settings()` does not give the line of a value in a file (only the file), and the set that a `.yml` file selects is not tracked for the citation. The reference rows of `external_collapse` and `largest_unsupported_length` are not in `tests/data/`; the tests call them for an invalid input only.
