<!-- user-page -->
# ricemath pressure for MATLAB and GNU Octave

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

This package calculates the stress and the size of pressure parts: thin and thick cylinders, spheres,
heads, covers, tubes under outer pressure, autofrettage and piping. Each function works with SI units
(Pa, m, N, K). You can give a number with an uncertainty and get the uncertainty of the result.
The package uses the C library of this source folder. The formulas are in that library.

## Install

You need the source folder, GNU Octave (or MATLAB), a C compiler and Rust.

1. In the source folder, build the C library: `cargo build --release -p ricemath-pressure-capi`.
2. In Octave, build the MEX file: `mkoctfile --mex -Icapi/include matlab/src/ricemath_pressure_mex.c target/release/libricemath_pressure_capi.a -lpthread -ldl -lm -o matlab/ricemath_pressure_mex.mex`.
   In MATLAB, use `mex` with the same files.
3. Add the folder `matlab` to the path: `addpath('matlab')`.

The names are in the package `ricemath.pressure`. Call a function as `ricemath.pressure.<name>(...)`.

## Example

```matlab
t = ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85);
printf('wall thickness: %.6f m\n', t);
[t, u] = ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85, 'StdDev', [5e4 0.005 2e6 0]);
printf('with uncertainty: %.6f m, standard deviation %.6f m\n', u.value, u.std_dev);
try
    ricemath.pressure.cylinder_thickness_hoop(-1, 0.5, 1.4e8, 0.85);
catch err
    printf('%s\n%s\n', err.identifier, err.message);
end
```

Output:

```text
wall thickness: 0.021469 m
with uncertainty: 0.021469 m, standard deviation 0.000439 m
ricemath:pressure:out_of_range
p: argument `p` is outside its range
```

Each argument can be an array. The function then works element by element. A single number goes
with each element. The arrays must have one size. A function with several results gives a
structure; each field is an array. An argument of a kind (shape, ends, edge, criterion) is a name
such as `'closed'`, or a number. It is one value for the whole call.

The C batch calls use the plain names here: `cylinder_pressure_hoop`,
`cylinder_thickness_hoop`, `pipe_bending_stress`, `pipe_displacement_stress`,
`pipe_pressure_thickness`, `pipe_pressure_thickness_simple`, `saddle_longitudinal_stress`
and `saddle_shear_stress`. Pass arrays to these functions; no `_batch` suffix is needed.
Empty arrays give empty results, and errors identify the first failing element.

## How to read an error

An error has the identifier `ricemath:pressure:<kind>`. The message starts with the name of the
argument, then the reason. For an array, the message gives the number of the element.

| Kind | Meaning |
|---|---|
| `out_of_range` | an argument is outside its range, or a name of a kind is not known |
| `not_finite` | an argument is NaN or infinite |
| `bad_setting` | a setting is not valid |
| `bad_std_dev`, `bad_correlation` | a standard deviation or a correlation matrix is not valid |
| `unavailable` | the function has no form with uncertainty |
| `length_mismatch` | the arrays have different sizes |
| `bad_call` | the number or the type of the arguments is wrong |
| `unknown_key`, `unknown_set`, `bad_number`, `bad_syntax` and others | a settings text or a settings key is not valid; the message starts with `line N:` for a text |

## How to give an uncertainty

Ask for two outputs and add `'StdDev'`: one standard deviation for each number argument, in the order
of the call. Arguments of a kind have no standard deviation. Add `'Correlation'` with a square matrix
(one row for each number argument) to give the correlation. The second output has the fields `value`,
`std_dev`, `warning` and `gradient`. `warning` is empty, or has `kind` (`near_limit` or
`outside_calibration`) and `input`. For a function with several results, the second output has one such
structure for each result. A call with an uncertainty takes single numbers, not arrays.

## Settings

A settings value holds the constants of the calculation. The functions of this version use no setting,
so no function takes a settings argument. You can still read, change and write the settings.

