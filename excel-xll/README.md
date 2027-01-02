<!-- user-page -->
# RiceMath Pressure for Excel

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Pressure vessel and piping formulas as Excel functions: thin and thick cylinders, spheres, heads, external
pressure, autofrettage, pipe stress and vessels on two saddles. Each function name starts with `PRESSURE_`.
Each function has a second form, with the ending `_U`, that takes a standard deviation for each number. The
code is the library `ricemath-pressure` behind a C interface. The add-in is a 64-bit `.xll` file for Windows.
All units are SI (Pa, m, N, K). Angles are in radians.

## Install

You need the source folder of the library, Rust with the target `x86_64-pc-windows-gnu`, and the MinGW-w64
cross compiler (`x86_64-w64-mingw32-gcc`).

1. In the source folder, run `sh excel-xll/build.sh`.
2. The file `target/excel-xll/ricemath_pressure.xll` is the add-in.
3. In Excel, open File, Options, Add-ins, Manage Excel Add-ins, Go, Browse, and choose that file.

The functions are then in the category `RiceMath Pressure`.

## Example

Hoop stress of a thick cylinder at the inner wall. Inner pressure 50 MPa, outer pressure 0, inner radius 0.05 m,
outer radius 0.1 m, radius 0.05 m:

```
=PRESSURE_LAME_HOOP_STRESS(50000000, 0, 0.05, 0.1, 0.05)
```

The cell shows the stress in Pa:

```
83333333.333
```

## Errors

A bad input gives an Excel error and never a wrong number.

| Error | Meaning |
|---|---|
| `#NUM!` | a number is outside the range of the formula, or it is not finite |
| `#VALUE!` | an argument is not a number, an option number is not an integer, a number is missing, or the count of arguments is wrong |

An error value in an argument is given back as it is.

## Options

A function that has an option (for example the end condition) takes the number of the option as an integer.
For the end condition `ends`: 0 is open, 1 is closed, 2 is plane strain. For `shape`: 0 is a cylinder, 1 is a
sphere. Each other option has its numbers in `capi/include/ricemath_pressure.h` (the lines `#define RM_PRESSURE_...`).

## Functions with several results

A function with several results fills one row of cells. Select the cells and enter the formula as an array
formula, or use a dynamic-array version of Excel. The order of the results is the order in the table below.

## Batch calls

The eight functions with the ending `_BATCH` take the same arguments as their scalar forms, in the same
order, with one equal-shaped range for each argument. A scalar is a one-cell range; scalars do not
broadcast over larger ranges. Each result fills an array with the input shape. Enter the formula as an
array formula or use dynamic-array Excel. A bad input rejects the whole result: `#NUM!` for a number
outside its range, `#VALUE!` for mismatched shapes or non-numeric cells. An input cell error is preserved.

## Uncertainty

The form with the ending `_U` takes two arguments for each number: the value and its standard deviation. A
standard deviation of 0 means an exact number. The inputs are not correlated. The result has the value and
its standard deviation, one pair for each result.

```
=PRESSURE_LAME_HOOP_STRESS_U(50000000, 1000000, 0, 0, 0.05, 0, 0.1, 0, 0.05, 0)
```

The cells show the value and the standard deviation, in Pa:

```
83333333.333 1666666.667
```

## Settings

The settings of the library are the constants of the papers, each with its standard deviation and citation. The
add-in keeps one set of default settings for the Excel session. The calculation functions of this version use
no setting, so a function has no settings argument; the settings functions below read and write the default
set with the same parser as the C library. The keys are in `docs/pages/settings.md`.

