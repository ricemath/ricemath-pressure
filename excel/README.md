<!-- user-page -->
# RICEMATH PRESSURE for Excel

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

This package gives Excel the formulas of the ricemath pressure library: thin and thick cylinders, spheres,
heads, covers, openings, collapse under outer pressure, autofrettage, and pipe and saddle checks. Each
function is in the namespace `RICEMATH.PRESSURE`. All units are SI: m, Pa, kg, s, N, K. Angles are in radians.

## Install

You need Node.js, the source folder of this library, and Excel with custom functions (Office.js).

1. In the source folder, build the module: `sh wasm/build.sh`.
2. Check the package: `node --test excel/test/excel.test.ts`.
3. In Excel, sideload the file `excel/generated/manifest.xml` and serve `excel/generated/functions.json` and the code of `excel/src/` from the address that the manifest names.
4. Call `init` of `excel/src/index.ts` with the bytes of `wasm/ricemath_pressure.wasm` once, before the first function call.

## Example

Hoop stress of a thick cylinder: inner radius 0.05 m, outer radius 0.1 m, inner pressure 50 MPa, no outer pressure, at the bore.

```excel
=RICEMATH.PRESSURE.LAME_HOOP_STRESS(50000000, 0, 0.05, 0.1, 0.05)
```

```text
# output
83333333.33333333
```

## Ranges

Give a range for an input and the function gives an array. A single cell is repeated for each cell of the range. Two ranges must have the same size. A function with more than one result gives one row for each call.

## Errors

An error shows `#VALUE!` or `#NUM!`. The message names the argument. `#VALUE!` means that the argument is of the wrong kind (text for a number, a missing argument, a range of the wrong size, an unknown name). `#NUM!` means that the number is not allowed (not finite, or outside the range of the formula, for example an outer radius that is smaller than the inner radius).

## Uncertainty

A function with the ending `_U` takes the same inputs, then one standard deviation for each number input (in the same order), then an optional correlation matrix of the number inputs. It gives value, std_dev and note in one row. The note is empty, `nearLimit` or `outsideCalibration` with the name of the input. A function with more than one result gives one row for each result. Without a correlation matrix the inputs are independent.

```excel
=RICEMATH.PRESSURE.LAME_HOOP_STRESS_U(50000000, 0, 0.05, 0.1, 0.05, 1000000, 0, 0, 0, 0)
```

```text
# output
83333333.33333333	1666666.6666666667	
```

## Settings

A setting is a constant of a paper. The library holds one set of default settings for the workbook. No function of this version reads a setting; the functions below are for the settings of later versions and for checking a settings text.

| Function | Use |
|---|---|
| `SETTINGS_RESET()` | go back to the default; gives the fingerprint |
| `SETTINGS_FROM_YAML(text)` | apply the text of a `.yml` settings file (Excel cannot read a file: put the text in a cell) |
| `SETTINGS_FROM_ENV(text)` | apply the lines `RICEMATH_PRESSURE_*=value` of a `.env` text |
| `SETTINGS_SET(key, value, [std_dev])` | set one setting |
| `SETTINGS_GET(key)` | value and standard deviation of one setting |
| `SETTINGS_VALIDATE()` | check the default settings; gives TRUE or an error that names the setting |
| `SETTINGS_YAML()` | the settings as text |
| `SETTINGS_DESCRIBE()` | key, unit, citation, locator and text of each setting |

## Functions

Each function also has the `_U` form shown in its row. The words are those of `docs/pages/functions.md`.

