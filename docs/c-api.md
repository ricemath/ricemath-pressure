# C API

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#vb)

The crate `ricemath-pressure-capi` (folder `capi/`) is the C library of `ricemath-pressure`. The header is
`capi/include/ricemath_pressure.h`; it is written by `tools/gen_capi.py` from the Rust exports, so it does not
differ from the code. Each name starts with `rm_pressure_`. Each call returns an `int32_t` status; 0 is success.

## Build and link

```sh
cargo build --release -p ricemath-pressure-capi
cc -std=c99 -Icapi/include my.c target/release/libricemath_pressure_capi.a -lpthread -ldl -lm -o my
```

The build also gives a shared library (`libricemath_pressure_capi.so`). The feature `simd` of the root crate
can be switched on with `cargo build -p ricemath-pressure-capi --features simd`; the results have the same
bits as without it.

A program finds the shared library by its name, `libricemath_pressure_capi.so` on Linux and `@rpath/libricemath_pressure_capi.dylib` on macOS, so it does not need the build folder: install the library in a standard folder, or link with an rpath that points to its `lib/` folder.

## The settings block

The constants of the calculation are in a settings block that the caller owns. Get its size and alignment
with `rm_pressure_settings_size` and `rm_pressure_settings_align`, reserve that memory, then call
`rm_pressure_settings_default`. Change it with `rm_pressure_settings_set`, `rm_pressure_settings_apply_yaml`
(a `.yml` text, pointer and length, not NUL-terminated) or `rm_pressure_settings_apply_env_text`. Read it with
`rm_pressure_settings_get`, `rm_pressure_settings_yaml` and `rm_pressure_settings_fingerprint`. A `.yml` text:

```yaml
pressure:
  constants:
    speed_of_light: 3e8
```

A block has no global state: each thread can have its own block, and the calls keep no thread-local state.
Calls that do not use a setting (all the functions of the modules `cylinder`, `thickness`, `external`, `limit`
and `piping`) take no block.

## How to read a status

Each call returns a status and, when you give a `rm_pressure_detail *`, fills it: `kind` (the status),
`argument` (the name of the input, NUL-terminated), `reason` (words) and, for config text, `line`, `start` and
`end`. After an error the outputs are unchanged. The codes: `RM_PRESSURE_ERR_OUT_OF_RANGE` (1),
`RM_PRESSURE_ERR_NOT_FINITE` (2), `RM_PRESSURE_ERR_BAD_SETTING` (3), the uncertainty codes 10 to 12, the config
codes `RM_PRESSURE_CFG_*` (20 to 29), `RM_PRESSURE_ERR_NULL_POINTER` (100), `RM_PRESSURE_ERR_INTERNAL` (101) and
`RM_PRESSURE_ERR_BUFFER_TOO_SMALL` (102). A text export with a too small buffer sets `needed`.

## Plain calls and calls with uncertainty

`rm_pressure_<function>` takes the inputs of the Rust function in the same order, in SI units (Pa, m, N, N m),
then `out` and `detail`. `rm_pressure_<function>_u` takes `rm_pressure_measured` inputs (value and standard
deviation). `rm_pressure_<function>_propagate` takes values, standard deviations and an optional correlation
matrix. The functions are listed in `docs/pages/functions.md`; the exact C signature of each is in the header.

## Batch calls

Arrays of a catalogue are the usual input. `rm_pressure_<function>_batch(in_1, ..., in_k, n, out, bad_index,
detail)` takes one `const double *` for each input, one length `n`, and a result buffer `out` of `n` doubles.
Element `i` of `out` has the same bits as the plain call with element `i` of each input. A NULL pointer is
allowed only when `n` is 0.

Statuses:

- 0: all elements are valid.
- `RM_PRESSURE_ERR_NULL_POINTER`: a pointer is NULL and `n > 0`. Nothing is written; `out` is unchanged.
- `RM_PRESSURE_ERR_LENGTH_MISMATCH` (13): a slice length differs from the result length. With one length
  `n` for all slices, the C calls cannot give it; the code is kept for the typed error of the Rust call.
- The status of the first invalid element (for example `RM_PRESSURE_ERR_OUT_OF_RANGE`): the result of that
  element is NaN, the other results are written, `*bad_index` (when not NULL) is its index, and `detail`
  names the input.

