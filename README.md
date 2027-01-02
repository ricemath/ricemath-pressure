# ricemath-pressure

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Formulas for pressure vessels, thick cylinders and process piping with stated limits and uncertainty.

This library holds the short formulas for vessels and pipes under pressure: thin and thick cylinders, shrink fits, code-type thickness formulas, external pressure, autofrettage, burst, thermal stress, pipe stress and saddle supports.

C users: see [docs/c-api.md](docs/c-api.md) (build, settings block, status codes, batch calls, a checked example).

## Install

```
cargo add ricemath-pressure
```

For a system without the standard library, set the dependency in `Cargo.toml` like this:

```toml
[dependencies]
ricemath-pressure = { version = "0.1.0", default-features = false }
```

The `std` feature adds `std::error::Error` for the error types. The `simd` feature enables opt-in SIMD kernels for batch calls.

There is no release yet: the crate is not on crates.io. Until then, use the source of this repository as a path or git dependency.

See the [worked examples](docs/pages/examples.md) for cylinder and pipe calculations.

## Quick start

This program finds the wall thickness of a cylinder under 2 MPa, with the uncertainty of the result.

```rust
use ricemath_pressure::Measured;
use ricemath_pressure::thickness::cylinder_thickness_hoop_u;

fn main() {
    let pressure = Measured::new(2e6, 1e5).unwrap(); // 2 MPa +/- 0.1 MPa
    let radius = Measured::new(0.5, 1e-3).unwrap(); // 500 mm +/- 1 mm
    let stress = Measured::exact(138e6);
    let efficiency = Measured::exact(0.85);
    let wall = cylinder_thickness_hoop_u(pressure, radius, stress, efficiency).unwrap();
    println!("t = {:.3} mm +/- {:.3} mm", wall.value * 1e3, wall.std_dev * 1e3);
}
```

It prints:

```
t = 8.599 mm +/- 0.434 mm
```

## Functions

See [docs/pages/functions.md](docs/pages/functions.md) for the types and each function, with units and range.
The settings are in [docs/pages/settings.md](docs/pages/settings.md).
For [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md), compare the plain and measured calls.
For common tasks, start with the [calculation guides](docs/guide/index.md).

## Release notes

- Unreleased: formulas for thin and thick cylinders, heads, external pressure, autofrettage, pipe stress and saddle supports, with settings that carry a citation and results with an uncertainty.
- Packages for Python, JavaScript, C, R, Perl, Java, Ada, Fortran, COBOL, MATLAB, C# and Excel, and a Go version, over the same core.
- The full list is in [CHANGELOG.md](CHANGELOG.d/_frame.md).

## Why

Reports and student projects write these formulas again, with the constants typed by hand. Then two results from
"the same" relation can differ, and a reader cannot see why. This library does three things about that:

1. **You can see and change each constant.** A function holds only the form of a formula. Each number that a
   paper measured, fitted or chose is a setting with its citation. You change it as an attribute in your program,
   in a section `pressure:` of a `.yml` file, or with a `RICEMATH_PRESSURE_*` line of a `.env` file.
2. **Each result can have its uncertainty.** Each number is measured (a value and a standard deviation) or
   exact. The simple call uses plain numbers. One more call gives the standard deviation of the result, and for an
   estimate from a fitted relation you get the parts apart: from your inputs, from the coefficients of the
   relation, and the intrinsic scatter.
3. **It is small.** Rust, `no_std`, no memory allocation, one dependency (`libm`). Packages for Python, Perl and other
   languages use the same core, so each language gives the same numbers.

The library also runs on small processors without an operating system (tested build: ARM Cortex-M4F and M7, Rust target `thumbv7em-none-eabihf`).

The library can write its full settings as text, with the citation of each value, and a short fingerprint of
them. You can print the fingerprint in a paper or attach the text, so that a reader can repeat the calculation.

## WebAssembly

The folder `wasm/` builds the library for web pages: `sh wasm/build.sh` writes `wasm/ricemath_pressure.wasm` with the calls as named exports. See `docs/wasm.md`.

## Fortran

The folder `fortran/` holds the module `ricemath_pressure` for Fortran 2018 (gfortran, fpm): the same functions, settings and errors as the other languages. Build the C library with `cargo build -p ricemath-pressure-capi`, then see `fortran/README.md`.

## Java

The folder `java/` is the Java package `com.ricemath.pressure` (Java 22 or later, no dependency). It calls the C library with the Foreign Function and Memory API. See `java/README.md`.

## C#

The folder `csharp/` has the assembly `Ricemath.Pressure` over the C library, with settings and uncertain numbers. See `csharp/README.md`.

## MATLAB and GNU Octave

The folder `matlab/` has the package `ricemath.pressure`: one function for each function of the C library, over one MEX file. It works with arrays, numbers with an uncertainty and the settings. See `matlab/README.md`.

## COBOL

The folder `cobol/` has copybooks and tests for GnuCOBOL: a program calls the C functions with `CALL "rm_pressure_..."`. See `cobol/README.md`.

## Excel

The folder `excel/` gives the functions to Excel (Office.js custom functions, namespace `RICEMATH.PRESSURE`) over the package of `wasm/js/`. A function with the ending `_U` takes standard deviations. See `excel/README.md`.

The folder `excel-xll/` builds an Excel add-in (`.xll`, 64-bit Windows): `sh excel-xll/build.sh`. Each function is `PRESSURE_<FUNCTION>`; see `excel-xll/README.md`.

## Go

The folder `go/` holds a pure Go version of the library (module `github.com/ricemath/ricemath-pressure/go`). It has all functions of the modules `cylinder`, `external`, `limit`, `piping` and `thickness`. See `go/README.md`.

## When not to use this library

These are calculation aids. They do not show that a vessel or a pipe meets a code: the governing edition of the code and a
licensed engineer decide. Do not use these results as the only basis for the safety of people.

## Licence

MIT OR Apache-2.0, at your option; see LICENSE-MIT and LICENSE-APACHE.
Copyright (c) 2026 Kevin J. Rice.

## Ada

The folder `ada/` is the Alire crate `ricemath_pressure` (Ada 2022, written in Ada). It has the functions of the modules `cylinder`, `external`, `thickness`, `limit` and `piping` with plain, `_U` and `_Propagate` forms and the settings calls. See `ada/README.md`.

## Perl

The folder `perl/` is the Perl package `Math::RiceMath::Pressure` (FFI::Platypus over the C library). See `perl/README.md`.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