<!-- functions:start -->
| Excel function | Inputs | Result |
|---|---|---|
| `RICEMATH.PRESSURE.AUTOFRETTAGE_PRESSURE` | r_i, r_o, c, sy, criterion | one number. pressure that brings the plastic zone to radius `c`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.AUTOFRETTAGE_RESIDUAL_STRESSES` | r_i, r_o, c, sy, criterion, r | a row: radial, hoop, boreReyields. residual radial and hoop stress; `bore_reyields` flag. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.COMPOUND_CYLINDER_INTERFACE_PRESSURE` | delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer | one number. contact pressure of a shrink fit (open ends). `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.COMPOUND_CYLINDER_STRESSES` | delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r | a row: radial, hoop. fit stress plus the stress of `p_i` and `p_o`; one material when a pressure is not 0. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.CONICAL_SHELL_PRESSURE` | t, r, s, e, alpha | one number. cone stresses (hoop and meridian), thickness and pressure; `alpha` in rad. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.CONICAL_SHELL_STRESSES` | p, r, t, alpha | a row: hoop, meridian. cone stresses (hoop and meridian), thickness and pressure; `alpha` in rad. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.CONICAL_SHELL_THICKNESS` | p, r, s, e, alpha | one number. cone stresses (hoop and meridian), thickness and pressure; `alpha` in rad. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.CYLINDER_PRESSURE_AXIAL` | t, r, s, e | one number. the same for the axial stress of a closed-end cylinder. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.CYLINDER_PRESSURE_HOOP` | t, r, s, e | one number. thickness in m with the Lame hoop stress at the bore equal to `s e`; and the inverse. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.CYLINDER_THICKNESS_AXIAL` | p, r, s, e | one number. the same for the axial stress of a closed-end cylinder. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.CYLINDER_THICKNESS_HOOP` | p, r, s, e | one number. thickness in m with the Lame hoop stress at the bore equal to `s e`; and the inverse. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.ELLIPSOIDAL_HEAD_PRESSURE` | t, a, b, s, e | one number. thickness or pressure for a limit on the largest of these stresses in size. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.ELLIPSOIDAL_HEAD_STRESSES` | p, a, b, t | a row: crown, equatorMeridian, equatorHoop. crown, equator meridian and equator hoop stress in Pa (membrane theory, no bending at the joint). `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.ELLIPSOIDAL_HEAD_THICKNESS` | p, a, b, s, e | one number. thickness or pressure for a limit on the largest of these stresses in size. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.EXTERNAL_COLLAPSE` | e, nu, t, d, length | a row: pressure, governing. the larger of the two, and `CollapseMode` (`LongTube` or `FiniteLength`). |
| `RICEMATH.PRESSURE.EXTERNAL_COLLAPSE_FINITE` | e, nu, t, d, length | one number. formula [9] of report 385 (Windenburg and Trilling 1934) in Pa. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.EXTERNAL_COLLAPSE_LONG` | e, nu, t, d | one number. `2 E/(1 - nu^2) (t/D)^3` in Pa. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.EXTERNAL_STRAIN_FACTOR` | nu, d, t, length | one number. `p_cr D/(2 t E)`, derived; it is not a value of a code chart. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.FLANGE_BOLT_LOADS` | g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress | a row: operating, seating, governing, boltArea. operating, seating and governing load in N and the bolt area in m^2. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.FLAT_CIRCULAR_COVER_PRESSURE` | t, a, s, e, nu, edge | one number. thin plate cover, `CoverEdge::Clamped` or `CoverEdge::FreeTurning`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.FLAT_CIRCULAR_COVER_THICKNESS` | p, a, s, e, nu, edge | one number. thin plate cover, `CoverEdge::Clamped` or `CoverEdge::FreeTurning`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.FULL_YIELD_PRESSURE` | r_i, r_o, sy, criterion | one number. `2 k Sy ln(r_o/r_i)`; it is **not** a burst pressure. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.LAME_HOOP_STRESS` | p_i, p_o, r_i, r_o, r | one number. Lame stresses of a thick cylinder at radius `r`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.LAME_RADIAL_DISPLACEMENT` | p_i, p_o, r_i, r_o, r, e_modulus, nu, ends | one number. radial movement `u` in m. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.LAME_RADIAL_STRESS` | p_i, p_o, r_i, r_o, r | one number. Lame stresses of a thick cylinder at radius `r`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.LARGEST_UNSUPPORTED_LENGTH` | p, e, nu, t, d, design_factor | a row: kind, length. `LengthLimit::Length(m)` or `AnyLength`; plain call only. |
| `RICEMATH.PRESSURE.OPENING_AREA_BALANCE` | d, t_r, t, width, t_n, t_rn, height, extra | a row: removed, shell, nozzle, extra, spare, difference. removed, shell, nozzle, extra and spare areas in m^2 and the difference. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.PIPE_BENDING_STRESS` | m_in, m_out, i_in, i_out, z | one number. `sqrt((i_in m_in)^2 + (i_out m_out)^2) / z`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_DISPLACEMENT_STRESS` | s_a, s_b, s_t | one number. `sqrt((abs(s_a) + s_b)^2 + 4 s_t^2)`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_ORDER_THICKNESS` | t_m, tol | one number. `t_m / (1 - tol)`, the thickness to order for a mill tolerance. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_PRESSURE_FROM_THICKNESS` | t, d_o, s | one number. the pressure of a wall. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_PRESSURE_THICKNESS` | p, d_o, s | one number. wall `d_o/2 (1 - sqrt((s-p)/(s+p)))` from the Lame hoop stress at the bore. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_PRESSURE_THICKNESS_SIMPLE` | p, d_o, s | one number. `p d_o / (2 s)`; too large by about `p/(2 s)` (relative). `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_SUSTAINED_CHECK` | s_l, s_h | a row: ratio, margin. `SustainedCheck { ratio, margin }`. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.PIPE_SUSTAINED_STRESS` | p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z | one number. axial stress with the pressure force, then the same combination. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_THICKNESS_WITH_ALLOWANCES` | t, c | one number. `t + c`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.PIPE_TORSION_STRESS` | m_t, z | one number. `M_t / (2 Z)`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.SADDLE_BENDING_MOMENTS` | q, l, r, h, a | a row: midspan, saddle. `SaddleMoments { midspan, saddle }` in N m. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.SADDLE_LONGITUDINAL_STRESS` | m, r, t, k1 | one number. `M / (K1 pi R^2 t)`; `k1` is an argument. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.SADDLE_SHEAR_STRESS` | v, r, t | one number. `V / (pi R t)`. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.SPHERE_PRESSURE` | t, r, s, e | one number. the same for a sphere or hemispherical head. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.SPHERE_THICKNESS` | p, r, s, e | one number. the same for a sphere or hemispherical head. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.THICK_CYLINDER_AXIAL_STRESS` | p_i, p_o, r_i, r_o, nu, ends | one number. axial stress for each end condition. `_U` form: value, std_dev, note |
| `RICEMATH.PRESSURE.THICK_CYLINDER_BORE_CHECK` | p_i, p_o, r_i, r_o, nu, sy, ends | a row: radial, hoop, axial, vonMises, tresca, safetyFactor. stresses at the bore, von Mises, Tresca and `n = Sy / von Mises`. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.THICK_CYLINDER_THERMAL_STRESS` | e, alpha, nu, r_i, r_o, dt, r | a row: radial, hoop, axial. radial, hoop and axial stress. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.THICK_SPHERE_STRESSES` | p_i, p_o, r_i, r_o, r | a row: radial, hoop. radial and hoop stress of a thick sphere. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.THIN_WALL_MEMBRANE_STRESSES` | p, r, t, shape, ends | a row: hoop, axial, radial. hoop, axial and mean radial stress of a thin wall. `_U` form: value, std_dev, note of each output |
| `RICEMATH.PRESSURE.THIN_WALL_REQUIRED_THICKNESS` | p, r, sigma_allow, joint_efficiency, shape | one number. `p r / (eff s)` or `p r / (2 eff s)`. `_U` form: value, std_dev, note |
<!-- functions:end -->

## Release notes

0.1.0: first version. All functions of the C library that take numbers, the `_U` forms, and the settings functions.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