| Function | Inputs (units) | Result |
|---|---|---|
| `rm_pressure_pipe_pressure_thickness_batch` | `p` Pa, `d_o` m, `s` Pa | wall thickness, m |
| `rm_pressure_pipe_pressure_thickness_simple_batch` | `p` Pa, `d_o` m, `s` Pa | wall thickness, m |
| `rm_pressure_pipe_bending_stress_batch` | `m_in`, `m_out` N m, `i_in`, `i_out` factors, `z` m^3 | stress, Pa |
| `rm_pressure_pipe_displacement_stress_batch` | `s_a`, `s_b`, `s_t` Pa | stress range, Pa |
| `rm_pressure_saddle_shear_stress_batch` | `v` N, `r` m, `t` m | shear stress, Pa |
| `rm_pressure_saddle_longitudinal_stress_batch` | `m` N m, `r` m, `t` m, `k1` factor | stress, Pa |
| `rm_pressure_cylinder_thickness_hoop_batch` | `p` Pa, `r` m, `s` Pa, `e` joint factor | thickness, m |
| `rm_pressure_cylinder_pressure_hoop_batch` | `t` m, `r` m, `s` Pa, `e` joint factor | pressure, Pa |

The Rust functions are the reference (`ricemath_pressure::batch`).

## Example

`capi/examples/batch.c` is a complete program: it makes a settings block, applies a `.yml` text, runs a batch
call, compares it with the single calls, and shows an invalid element and a NULL input.

```c
/* Complete example: settings block with a .yml text, a batch call, a status. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ricemath_pressure.h"

#define N 5

int main(void)
{
    rm_pressure_detail d;
    size_t size = 0, align = 0, applied = 0, bad = 0;
    uint64_t fp = 0;
    const char *yml = "pressure:\n  constants:\n    speed_of_light: 3e8\n";

    if (rm_pressure_settings_size(&size) != 0 || rm_pressure_settings_align(&align) != 0) {
        return 1;
    }
    void *raw = malloc(size + align);
    if (raw == NULL) {
        return 1;
    }
    void *block = (void *)(((uintptr_t)raw + align - 1) / align * align);
    int32_t st = rm_pressure_settings_default(block, size, &d);
    if (st == 0) {
        st = rm_pressure_settings_apply_yaml(block, yml, strlen(yml), &applied, &d);
    }
    if (st == 0) {
        st = rm_pressure_settings_fingerprint(block, &fp, &d);
    }
    printf("settings status: %d\n", (int)st);
    if (st != 0) {
        printf("error: %s (%s)\n", d.reason, d.argument);
        free(raw);
        return 1;
    }

    /* Arrays of a catalogue: one pointer for each input, one length, a result buffer. */
    double p[N], d_o[N], s[N], t[N], one;
    for (int i = 0; i < N; i++) {
        p[i] = 1.0e6 + 5.0e5 * i; /* Pa */
        d_o[i] = 0.2 + 0.05 * i;  /* m */
        s[i] = 1.4e8;             /* Pa */
    }
    st = rm_pressure_pipe_pressure_thickness_batch(p, d_o, s, N, t, &bad, &d);
    printf("batch status: %d\n", (int)st);
    int same = 1;
    for (int i = 0; i < N; i++) {
        if (rm_pressure_pipe_pressure_thickness(p[i], d_o[i], s[i], &one, &d) != 0 ||
            memcmp(&one, &t[i], sizeof one) != 0) {
            same = 0;
        }
    }
    printf("batch equals single calls: %s\n", same ? "yes" : "no");

    /* One bad element: its result is NaN, the status is its error, bad is its index. */
    d_o[2] = -1.0;
    st = rm_pressure_pipe_pressure_thickness_batch(p, d_o, s, N, t, &bad, &d);
    printf("bad batch status: %d, kind %d, first bad element: %zu, argument: %s\n", (int)st,
           (int)d.kind, bad, d.argument);
    printf("result of the bad element is NaN: %s\n", t[2] != t[2] ? "yes" : "no");

    /* A NULL input with a length above 0 gives a status and leaves the buffer unchanged. */
    st = rm_pressure_pipe_pressure_thickness_batch(p, NULL, s, N, t, NULL, &d);
    printf("NULL input status: %d (null pointer is %d)\n", (int)st, RM_PRESSURE_ERR_NULL_POINTER);
    free(raw);
    return 0;
}
```

