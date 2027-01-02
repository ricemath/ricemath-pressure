<!-- user-page -->
<!-- Written by tools/gen_fortran.py. -->
# ricemath_pressure for Fortran

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Pressure vessel and piping formulas for Fortran: thin and thick cylinders, spheres, heads, external pressure,
autofrettage, pipe stress and vessels on two saddles. Each number that a paper chose has a citation, and each
result can carry a standard deviation. The module `ricemath_pressure` calls the C library of this
repository. All units are SI (Pa, m, N, K). Angles are in radians.

## Install

You need `gfortran` (version 9 or later), `fpm` and `cargo`. Start in the source folder.

```sh
cargo build -p ricemath-pressure-capi
cd fortran
fpm test --flag "-std=f2018 -Wall -Wextra -Werror" \
  --link-flag "-L$PWD/../target/debug -Wl,-rpath,$PWD/../target/debug"
```

To use the module in your own program, add the folder `fortran/` as a path dependency in your `fpm.toml`:

```toml
[dependencies]
ricemath_pressure = { path = "path/to/fortran" }
```

Link your program with the same `--link-flag`. Use `target/release` after `cargo build --release -p ricemath-pressure-capi`.

## A first call

```fortran
program first
  use, intrinsic :: iso_c_binding, only: c_double
  use ricemath_pressure
  implicit none
  real(c_double) :: t
  ! Wall thickness of a pipe: p 1 MPa, outer diameter 0.1 m, allowable stress 100 MPa.
  call pipe_pressure_thickness(1.0e6_c_double, 0.1_c_double, 1.0e8_c_double, t)
  print '(es12.5)', t
end program first
```

Output:

```text
 4.97525E-04
```

## How to read an error

Each call has the optional arguments `stat` and `errmsg`. When the call works, `stat` is 0. When it does not work,
`stat` is the status of the C library and `errmsg` names the argument and the reason.

```fortran
integer :: stat
character(len=200) :: msg
call pipe_pressure_thickness(-1.0_c_double, 0.1_c_double, 1.0e8_c_double, t, stat=stat, errmsg=msg)
print '(i0, 1x, a)', stat, trim(msg)
```

```text
1 ricemath_pressure error 1 (p): argument `p` is outside its range
```

If you give no `stat`, an error stops the program with the same message. The status values are the constants
`RM_PRESSURE_ERR_OUT_OF_RANGE` (1), `RM_PRESSURE_ERR_NOT_FINITE` (2) and `RM_PRESSURE_ERR_BAD_SETTING` (3), and the
constants `RM_PRESSURE_ERR_BAD_STD_DEV` (10), `RM_PRESSURE_ERR_BAD_CORRELATION` (11) and `RM_PRESSURE_ERR_UNAVAILABLE` (12)
for numbers with an uncertainty. The constants `RM_PRESSURE_CFG_*` name the errors of config text.

## How to give an uncertainty

Give each input as the type `measured` (a `value` and a `std_dev`). The name of the call stays the same, and the
result is the type `uncertain` (`value`, `std_dev`, `warning_kind`). A function with several results gives an array of
`field_t` (`status`, `value`, `std_dev`, `warning_kind`).

```fortran
type(measured) :: p, d, s
type(uncertain) :: t
p = measured(1.0e6_c_double, 1.0e4_c_double)
d = measured(0.1_c_double, 0.0_c_double)      ! a standard deviation of 0 means exact
s = measured(1.0e8_c_double, 5.0e6_c_double)
call pipe_pressure_thickness(p, d, s, t)
print '(2es12.5)', t%value, t%std_dev
```

```text
 4.97525E-04 2.52439E-05
```

For the rules (standard deviations, correlation, the warning), see `spec/uncertainty.md`. The call
`NAME_propagate(values, std_devs, ..., result, gradient)` takes the values and the standard deviations as arrays and
the optional argument `correlation` (a square matrix). It gives the gradient of the result with respect to each input.
The call `NAME_batch` works on arrays: the result and `bad_index` (the first input that failed, counted from 1).

## Settings

The type `settings_t` holds the settings of the library (the constants of the calculation, with a citation).