| Call | Use |
|---|---|
| `s = ricemath.pressure.settings_new()` | the settings as shipped |
| `s = ricemath.pressure.settings_from_file(path)` | the shipped settings, then a settings file (a file that ends in `.env` has lines `NAME=value`) |
| `s = ricemath.pressure.settings_from_env()` | the shipped settings, then the variables `RICEMATH_PRESSURE_*` |
| `ricemath.pressure.settings_set_default(s)` | set the default of the session; `[]` gives back the shipped settings |
| `s = ricemath.pressure.settings_default()` | the default of the session |
| `s = ricemath.pressure.settings_set(s, key, value, std_dev)` | set a number (the standard deviation is optional); a text value selects a named set |
| `s = ricemath.pressure.settings_set_fraction(s, key, num, den)` | set the fraction `num/den` with zero standard deviation; both integers are scalar `int64`, at most 2^53 in size, and `den` is positive |
| `[value, std_dev] = ricemath.pressure.settings_get(s, key)` | read a number |
| `ricemath.pressure.settings_yaml(s)` | the settings as the text of a settings file |
| `ricemath.pressure.settings_describe(s)` | each setting with its value, unit and source |

The C library reads the text of a settings file and of the variables; this package has no second parser.
A variable name is the key in capitals, with `__` for each dot, for example
`RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT`. Add `_SD` to give the standard deviation.

## Functions