| Function | Gives |
|---|---|
| `PRESSURE_SETTINGS_DEFAULT()` | sets the default settings back to the library defaults; gives 0 |
| `PRESSURE_SETTINGS_SET(key, value, std_dev)` | sets one number; `std_dev` may be left empty (0); gives 1. For a key `name_sd` the value is the standard deviation |
| `PRESSURE_SETTINGS_SET_FRACTION(key, num, den)` | sets an exact fraction with zero standard deviation; integer numerator and positive denominator through 2^53; gives 1 |
| `PRESSURE_SETTINGS_SET_NAMED(key, set_key)` | selects a named set such as `constants`, `codata2022`; gives 1 |
| `PRESSURE_SETTINGS_VALIDATE()` | validates the session settings; gives 1 |
| `PRESSURE_SETTINGS_FINGERPRINT()` | the full 64-bit fingerprint as 16 lowercase hexadecimal characters |
| `PRESSURE_SETTINGS_GET(key)` | one row: the value and the standard deviation |
| `PRESSURE_SETTINGS_YAML_APPLY(text)` | applies the text of a `.yml` file; gives the number of lines applied |
| `PRESSURE_SETTINGS_ENV_APPLY(text)` | applies the text of a `.env` file; gives the number of lines applied |
| `PRESSURE_SETTINGS_FROM_FILE(path)` | reads a file and applies it (a name that ends in `.env` is read as `.env` text, other files as YAML) |
| `PRESSURE_SETTINGS_FROM_ENV()` | applies the variables `RICEMATH_PRESSURE_*` of the Excel process; gives the number applied |
| `PRESSURE_SETTINGS_YAML()` | the default settings as YAML text, with the citation of each value |
| `PRESSURE_SETTINGS_DESCRIBE()` | one row for each key: key, value, standard deviation, unit, citation, locator, text |

A bad key, a bad number or a bad text gives `#VALUE!` and the settings stay as they were. A file that cannot be
read gives `#VALUE!`. Text results are cut at 32767 characters, the limit of an Excel cell.

## Functions

Each argument is a number in SI units. Each result is a number in SI units. The text is from `docs/pages/functions.md`.