| Call | Use |
|---|---|
| `settings_default(s)` | fill `s` with the default settings |
| `settings_get(s, key, value, std_dev)` | read a setting |
| `settings_set(s, key, value, std_dev)` | change a setting |
| `settings_set_fraction(s, key, num, den)` | give a setting as a fraction of two integers |
| `settings_set_named(s, key, set_key)` | choose a named set, for example `constants` and `codata2022` |
| `settings_apply_yaml(s, text, applied)` | apply config text in the YAML form |
| `settings_apply_file(s, path)`, `settings_from_file(s, path)` | apply a file, or start from the defaults and apply it |
| `settings_apply_env_text(s, text, applied)` | apply lines `NAME=value` |
| `settings_apply_env(s)`, `settings_from_env(s)` | apply the variables `RICEMATH_PRESSURE_*` of the environment |
| `settings_apply_env_var(s, name, value, applied)` | apply one variable |
| `settings_to_yaml(s, text)` | write the settings as YAML text |
| `settings_fingerprint(s, fingerprint)` | a short number for the settings |
| `settings_validate(s)` | check that each value is finite and in its range |
| `settings_count()`, `settings_describe(i, field, text)` | the table of settings: key, unit, citation, locator, text |
| `set_default_settings(s)`, `get_default_settings(s)` | the settings of the program |

Example of config text:

```yaml
pressure:
  constants.speed_of_light: 3e8
```

No function of this version takes a settings argument, because no formula uses a setting. See `docs/pages/settings.md`.

## Functions

Each function is a subroutine. The last arguments are the result, `stat` and `errmsg`. The generic name takes
plain `real(c_double)` arguments or `measured` arguments. The words about the inputs and the units are in
`docs/pages/functions.md`.

