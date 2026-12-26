# C library: error codes and settings

Crate `capi/` (`ricemath-pressure-capi`; staticlib, cdylib, rlib; `publish = false`). Header: `capi/include/ricemath_pressure.h`, written by `tools/gen_capi.py` (the gate checks it).

Exports: `rm_pressure_settings_{size,align,default,get,set,set_fraction,set_named,apply_yaml,apply_env_text,apply_env_var,yaml,fingerprint,validate,info_count,info}`. Each returns an `int32_t` status; the last argument of a fallible call is an optional `rm_pressure_detail*`. Text arguments are pointer and byte length (no NUL needed).

Codes: 0 OK; 1-3 `Error`; 10-12 `UncertainError`; 20-29 `ConfigErrorKind`; 100 NULL pointer; 101 internal (panic or misaligned block); 102 buffer too small (`needed` is set).

Tests: `capi/tests/capi.rs` (each line of `spec/config_cases.tsv` through C; each NULL pointer), `capi/tests/smoke.c` (C99, built and run by the gate).

Left out: calls of the other modules (they will take the settings block); the structs `rm_pressure_uncertain` and `rm_pressure_budget` are defined and not yet used by an export.
