<!-- user-page -->
# ricemathpressure

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Pressure vessel and piping formulas for R: thin and thick cylinders, spheres, heads, external pressure,
autofrettage, pipe stress and vessels on two saddles. Each number that a paper chose is a setting with a
citation, and each result can carry a standard deviation. The code is the library `ricemath-pressure` (Rust)
behind a C interface; the R package has no R dependency. All units are SI (Pa, m, N, K).

## Install

From a source checkout, build the C library, then install the package. The two variables tell the compiler
where the header and the library are (nothing is searched):

```sh
cargo build --release -p ricemath-pressure-capi
RM_R_CAPI_INCLUDE=$PWD/capi/include RM_R_CAPI_LIB=$PWD/target/release/libricemath_pressure_capi.a \
  R CMD INSTALL r
```

## A first call

Each function takes vectors and gives a vector. Short vectors are recycled to the longest one.

```r
library(ricemathpressure)

# Wall thickness of a pipe: p 1 MPa, outer diameter 0.1 m, allowable stress 100 MPa.
print(pipe_pressure_thickness(1e6, 0.1, 1e8))
print(pipe_pressure_thickness(c(1e6, 2e6), 0.1, 1e8))
```

A function with several outputs gives a named list of vectors. A choice such as the shape is a name:

```r
m <- thin_wall_membrane_stresses(1e6, 0.5, 0.01, shape = "cylinder", ends = "closed")
print(m$hoop)
```

## The same call with an uncertainty

`std_dev` is a named list or vector: the standard deviation of each number argument that has one. The result
has `value`, `std_dev` and `warning` (`NA` when there is none). `correlation` is the matrix of the numbers.

```r
t <- pipe_pressure_thickness(1e6, 0.1, 1e8, std_dev = c(p = 2e4))
print(t$std_dev > 0)
```

A function without an uncertain form gives the error kind `Unavailable`.

## Errors

An error is a condition of class `ricemath_pressure_error` with the fields `kind`, `argument`, `reason`,
`line` (in config text) and `row` (the element of the vector that failed).

```r
err <- tryCatch(pipe_pressure_thickness(-1, 0.1, 1e8), ricemath_pressure_error = function(e) e)
print(err$kind)
print(err$argument)
```

## Settings

When the package is loaded it reads the file that `RICEMATH_CONFIG` names, then the variables
`RICEMATH_PRESSURE_*`, and no other file. The text goes to the parser of the C library. A settings object is a
value: each change gives a new object.

```r
s <- settings_set(settings(builtin = TRUE), "constants.speed_of_light", 3e8, std_dev = 10)
print(settings_get(s, "constants.speed_of_light"))
cat(settings_yaml(s))
print(describe_settings(s)$source)
```

`settings()` gives the default settings of the session, `set_default_settings(s)` changes them,
`settings_from_file(path)` and `settings_from_env(environ)` read config text, and `describe_settings(s)` gives
the value, unit, citation and source of each key. The argument `settings =` of a function takes a settings
object; no formula reads a setting yet.

## Functions

<!-- functions:start -->
| Function | Units |
|---|---|
| `thin_wall_membrane_stresses` | p Pa; r, t m; stresses Pa |
| `thin_wall_required_thickness` | p, s Pa; r, t m |
| `lame_radial_stress` | p Pa; radii m; result Pa |
| `lame_hoop_stress` | p Pa; radii m; result Pa |
| `thick_cylinder_axial_stress` | p Pa; radii m; result Pa |
| `lame_radial_displacement` | p, E Pa; radii m; u m |
| `thick_cylinder_bore_check` | p, Sy Pa; radii m; stresses Pa; n no unit |
| `thick_sphere_stresses` | p Pa; radii m; result Pa |
| `compound_cylinder_interface_pressure` | delta, radii m; E, p Pa |
| `compound_cylinder_stresses` | delta, radii m; E, p, stresses Pa |
| `cylinder_thickness_hoop` | p, s Pa; r, t m |
| `cylinder_pressure_hoop` | t, r m; s, P Pa |
| `cylinder_thickness_axial` | p, s Pa; r, t m |
| `cylinder_pressure_axial` | t, r m; s, P Pa |
| `sphere_thickness` | p, s Pa; r, t m |
| `sphere_pressure` | t, r m; s, P Pa |
| `ellipsoidal_head_stresses` | p Pa; a, b, t m; result Pa |
| `ellipsoidal_head_thickness` | p, s Pa; a, b, t m |
| `ellipsoidal_head_pressure` | t, a, b m; s, P Pa |
| `conical_shell_stresses` | p Pa; r, t m; alpha rad |
| `conical_shell_thickness` | p, s Pa; r, t m; alpha rad |
| `conical_shell_pressure` | t, r m; s, P Pa; alpha rad |
| `flat_circular_cover_thickness` | p, s Pa; a, t m |
| `flat_circular_cover_pressure` | t, a m; s, P Pa |
| `opening_area_balance` | lengths m; areas m^2 |
| `flange_bolt_loads` | g, b m; stresses, p Pa; loads N; area m^2 |
| `external_collapse_long` | E Pa; t, D m (D to the neutral axis); result Pa |
| `external_collapse_finite` | E Pa; t, D, L m; result Pa |
| `external_collapse` | E Pa; lengths m; result Pa and CollapseMode |
| `external_strain_factor` | lengths m; result has no unit |
| `largest_unsupported_length` | p, E Pa; lengths m; result m or AnyLength |
| `autofrettage_pressure` | radii m; Sy, p Pa |
| `autofrettage_residual_stresses` | radii m; stresses Pa |
| `full_yield_pressure` | radii m; Sy, p Pa |
| `thick_cylinder_thermal_stress` | E Pa; alpha 1/K; dT K; radii m; stresses Pa |
| `pipe_pressure_thickness` | p, s Pa; d_o, t m |
| `pipe_pressure_thickness_simple` | p, s Pa; d_o, t m |
| `pipe_pressure_from_thickness` | p, s Pa; d_o, t m |
| `pipe_thickness_with_allowances` | m |
| `pipe_order_thickness` | m; tol no unit |
| `pipe_bending_stress` | moments N m; z m^3; stress Pa |
| `pipe_torsion_stress` | N m; m^3; Pa |
| `pipe_displacement_stress` | Pa |
| `pipe_sustained_stress` | p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3 |
| `pipe_sustained_check` | Pa; ratio no unit |
| `saddle_bending_moments` | q N; lengths m; moments N m |
| `saddle_longitudinal_stress` | N m; m; Pa |
| `saddle_shear_stress` | N; m; Pa |
<!-- functions:end -->

## Release notes

- 0.1.0: first version. All functions of the C library with vector input, the forms with `std_dev` and the settings. No release on CRAN yet.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