| Function | Inputs | What it gives | Forms |
|---|---|---|---|
| `thin_wall_membrane_stresses` | `p, r, t, shape, ends` | Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m. | plain, measured, propagate |
| `thin_wall_required_thickness` | `p, r, sigma_allow, joint_efficiency, shape` | Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa. | plain, measured, propagate |
| `lame_radial_stress` | `p_i, p_o, r_i, r_o, r` | Lame radial stress in Pa at radius `r` in m. | plain, measured, propagate |
| `lame_hoop_stress` | `p_i, p_o, r_i, r_o, r` | Lame hoop stress in Pa at radius `r` in m. | plain, measured, propagate |
| `thick_cylinder_axial_stress` | `p_i, p_o, r_i, r_o, nu, ends` | Axial stress of a thick cylinder in Pa. | plain, measured, propagate |
| `lame_radial_displacement` | `p_i, p_o, r_i, r_o, r, e_modulus, nu, ends` | Radial movement in m at radius `r`; `e_modulus` in Pa. | plain, measured, propagate |
| `thick_cylinder_bore_check` | `p_i, p_o, r_i, r_o, nu, sy, ends` | Stresses at the bore of a thick cylinder; `sy` in Pa. | plain, measured, propagate |
| `thick_sphere_stresses` | `p_i, p_o, r_i, r_o, r` | Stresses of a thick sphere at radius `r` in m. | plain, measured, propagate |
| `compound_cylinder_interface_pressure` | `delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer` | Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m. | plain, measured, propagate |
| `compound_cylinder_stresses` | `delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r` | Stresses of a compound cylinder at radius `r` in m. | plain, measured, propagate |
| `cylinder_thickness_hoop` | `p, r, s, e` | Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`. | plain, measured, propagate |
| `cylinder_pressure_hoop` | `t, r, s, e` | Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit. | plain, measured, propagate |
| `cylinder_thickness_axial` | `p, r, s, e` | Wall thickness in m of a closed-end cylinder for the axial stress limit. | plain, measured, propagate |
| `cylinder_pressure_axial` | `t, r, s, e` | Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit. | plain, measured, propagate |
| `sphere_thickness` | `p, r, s, e` | Wall thickness in m of a sphere. | plain, measured, propagate |
| `sphere_pressure` | `t, r, s, e` | Pressure in Pa of a sphere wall `t` in m. | plain, measured, propagate |
| `ellipsoidal_head_stresses` | `p, a, b, t` | Membrane stresses of an ellipsoidal head; `a` and `b` in m. | plain, measured, propagate |
| `ellipsoidal_head_thickness` | `p, a, b, s, e` | Thickness in m of an ellipsoidal head. | plain, measured, propagate |
| `ellipsoidal_head_pressure` | `t, a, b, s, e` | Pressure in Pa of an ellipsoidal head of wall `t` in m. | plain, measured, propagate |
| `conical_shell_stresses` | `p, r, t, alpha` | Stresses of a cone; `alpha` in rad. | plain, measured, propagate |
| `conical_shell_thickness` | `p, r, s, e, alpha` | Thickness in m of a cone; `alpha` in rad. | plain, measured, propagate |
| `conical_shell_pressure` | `t, r, s, e, alpha` | Pressure in Pa of a cone of wall `t` in m; `alpha` in rad. | plain, measured, propagate |
| `flat_circular_cover_thickness` | `p, a, s, e, nu, edge` | Thickness in m of a flat circular cover. | plain, measured, propagate |
| `flat_circular_cover_pressure` | `t, a, s, e, nu, edge` | Pressure in Pa of a flat circular cover of wall `t` in m. | plain, measured, propagate |
| `opening_area_balance` | `d, t_r, t, width, t_n, t_rn, height, extra` | Area balance of an opening in m^2. | plain, measured, propagate |
| `flange_bolt_loads` | `g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress` | Flange bolt loads in N and the bolt area in m^2. | plain, measured, propagate |
| `external_collapse_long` | `e, nu, t, d` | Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m. | plain, measured, propagate |
| `external_collapse_finite` | `e, nu, t, d, length` | Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m. | plain, measured, propagate |
| `external_collapse` | `e, nu, t, d, length` | The larger of the two collapse pressures in Pa, and the formula that governs. | plain |
| `external_strain_factor` | `nu, d, t, length` | Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m. | plain, measured, propagate |
| `largest_unsupported_length` | `p, e, nu, t, d, design_factor` | Longest unsupported length in m for the external pressure `p` in Pa and a design factor. | plain |
| `autofrettage_pressure` | `r_i, r_o, c, sy, criterion` | Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa. | plain, measured, propagate |
| `autofrettage_residual_stresses` | `r_i, r_o, c, sy, criterion, r` | Residual stresses in Pa at radius `r` in m after autofrettage. | plain, measured, propagate |
| `full_yield_pressure` | `r_i, r_o, sy, criterion` | Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa. | plain, measured, propagate |
| `thick_cylinder_thermal_stress` | `e, alpha, nu, r_i, r_o, dt, r` | Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m. | plain, measured, propagate |
| `pipe_pressure_thickness` | `p, d_o, s` | Pipe wall in m for `p` and `s` in Pa and `d_o` in m. | plain, measured, propagate |
| `pipe_pressure_thickness_simple` | `p, d_o, s` | Pipe wall in m, `p d_o / (2 s)`. | plain, measured, propagate |
| `pipe_pressure_from_thickness` | `t, d_o, s` | Pressure in Pa of a pipe wall `t` in m. | plain, measured, propagate |
| `pipe_thickness_with_allowances` | `t, c` | Wall plus allowances in m. | plain, measured, propagate |
| `pipe_order_thickness` | `t_m, tol` | Thickness in m to order for a mill tolerance `tol` (a fraction). | plain, measured, propagate |
| `pipe_bending_stress` | `m_in, m_out, i_in, i_out, z` | Bending stress in Pa from moments in N m and section modulus `z` in m^3. | plain, measured, propagate |
| `pipe_torsion_stress` | `m_t, z` | Torsion stress in Pa: `m_t` in N m, `z` in m^3. | plain, measured, propagate |
| `pipe_displacement_stress` | `s_a, s_b, s_t` | Displacement stress range in Pa. | plain, measured, propagate |
| `pipe_sustained_stress` | `p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z` | Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3. | plain, measured, propagate |
| `pipe_sustained_check` | `s_l, s_h` | Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa). | plain, measured, propagate |
| `saddle_bending_moments` | `q, l, r, h, a` | Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m. | plain, measured, propagate |
| `saddle_longitudinal_stress` | `m, r, t, k1` | Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit. | plain, measured, propagate |
| `saddle_shear_stress` | `v, r, t` | Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m. | plain, measured, propagate |

The calls on arrays are `pipe_pressure_thickness_batch`, `pipe_pressure_thickness_simple_batch`, `pipe_bending_stress_batch`, `pipe_displacement_stress_batch`, `saddle_shear_stress_batch`, `saddle_longitudinal_stress_batch`, `cylinder_thickness_hoop_batch`, `cylinder_pressure_hoop_batch`.

## Release notes

- First version of the Fortran module: all functions of the C header, the forms for numbers with an uncertainty,
  the calls on arrays and the settings. The module is not in a package registry; build it from the source folder.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