Output:

```text
settings status: 0
batch status: 0
batch equals single calls: yes
bad batch status: 1, kind 1, first bad element: 2, argument: d_o
result of the bad element is NaN: yes
NULL input status: 100 (null pointer is 100)
```

## MATLAB and GNU Octave

The folder `matlab/` calls this API from one MEX file (`matlab/src/ricemath_pressure_mex.c`). `tools/gen_matlab.py` reads the header and writes the table of calls and one `.m` file for each function; the settings calls use the same C parser as the other languages. See `matlab/README.md`.

## Prebuilt archives

A tag `v*` starts `.github/workflows/c-release.yml`, which builds one archive for each platform. Unpack it,
for example `tar -xzf ricemath-pressure-capi-<version>-x86_64-unknown-linux-gnu.tar.gz`. It holds `include/`
(with `ricemath_pressure.h`) and `lib/`. Compile with `-I <dir>/include` and link with
`<dir>/lib/libricemath_pressure_capi.a -lm -ldl -lpthread` (Linux; macOS needs `-lm` only). On Windows link
`ricemath_pressure_capi.dll.lib` and keep the DLL next to the program.

## Fortran

The folder `fortran/` binds this header with `iso_c_binding`. A function with a `_u` or `_propagate` form in the header has the same forms in Fortran. See `fortran/README.md`.

## Java

The folder `java/` binds this C library with the Foreign Function and Memory API of Java 22 or later.

## C#

The assembly `Ricemath.Pressure` (`csharp/`) calls this C library with `LibraryImport`.

## Excel (Office.js)

The folder `excel/` is a language binding of this header (Office.js custom functions, namespace `RICEMATH.PRESSURE`). A name `rm_pressure_<name>` is `RICEMATH.PRESSURE.<NAME>`; the forms `_u` and `_propagate` are `<NAME>_U`.

COBOL: `cobol/` calls these functions with `CALL "rm_pressure_..."`. COBOL cannot pass a struct by value, so `tools/gen_cobol.py` writes a C wrapper `rmc_<name>_u` for each `_u` function (`cobol/generated/rm_cobol_u.c`).

## Ada

The folder `ada/` is not a binding: it is written in Ada from the formulas.

## Perl

The folder `perl/` binds this header with FFI::Platypus.

## Excel add-in

The folder `excel-xll/` uses this header. The plain call and the `_u` call of each function are in the add-in; the `settings_` calls are used by the `PRESSURE_SETTINGS_*` functions; the `_propagate` and `_batch` calls are not yet.

## Release notes

- 0.1.0: first version. All functions of the header, the settings block, the status codes and the batch calls.

## Technical notes

### Example check

The example is `capi/examples/batch.c`.

`tools/gate.sh`
builds it and compares its output with `capi/examples/batch.expected`.

### Threads

The test `four_threads_with_own_settings_get_the_single_thread_result` (`capi/tests/batch.rs`) runs 4 threads;
each has its own settings block and gets the result of the single thread.

### Fortran

`tools/gen_fortran.py` reads the header and writes `fortran/src/ricemath_pressure.f90`; the gate fails when a committed file differs.

### Java

`tools/gen_java.py` reads `capi/include/ricemath_pressure.h` and writes `java/generated/`; the gate fails when a committed file differs. `java/test/` has a coverage test that reads the same header.

### C#

`tools/gen_csharp.py` reads the header and writes `csharp/generated/`; `csharp/tests` has a test that reads the header and fails when a function has no C# method.

### Excel (Office.js)

`tools/gen_excel.py` reads this header and writes `excel/generated/`; a test fails when a function of the header has no Excel function.

### Ada

It reads this header only in its test: `ada/tests/src/pressure_tests.adb` reads the header, fails when it finds no function name, and lists the functions that the Ada library does not have yet.

### Perl

`tools/gen_perl.py` reads the header and writes `perl/lib/Math/RiceMath/Pressure/Functions.pm`; the test `perl/t/00-coverage.t` reads the header and checks that each function has a Perl wrapper.

### Excel add-in

`tools/gen_excel_xll.py` reads `capi/include/ricemath_pressure.h` and writes the list of functions (`excel-xll/src/udf_list.h`, `udf_u_list.h`) and the call code (`excel-xll/generated/`).

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