<!-- functions:begin -->
| Function | Gives |
|---|---|
| `PRESSURE_THIN_WALL_MEMBRANE_STRESSES(p, r, t, shape, ends)` | hoop, axial and mean radial stress of a thin wall |
| `PRESSURE_THIN_WALL_REQUIRED_THICKNESS(p, r, sigma_allow, joint_efficiency, shape)` | `p r / (eff s)` or `p r / (2 eff s)` |
| `PRESSURE_LAME_RADIAL_STRESS(p_i, p_o, r_i, r_o, r)`, `PRESSURE_LAME_HOOP_STRESS(...)` | Lame stresses of a thick cylinder at radius `r` |
| `PRESSURE_THICK_CYLINDER_AXIAL_STRESS(p_i, p_o, r_i, r_o, nu, ends)` | axial stress for each end condition |
| `PRESSURE_LAME_RADIAL_DISPLACEMENT(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends)` | radial movement `u` in m |
| `PRESSURE_THICK_CYLINDER_BORE_CHECK(p_i, p_o, r_i, r_o, nu, sy, ends)` | stresses at the bore, von Mises, Tresca and `n = Sy / von Mises` |
| `PRESSURE_THICK_SPHERE_STRESSES(p_i, p_o, r_i, r_o, r)` | radial and hoop stress of a thick sphere |
| `PRESSURE_COMPOUND_CYLINDER_INTERFACE_PRESSURE(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer)` | contact pressure of a shrink fit (open ends) |
| `PRESSURE_COMPOUND_CYLINDER_STRESSES(delta, p_i, p_o, r_i, r_c, r_o, ...materials..., r)` | fit stress plus the stress of `p_i` and `p_o`; one material when a pressure is not 0 |
| `PRESSURE_CYLINDER_THICKNESS_HOOP(p, r, s, e)`, `PRESSURE_CYLINDER_PRESSURE_HOOP(t, r, s, e)` | thickness in m with the Lame hoop stress at the bore equal to `s e`; and the inverse |
| `PRESSURE_CYLINDER_THICKNESS_AXIAL(p, r, s, e)`, `PRESSURE_CYLINDER_PRESSURE_AXIAL(t, r, s, e)` | the same for the axial stress of a closed-end cylinder |
| `PRESSURE_SPHERE_THICKNESS(p, r, s, e)`, `PRESSURE_SPHERE_PRESSURE(t, r, s, e)` | the same for a sphere or hemispherical head |
| `PRESSURE_ELLIPSOIDAL_HEAD_STRESSES(p, a, b, t)` | crown, equator meridian and equator hoop stress in Pa (membrane theory, no bending at the joint) |
| `PRESSURE_ELLIPSOIDAL_HEAD_THICKNESS(p, a, b, s, e)`, `PRESSURE_ELLIPSOIDAL_HEAD_PRESSURE(t, a, b, s, e)` | thickness or pressure for a limit on the largest of these stresses in size |
| `PRESSURE_CONICAL_SHELL_STRESSES(p, r, t, alpha)`, `PRESSURE_CONICAL_SHELL_THICKNESS(p, r, s, e, alpha)`, `PRESSURE_CONICAL_SHELL_PRESSURE(t, r, s, e, alpha)` | cone stresses (hoop and meridian), thickness and pressure; `alpha` in rad |
| `PRESSURE_FLAT_CIRCULAR_COVER_THICKNESS(p, a, s, e, nu, edge)`, `PRESSURE_FLAT_CIRCULAR_COVER_PRESSURE(t, a, s, e, nu, edge)` | thin plate cover, `CoverEdge::Clamped` or `CoverEdge::FreeTurning` |
| `PRESSURE_OPENING_AREA_BALANCE(d, t_r, t, width, t_n, t_rn, height, extra)` | removed, shell, nozzle, extra and spare areas in m^2 and the difference |
| `PRESSURE_FLANGE_BOLT_LOADS(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress)` | operating, seating and governing load in N and the bolt area in m^2 |
| `PRESSURE_EXTERNAL_COLLAPSE_LONG(e, nu, t, d)` | `2 E/(1 - nu^2) (t/D)^3` in Pa |
| `PRESSURE_EXTERNAL_COLLAPSE_FINITE(e, nu, t, d, length)` | formula [9] of report 385 (Windenburg and Trilling 1934) in Pa |
| `PRESSURE_EXTERNAL_COLLAPSE(e, nu, t, d, length)` | the larger of the two, and `CollapseMode` (`LongTube` or `FiniteLength`) |
| `PRESSURE_EXTERNAL_STRAIN_FACTOR(nu, d, t, length)` | `p_cr D/(2 t E)`, derived; it is not a value of a code chart |
| `PRESSURE_LARGEST_UNSUPPORTED_LENGTH(p, e, nu, t, d, design_factor)` | `LengthLimit::Length(m)` or `AnyLength`; plain call only |
| `PRESSURE_AUTOFRETTAGE_PRESSURE(r_i, r_o, c, sy, criterion)` | pressure that brings the plastic zone to radius `c` |
| `PRESSURE_AUTOFRETTAGE_RESIDUAL_STRESSES(r_i, r_o, c, sy, criterion, r)` | residual radial and hoop stress; `bore_reyields` flag |
| `PRESSURE_FULL_YIELD_PRESSURE(r_i, r_o, sy, criterion)` | `2 k Sy ln(r_o/r_i)`; it is **not** a burst pressure |
| `PRESSURE_THICK_CYLINDER_THERMAL_STRESS(e, alpha, nu, r_i, r_o, dt, r)` | radial, hoop and axial stress |
| `PRESSURE_PIPE_PRESSURE_THICKNESS(p, d_o, s)` | wall `d_o/2 (1 - sqrt((s-p)/(s+p)))` from the Lame hoop stress at the bore |
| `PRESSURE_PIPE_PRESSURE_THICKNESS_SIMPLE(p, d_o, s)` | `p d_o / (2 s)`; too large by about `p/(2 s)` (relative) |
| `PRESSURE_PIPE_PRESSURE_FROM_THICKNESS(t, d_o, s)` | the pressure of a wall |
| `PRESSURE_PIPE_THICKNESS_WITH_ALLOWANCES(t, c)` | `t + c` |
| `PRESSURE_PIPE_ORDER_THICKNESS(t_m, tol)` | `t_m / (1 - tol)`, the thickness to order for a mill tolerance |
| `PRESSURE_PIPE_BENDING_STRESS(m_in, m_out, i_in, i_out, z)` | `sqrt((i_in m_in)^2 + (i_out m_out)^2) / z` |
| `PRESSURE_PIPE_TORSION_STRESS(m_t, z)` | `M_t / (2 Z)` |
| `PRESSURE_PIPE_DISPLACEMENT_STRESS(s_a, s_b, s_t)` | `sqrt((abs(s_a) + s_b)^2 + 4 s_t^2)` |
| `PRESSURE_PIPE_SUSTAINED_STRESS(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)` | axial stress with the pressure force, then the same combination |
| `PRESSURE_PIPE_SUSTAINED_CHECK(s_l, s_h)` | `SustainedCheck { ratio, margin }` |
| `PRESSURE_SADDLE_BENDING_MOMENTS(q, l, r, h, a)` | `SaddleMoments { midspan, saddle }` in N m |
| `PRESSURE_SADDLE_LONGITUDINAL_STRESS(m, r, t, k1)` | `M / (K1 pi R^2 t)`; `k1` is an argument |
| `PRESSURE_SADDLE_SHEAR_STRESS(v, r, t)` | `V / (pi R t)` |
| `PRESSURE_PIPE_PRESSURE_THICKNESS_BATCH(p, d_o, s, out)` | `pipe_pressure_thickness` |
| `PRESSURE_PIPE_PRESSURE_THICKNESS_SIMPLE_BATCH(p, d_o, s, out)` | `pipe_pressure_thickness_simple` |
| `PRESSURE_PIPE_BENDING_STRESS_BATCH(m_in, m_out, i_in, i_out, z, out)` | `pipe_bending_stress` |
| `PRESSURE_PIPE_DISPLACEMENT_STRESS_BATCH(s_a, s_b, s_t, out)` | `pipe_displacement_stress` |
| `PRESSURE_SADDLE_SHEAR_STRESS_BATCH(v, r, t, out)` | `saddle_shear_stress` |
| `PRESSURE_SADDLE_LONGITUDINAL_STRESS_BATCH(m, r, t, k1, out)` | `saddle_longitudinal_stress` |
| `PRESSURE_CYLINDER_THICKNESS_HOOP_BATCH(p, r, s, e, out)` | `cylinder_thickness_hoop` |
| `PRESSURE_CYLINDER_PRESSURE_HOOP_BATCH(t, r, s, e, out)` | `cylinder_pressure_hoop` |
| `PRESSURE_CYLINDER_PRESSURE_HOOP_BATCH(t, r, s, e)` | equal-shaped ranges; one result for each cell, with the units of `cylinder_pressure_hoop` |
| `PRESSURE_CYLINDER_THICKNESS_HOOP_BATCH(p, r, s, e)` | equal-shaped ranges; one result for each cell, with the units of `cylinder_thickness_hoop` |
| `PRESSURE_PIPE_BENDING_STRESS_BATCH(m_in, m_out, i_in, i_out, z)` | equal-shaped ranges; one result for each cell, with the units of `pipe_bending_stress` |
| `PRESSURE_PIPE_DISPLACEMENT_STRESS_BATCH(s_a, s_b, s_t)` | equal-shaped ranges; one result for each cell, with the units of `pipe_displacement_stress` |
| `PRESSURE_PIPE_PRESSURE_THICKNESS_BATCH(p, d_o, s)` | equal-shaped ranges; one result for each cell, with the units of `pipe_pressure_thickness` |
| `PRESSURE_PIPE_PRESSURE_THICKNESS_SIMPLE_BATCH(p, d_o, s)` | equal-shaped ranges; one result for each cell, with the units of `pipe_pressure_thickness_simple` |
| `PRESSURE_SADDLE_LONGITUDINAL_STRESS_BATCH(m, r, t, k1)` | equal-shaped ranges; one result for each cell, with the units of `saddle_longitudinal_stress` |
| `PRESSURE_SADDLE_SHEAR_STRESS_BATCH(v, r, t)` | equal-shaped ranges; one result for each cell, with the units of `saddle_shear_stress` |
<!-- functions:end -->

## Release notes

Version 0.1.0: the first form of the add-in. It has the plain function of each module, the `_U` form of each
function that has one in the C library, and the settings functions. Not yet in this add-in: the forms with a
correlation matrix (`_propagate`), and option names as text (use the option numbers).

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