<!-- functions:start -->
| Function | Inputs, units and result |
|---|---|
| `thin_wall_membrane_stresses(p, r, t, shape, ends)` | Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m. Result: hoop, axial, radial. Also an uncertain form. |
| `thin_wall_required_thickness(p, r, sigma_allow, joint_efficiency, shape)` | Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa. Result: a number. Also an uncertain form. |
| `lame_radial_stress(p_i, p_o, r_i, r_o, r)` | Lame radial stress in Pa at radius `r` in m. Result: a number. Also an uncertain form. |
| `lame_hoop_stress(p_i, p_o, r_i, r_o, r)` | Lame hoop stress in Pa at radius `r` in m. Result: a number. Also an uncertain form. |
| `thick_cylinder_axial_stress(p_i, p_o, r_i, r_o, nu, ends)` | Axial stress of a thick cylinder in Pa. Result: a number. Also an uncertain form. |
| `lame_radial_displacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends)` | Radial movement in m at radius `r`; `e_modulus` in Pa. Result: a number. Also an uncertain form. |
| `thick_cylinder_bore_check(p_i, p_o, r_i, r_o, nu, sy, ends)` | Stresses at the bore of a thick cylinder; `sy` in Pa. Result: radial, hoop, axial, von_mises, tresca, safety_factor. Also an uncertain form. |
| `thick_sphere_stresses(p_i, p_o, r_i, r_o, r)` | Stresses of a thick sphere at radius `r` in m. Result: radial, hoop. Also an uncertain form. |
| `compound_cylinder_interface_pressure(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer)` | Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m. Result: a number. Also an uncertain form. |
| `compound_cylinder_stresses(delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r)` | Stresses of a compound cylinder at radius `r` in m. Result: radial, hoop. Also an uncertain form. |
| `cylinder_thickness_hoop(p, r, s, e)` | Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`. Result: a number. Also an uncertain form. |
| `cylinder_pressure_hoop(t, r, s, e)` | Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit. Result: a number. Also an uncertain form. |
| `cylinder_thickness_axial(p, r, s, e)` | Wall thickness in m of a closed-end cylinder for the axial stress limit. Result: a number. Also an uncertain form. |
| `cylinder_pressure_axial(t, r, s, e)` | Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit. Result: a number. Also an uncertain form. |
| `sphere_thickness(p, r, s, e)` | Wall thickness in m of a sphere. Result: a number. Also an uncertain form. |
| `sphere_pressure(t, r, s, e)` | Pressure in Pa of a sphere wall `t` in m. Result: a number. Also an uncertain form. |
| `ellipsoidal_head_stresses(p, a, b, t)` | Membrane stresses of an ellipsoidal head; `a` and `b` in m. Result: crown, equator_meridian, equator_hoop. Also an uncertain form. |
| `ellipsoidal_head_thickness(p, a, b, s, e)` | Thickness in m of an ellipsoidal head. Result: a number. Also an uncertain form. |
| `ellipsoidal_head_pressure(t, a, b, s, e)` | Pressure in Pa of an ellipsoidal head of wall `t` in m. Result: a number. Also an uncertain form. |
| `conical_shell_stresses(p, r, t, alpha)` | Stresses of a cone; `alpha` in rad. Result: hoop, meridian. Also an uncertain form. |
| `conical_shell_thickness(p, r, s, e, alpha)` | Thickness in m of a cone; `alpha` in rad. Result: a number. Also an uncertain form. |
| `conical_shell_pressure(t, r, s, e, alpha)` | Pressure in Pa of a cone of wall `t` in m; `alpha` in rad. Result: a number. Also an uncertain form. |
| `flat_circular_cover_thickness(p, a, s, e, nu, edge)` | Thickness in m of a flat circular cover. Result: a number. Also an uncertain form. |
| `flat_circular_cover_pressure(t, a, s, e, nu, edge)` | Pressure in Pa of a flat circular cover of wall `t` in m. Result: a number. Also an uncertain form. |
| `opening_area_balance(d, t_r, t, width, t_n, t_rn, height, extra)` | Area balance of an opening in m^2. Result: removed, shell, nozzle, extra, spare, difference. Also an uncertain form. |
| `flange_bolt_loads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress)` | Flange bolt loads in N and the bolt area in m^2. Result: operating, seating, governing, bolt_area. Also an uncertain form. |
| `external_collapse_long(e, nu, t, d)` | Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m. Result: a number. Also an uncertain form. |
| `external_collapse_finite(e, nu, t, d, length)` | Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m. Result: a number. Also an uncertain form. |
| `external_collapse(e, nu, t, d, length)` | The larger of the two collapse pressures in Pa, and the formula that governs. Result: pressure, governing. |
| `external_strain_factor(nu, d, t, length)` | Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m. Result: a number. Also an uncertain form. |
| `largest_unsupported_length(p, e, nu, t, d, design_factor)` | Longest unsupported length in m for the external pressure `p` in Pa and a design factor. Result: kind, length. |
| `autofrettage_pressure(r_i, r_o, c, sy, criterion)` | Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa. Result: a number. Also an uncertain form. |
| `autofrettage_residual_stresses(r_i, r_o, c, sy, criterion, r)` | Residual stresses in Pa at radius `r` in m after autofrettage. Result: radial, hoop, bore_reyields. Also an uncertain form. |
| `full_yield_pressure(r_i, r_o, sy, criterion)` | Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa. Result: a number. Also an uncertain form. |
| `thick_cylinder_thermal_stress(e, alpha, nu, r_i, r_o, dt, r)` | Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m. Result: radial, hoop, axial. Also an uncertain form. |
| `pipe_pressure_thickness(p, d_o, s)` | Pipe wall in m for `p` and `s` in Pa and `d_o` in m. Result: a number. Also an uncertain form. |
| `pipe_pressure_thickness_simple(p, d_o, s)` | Pipe wall in m, `p d_o / (2 s)`. Result: a number. Also an uncertain form. |
| `pipe_pressure_from_thickness(t, d_o, s)` | Pressure in Pa of a pipe wall `t` in m. Result: a number. Also an uncertain form. |
| `pipe_thickness_with_allowances(t, c)` | Wall plus allowances in m. Result: a number. Also an uncertain form. |
| `pipe_order_thickness(t_m, tol)` | Thickness in m to order for a mill tolerance `tol` (a fraction). Result: a number. Also an uncertain form. |
| `pipe_bending_stress(m_in, m_out, i_in, i_out, z)` | Bending stress in Pa from moments in N m and section modulus `z` in m^3. Result: a number. Also an uncertain form. |
| `pipe_torsion_stress(m_t, z)` | Torsion stress in Pa: `m_t` in N m, `z` in m^3. Result: a number. Also an uncertain form. |
| `pipe_displacement_stress(s_a, s_b, s_t)` | Displacement stress range in Pa. Result: a number. Also an uncertain form. |
| `pipe_sustained_stress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)` | Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3. Result: a number. Also an uncertain form. |
| `pipe_sustained_check(s_l, s_h)` | Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa). Result: ratio, margin. Also an uncertain form. |
| `saddle_bending_moments(q, l, r, h, a)` | Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m. Result: midspan, saddle. Also an uncertain form. |
| `saddle_longitudinal_stress(m, r, t, k1)` | Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit. Result: a number. Also an uncertain form. |
| `saddle_shear_stress(v, r, t)` | Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m. Result: a number. Also an uncertain form. |
<!-- functions:end -->

## Release notes

- First version: all functions of the C library, the forms with uncertainty, the settings calls and this page.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
