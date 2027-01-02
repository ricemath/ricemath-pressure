<!-- user-page -->
# ricemath-pressure for COBOL

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

This package lets a COBOL program call the pressure-vessel functions of ricemath-pressure. The functions
give the wall thickness, the pressure and the stresses of cylinders, spheres, heads, covers, pipes and
saddles, and the collapse pressure under external load. All units are SI: m, Pa, kg, K and rad.

The programs call the C library directly with `CALL "rm_pressure_..."`. They use GnuCOBOL 3.2 or newer.

## Install

1. Build the C library in the source folder: `cargo build --release -p ricemath-pressure-capi`.
2. Compile your program and link the library:

```sh
cobc -x -fstatic-call -I cobol/copy -I cobol/generated -I capi/include \
  -o program program.cob cobol/generated/rm_cobol_u.c \
  target/release/libricemath_pressure_capi.a -lpthread -ldl -lm
```

The folder `cobol/copy` holds the working storage for the arguments. The folder `cobol/generated` holds
the status codes (`status.cpy`), one group for each C structure (`structs.cpy`) and the C file
`rm_cobol_u.c` for the calls with uncertainty.

## Example

This program gives the wall thickness of a cylinder for a pressure of 2 MPa, a radius of 0.5 m, a stress
limit of 138 MPa and a joint efficiency of 0.85.

```cobol
       IDENTIFICATION DIVISION.
       PROGRAM-ID. EXAMPLE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 VP COMP-2 VALUE 2000000.0.
       01 VR COMP-2 VALUE 0.5.
       01 VS COMP-2 VALUE 138000000.0.
       01 VE COMP-2 VALUE 0.85.
       01 THICK COMP-2.
       01 DET PIC X(128).
       01 RC BINARY-LONG.
       01 SHOWN PIC 9.999999.
       PROCEDURE DIVISION.
           CALL "rm_pressure_cylinder_thickness_hoop" USING
               BY VALUE VP VR VS VE
               BY REFERENCE THICK DET
               RETURNING RC
           MOVE THICK TO SHOWN
           DISPLAY "status " RC
           DISPLAY "thickness in m " SHOWN
           STOP RUN.
```

```text
# output
status +0000000000
thickness in m 0.008599
```

## How to read an error

Each function returns a status. 0 means success. Any other number is an error; the names are in
`status.cpy`. For example 1 is `PRESSURE-ERR-OUT-OF-RANGE` (an input is not allowed), 2 is
`PRESSURE-ERR-NOT-FINITE` and 3 is `PRESSURE-ERR-BAD-SETTING`. The last argument of each call is the
group `PRESSURE-DETAIL`. It holds the same status, the name of the input and the reason. After an error
the result is not valid.

## Uncertain numbers

A function with a `_propagate` form takes a table of values, a table of standard deviations and an
optional correlation matrix (row by row; give a null pointer for no correlation). It gives the result
`PRESSURE-UNCERTAIN` (value, standard deviation, warning) and the gradient. A standard deviation of 0
means an exact input. A negative standard deviation gives status 10. A matrix that is not valid gives
status 11. A function with a `_u` form takes each input as a value and a standard deviation. COBOL
cannot pass a structure by value, so call `rmc_<function>_u` with the groups `PRESSURE-MEASURED` by
reference. Example: `CALL "rmc_cylinder_thickness_hoop_u"`.

## Settings

A function that uses a constant of a paper reads the settings block of the C library. Call
`rm_pressure_settings_size` to get the size of the block, and allocate it. Then call:

- `rm_pressure_settings_default` to write the default settings.
- `rm_pressure_settings_apply_yaml` to apply the text of a YAML file.
- `rm_pressure_settings_apply_env_text` to apply the text of variables named `RICEMATH_PRESSURE_*`.
- `rm_pressure_settings_get` and `rm_pressure_settings_set` to read and change one value.
- `rm_pressure_settings_yaml` to write the settings as YAML.

The parser is the parser of the C library. It gives the same results as the other languages.

## Functions

Each row gives the name, the arguments in order, and the result with its unit. Each call ends with the
result and `PRESSURE-DETAIL`.

<!-- functions:start -->
| Function | Arguments | What it gives |
|---|---|---|
| `rm_pressure_settings_size` | out | The size in bytes of the settings block that the caller gives. |
| `rm_pressure_settings_align` | out | The alignment in bytes of the settings block. |
| `rm_pressure_settings_default` | settings, size, detail | Writes the default settings (`Settings::DEFAULT`) into the block. |
| `rm_pressure_settings_get` | settings, key, key_len, result, detail | Reads a number by key. |
| `rm_pressure_settings_set` | settings, key, key_len, value, std_dev, detail | Sets a number and its standard deviation by key. For a key `name_sd` the `value` is the standard deviation. |
| `rm_pressure_settings_set_fraction` | settings, key, key_len, num, den, detail | Sets a number by key to the fraction `num/den` (standard deviation 0). |
| `rm_pressure_settings_set_named` | settings, key, key_len, set_key, set_key_len, detail | Selects a named set for a set field. |
| `rm_pressure_settings_apply_yaml` | settings, text, text_len, applied, detail | Applies the text of a `.yml` file. `applied` gets the number of lines applied. |
| `rm_pressure_settings_apply_env_text` | settings, text, text_len, applied, detail | Applies the text of a `.env` file. `applied` gets the number of lines applied. |
| `rm_pressure_settings_apply_env_var` | settings, name, name_len, value, value_len, applied, detail | Applies one environment variable. `applied` gets 1, or 0 when the name is not for this library. |
| `rm_pressure_settings_fingerprint` | settings, result, detail | The fingerprint (FNV-1a, 64 bit, of the config text) of the settings. |
| `rm_pressure_settings_validate` | settings, detail | Checks that each value is finite and in its range. |
| `rm_pressure_settings_info_count` | out | The number of entries for `rm_pressure_settings_info`. |
| `rm_pressure_settings_info` | index, field, buf, cap, needed, detail | Gives one field (`RM_PRESSURE_INFO_*`) of one entry of the table of settings as text, like `rm_pressure_settings_yaml`. |
| `rm_pressure_thin_wall_membrane_stresses` | p, r, t, shape, ends, out, detail | Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m. |
| `rm_pressure_thin_wall_required_thickness` | p, r, sigma_allow, joint_efficiency, shape, out, detail | Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa. |
| `rm_pressure_lame_radial_stress` | p_i, p_o, r_i, r_o, r, out, detail | Lame radial stress in Pa at radius `r` in m. |
| `rm_pressure_lame_hoop_stress` | p_i, p_o, r_i, r_o, r, out, detail | Lame hoop stress in Pa at radius `r` in m. |
| `rm_pressure_thick_cylinder_axial_stress` | p_i, p_o, r_i, r_o, nu, ends, out, detail | Axial stress of a thick cylinder in Pa. |
| `rm_pressure_lame_radial_displacement` | p_i, p_o, r_i, r_o, r, e_modulus, nu, ends, out, detail | Radial movement in m at radius `r`; `e_modulus` in Pa. |
| `rm_pressure_thick_cylinder_bore_check` | p_i, p_o, r_i, r_o, nu, sy, ends, out, detail | Stresses at the bore of a thick cylinder; `sy` in Pa. |
| `rm_pressure_thick_sphere_stresses` | p_i, p_o, r_i, r_o, r, out, detail | Stresses of a thick sphere at radius `r` in m. |
| `rm_pressure_compound_cylinder_interface_pressure` | delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, out, detail | Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m. |
| `rm_pressure_compound_cylinder_stresses` | delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r, out, detail | Stresses of a compound cylinder at radius `r` in m. |
| `rm_pressure_cylinder_thickness_hoop` | p, r, s, e, out, detail | Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`. |
| `rm_pressure_cylinder_pressure_hoop` | t, r, s, e, out, detail | Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit. |
| `rm_pressure_cylinder_thickness_axial` | p, r, s, e, out, detail | Wall thickness in m of a closed-end cylinder for the axial stress limit. |
| `rm_pressure_cylinder_pressure_axial` | t, r, s, e, out, detail | Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit. |
| `rm_pressure_sphere_thickness` | p, r, s, e, out, detail | Wall thickness in m of a sphere. |
| `rm_pressure_sphere_pressure` | t, r, s, e, out, detail | Pressure in Pa of a sphere wall `t` in m. |
| `rm_pressure_ellipsoidal_head_stresses` | p, a, b, t, out, detail | Membrane stresses of an ellipsoidal head; `a` and `b` in m. |
| `rm_pressure_ellipsoidal_head_thickness` | p, a, b, s, e, out, detail | Thickness in m of an ellipsoidal head. |
| `rm_pressure_ellipsoidal_head_pressure` | t, a, b, s, e, out, detail | Pressure in Pa of an ellipsoidal head of wall `t` in m. |
| `rm_pressure_conical_shell_stresses` | p, r, t, alpha, out, detail | Stresses of a cone; `alpha` in rad. |
| `rm_pressure_conical_shell_thickness` | p, r, s, e, alpha, out, detail | Thickness in m of a cone; `alpha` in rad. |
| `rm_pressure_conical_shell_pressure` | t, r, s, e, alpha, out, detail | Pressure in Pa of a cone of wall `t` in m; `alpha` in rad. |
| `rm_pressure_flat_circular_cover_thickness` | p, a, s, e, nu, edge, out, detail | Thickness in m of a flat circular cover. |
| `rm_pressure_flat_circular_cover_pressure` | t, a, s, e, nu, edge, out, detail | Pressure in Pa of a flat circular cover of wall `t` in m. |
| `rm_pressure_opening_area_balance` | d, t_r, t, width, t_n, t_rn, height, extra, out, detail | Area balance of an opening in m^2. |
| `rm_pressure_flange_bolt_loads` | g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress, out, detail | Flange bolt loads in N and the bolt area in m^2. |
| `rm_pressure_external_collapse_long` | e, nu, t, d, out, detail | Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m. |
| `rm_pressure_external_collapse_finite` | e, nu, t, d, length, out, detail | Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m. |
| `rm_pressure_external_collapse` | e, nu, t, d, length, out, detail | The larger of the two collapse pressures in Pa, and the formula that governs. |
| `rm_pressure_external_strain_factor` | nu, d, t, length, out, detail | Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m. |
| `rm_pressure_largest_unsupported_length` | p, e, nu, t, d, design_factor, out, detail | Longest unsupported length in m for the external pressure `p` in Pa and a design factor. |
| `rm_pressure_autofrettage_pressure` | r_i, r_o, c, sy, criterion, out, detail | Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa. |
| `rm_pressure_autofrettage_residual_stresses` | r_i, r_o, c, sy, criterion, r, out, detail | Residual stresses in Pa at radius `r` in m after autofrettage. |
| `rm_pressure_full_yield_pressure` | r_i, r_o, sy, criterion, out, detail | Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa. |
| `rm_pressure_thick_cylinder_thermal_stress` | e, alpha, nu, r_i, r_o, dt, r, out, detail | Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m. |
| `rm_pressure_pipe_pressure_thickness` | p, d_o, s, out, detail | Pipe wall in m for `p` and `s` in Pa and `d_o` in m. |
| `rm_pressure_pipe_pressure_thickness_simple` | p, d_o, s, out, detail | Pipe wall in m, `p d_o / (2 s)`. |
| `rm_pressure_pipe_pressure_from_thickness` | t, d_o, s, out, detail | Pressure in Pa of a pipe wall `t` in m. |
| `rm_pressure_pipe_thickness_with_allowances` | t, c, out, detail | Wall plus allowances in m. |
| `rm_pressure_pipe_order_thickness` | t_m, tol, out, detail | Thickness in m to order for a mill tolerance `tol` (a fraction). |
| `rm_pressure_pipe_bending_stress` | m_in, m_out, i_in, i_out, z, out, detail | Bending stress in Pa from moments in N m and section modulus `z` in m^3. |
| `rm_pressure_pipe_torsion_stress` | m_t, z, out, detail | Torsion stress in Pa: `m_t` in N m, `z` in m^3. |
| `rm_pressure_pipe_displacement_stress` | s_a, s_b, s_t, out, detail | Displacement stress range in Pa. |
| `rm_pressure_pipe_sustained_stress` | p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z, out, detail | Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3. |
| `rm_pressure_pipe_sustained_check` | s_l, s_h, out, detail | Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa). |
| `rm_pressure_saddle_bending_moments` | q, l, r, h, a, out, detail | Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m. |
| `rm_pressure_saddle_longitudinal_stress` | m, r, t, k1, out, detail | Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit. |
| `rm_pressure_saddle_shear_stress` | v, r, t, out, detail | Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m. |
| `rm_pressure_lame_radial_stress_u` | p_i, p_o, r_i, r_o, r, out, detail | `lame_radial_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_lame_radial_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `lame_radial_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_lame_hoop_stress_u` | p_i, p_o, r_i, r_o, r, out, detail | `lame_hoop_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_lame_hoop_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `lame_hoop_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_thick_cylinder_axial_stress_u` | p_i, p_o, r_i, r_o, nu, ends, out, detail | `thick_cylinder_axial_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_thick_cylinder_axial_stress_propagate` | values, std_devs, correlation, ends, out, gradient, detail | `thick_cylinder_axial_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_lame_radial_displacement_u` | p_i, p_o, r_i, r_o, r, e_modulus, nu, ends, out, detail | `lame_radial_displacement` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_lame_radial_displacement_propagate` | values, std_devs, correlation, ends, out, gradient, detail | `lame_radial_displacement` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_thin_wall_required_thickness_u` | p, r, sigma_allow, joint_efficiency, shape, out, detail | `thin_wall_required_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_thin_wall_required_thickness_propagate` | values, std_devs, correlation, shape, out, gradient, detail | `thin_wall_required_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_compound_cylinder_interface_pressure_u` | delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, out, detail | `compound_cylinder_interface_pressure` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_compound_cylinder_interface_pressure_propagate` | values, std_devs, correlation, out, gradient, detail | `compound_cylinder_interface_pressure` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_thin_wall_membrane_stresses_u` | p, r, t, shape, ends, outputs, detail | `thin_wall_membrane_stresses` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_thin_wall_membrane_stresses_propagate` | values, std_devs, correlation, shape, ends, outputs, gradient, detail | `thin_wall_membrane_stresses` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_thick_sphere_stresses_u` | p_i, p_o, r_i, r_o, r, outputs, detail | `thick_sphere_stresses` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_thick_sphere_stresses_propagate` | values, std_devs, correlation, outputs, gradient, detail | `thick_sphere_stresses` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_thick_cylinder_bore_check_u` | p_i, p_o, r_i, r_o, nu, sy, ends, outputs, detail | `thick_cylinder_bore_check` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_thick_cylinder_bore_check_propagate` | values, std_devs, correlation, ends, outputs, gradient, detail | `thick_cylinder_bore_check` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_compound_cylinder_stresses_u` | delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r, outputs, detail | `compound_cylinder_stresses` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_compound_cylinder_stresses_propagate` | values, std_devs, correlation, outputs, gradient, detail | `compound_cylinder_stresses` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_cylinder_thickness_hoop_u` | p, r, s, e, out, detail | `cylinder_thickness_hoop` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_cylinder_thickness_hoop_propagate` | values, std_devs, correlation, out, gradient, detail | `cylinder_thickness_hoop` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_cylinder_thickness_axial_u` | p, r, s, e, out, detail | `cylinder_thickness_axial` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_cylinder_thickness_axial_propagate` | values, std_devs, correlation, out, gradient, detail | `cylinder_thickness_axial` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_sphere_thickness_u` | p, r, s, e, out, detail | `sphere_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_sphere_thickness_propagate` | values, std_devs, correlation, out, gradient, detail | `sphere_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_cylinder_pressure_hoop_u` | t, r, s, e, out, detail | `cylinder_pressure_hoop` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_cylinder_pressure_hoop_propagate` | values, std_devs, correlation, out, gradient, detail | `cylinder_pressure_hoop` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_cylinder_pressure_axial_u` | t, r, s, e, out, detail | `cylinder_pressure_axial` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_cylinder_pressure_axial_propagate` | values, std_devs, correlation, out, gradient, detail | `cylinder_pressure_axial` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_sphere_pressure_u` | t, r, s, e, out, detail | `sphere_pressure` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_sphere_pressure_propagate` | values, std_devs, correlation, out, gradient, detail | `sphere_pressure` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_ellipsoidal_head_thickness_u` | p, a, b, s, e, out, detail | `ellipsoidal_head_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_ellipsoidal_head_thickness_propagate` | values, std_devs, correlation, out, gradient, detail | `ellipsoidal_head_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_ellipsoidal_head_pressure_u` | t, a, b, s, e, out, detail | `ellipsoidal_head_pressure` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_ellipsoidal_head_pressure_propagate` | values, std_devs, correlation, out, gradient, detail | `ellipsoidal_head_pressure` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_conical_shell_thickness_u` | p, r, s, e, alpha, out, detail | `conical_shell_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_conical_shell_thickness_propagate` | values, std_devs, correlation, out, gradient, detail | `conical_shell_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_conical_shell_pressure_u` | t, r, s, e, alpha, out, detail | `conical_shell_pressure` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_conical_shell_pressure_propagate` | values, std_devs, correlation, out, gradient, detail | `conical_shell_pressure` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_flat_circular_cover_thickness_u` | p, a, s, e, nu, edge, out, detail | `flat_circular_cover_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_flat_circular_cover_thickness_propagate` | values, std_devs, correlation, edge, out, gradient, detail | `flat_circular_cover_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_flat_circular_cover_pressure_u` | t, a, s, e, nu, edge, out, detail | `flat_circular_cover_pressure` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_flat_circular_cover_pressure_propagate` | values, std_devs, correlation, edge, out, gradient, detail | `flat_circular_cover_pressure` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_ellipsoidal_head_stresses_u` | p, a, b, t, outputs, detail | `ellipsoidal_head_stresses` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_ellipsoidal_head_stresses_propagate` | values, std_devs, correlation, outputs, gradient, detail | `ellipsoidal_head_stresses` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_conical_shell_stresses_u` | p, r, t, alpha, outputs, detail | `conical_shell_stresses` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_conical_shell_stresses_propagate` | values, std_devs, correlation, outputs, gradient, detail | `conical_shell_stresses` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_opening_area_balance_u` | d, t_r, t, width, t_n, t_rn, height, extra, outputs, detail | `opening_area_balance` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_opening_area_balance_propagate` | values, std_devs, correlation, outputs, gradient, detail | `opening_area_balance` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_flange_bolt_loads_u` | g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress, outputs, detail | `flange_bolt_loads` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_flange_bolt_loads_propagate` | values, std_devs, correlation, outputs, gradient, detail | `flange_bolt_loads` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_external_collapse_long_u` | e, nu, t, d, out, detail | `external_collapse_long` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_external_collapse_long_propagate` | values, std_devs, correlation, out, gradient, detail | `external_collapse_long` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_external_collapse_finite_u` | e, nu, t, d, length, out, detail | `external_collapse_finite` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_external_collapse_finite_propagate` | values, std_devs, correlation, out, gradient, detail | `external_collapse_finite` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_external_strain_factor_u` | nu, d, t, length, out, detail | `external_strain_factor` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_external_strain_factor_propagate` | values, std_devs, correlation, out, gradient, detail | `external_strain_factor` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_autofrettage_pressure_u` | r_i, r_o, c, sy, criterion, out, detail | `autofrettage_pressure` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_autofrettage_pressure_propagate` | values, std_devs, correlation, criterion, out, gradient, detail | `autofrettage_pressure` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_full_yield_pressure_u` | r_i, r_o, sy, criterion, out, detail | `full_yield_pressure` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_full_yield_pressure_propagate` | values, std_devs, correlation, criterion, out, gradient, detail | `full_yield_pressure` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_autofrettage_residual_stresses_u` | r_i, r_o, c, sy, criterion, r, outputs, detail | `autofrettage_residual_stresses` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_autofrettage_residual_stresses_propagate` | values, std_devs, correlation, criterion, outputs, gradient, detail | `autofrettage_residual_stresses` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_thick_cylinder_thermal_stress_u` | e, alpha, nu, r_i, r_o, dt, r, outputs, detail | `thick_cylinder_thermal_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_thick_cylinder_thermal_stress_propagate` | values, std_devs, correlation, outputs, gradient, detail | `thick_cylinder_thermal_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_pressure_thickness_u` | p, d_o, s, out, detail | `pipe_pressure_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_pressure_thickness_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_pressure_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_pressure_thickness_simple_u` | p, d_o, s, out, detail | `pipe_pressure_thickness_simple` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_pressure_thickness_simple_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_pressure_thickness_simple` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_pressure_from_thickness_u` | t, d_o, s, out, detail | `pipe_pressure_from_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_pressure_from_thickness_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_pressure_from_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_thickness_with_allowances_u` | t, c, out, detail | `pipe_thickness_with_allowances` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_thickness_with_allowances_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_thickness_with_allowances` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_order_thickness_u` | t_m, tol, out, detail | `pipe_order_thickness` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_order_thickness_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_order_thickness` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_bending_stress_u` | m_in, m_out, i_in, i_out, z, out, detail | `pipe_bending_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_bending_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_bending_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_torsion_stress_u` | m_t, z, out, detail | `pipe_torsion_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_torsion_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_torsion_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_displacement_stress_u` | s_a, s_b, s_t, out, detail | `pipe_displacement_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_displacement_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_displacement_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_sustained_stress_u` | p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z, out, detail | `pipe_sustained_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_sustained_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `pipe_sustained_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_saddle_longitudinal_stress_u` | m, r, t, k1, out, detail | `saddle_longitudinal_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_saddle_longitudinal_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `saddle_longitudinal_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_saddle_shear_stress_u` | v, r, t, out, detail | `saddle_shear_stress` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_saddle_shear_stress_propagate` | values, std_devs, correlation, out, gradient, detail | `saddle_shear_stress` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_sustained_check_u` | s_l, s_h, outputs, detail | `pipe_sustained_check` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_pipe_sustained_check_propagate` | values, std_devs, correlation, outputs, gradient, detail | `pipe_sustained_check` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_saddle_bending_moments_u` | q, l, r, h, a, outputs, detail | `saddle_bending_moments` with uncertainty: one rm_pressure_measured for each input. |
| `rm_pressure_saddle_bending_moments_propagate` | values, std_devs, correlation, outputs, gradient, detail | `saddle_bending_moments` with the gradient: values, standard deviations and an optional correlation matrix. |
| `rm_pressure_pipe_pressure_thickness_batch` | p, d_o, s, n, out, bad_index, detail | Batch `pipe_pressure_thickness`: inputs in Pa, m, Pa; results in m. |
| `rm_pressure_pipe_pressure_thickness_simple_batch` | p, d_o, s, n, out, bad_index, detail | Batch `pipe_pressure_thickness_simple`: inputs in Pa, m, Pa; results in m. |
| `rm_pressure_pipe_bending_stress_batch` | m_in, m_out, i_in, i_out, z, n, out, bad_index, detail | Batch `pipe_bending_stress`: inputs in N m, N m, factors, factors, m^3; results in Pa. |
| `rm_pressure_pipe_displacement_stress_batch` | s_a, s_b, s_t, n, out, bad_index, detail | Batch `pipe_displacement_stress`: inputs in Pa; results in Pa. |
| `rm_pressure_saddle_shear_stress_batch` | v, r, t, n, out, bad_index, detail | Batch `saddle_shear_stress`: inputs in N, m, m; results in Pa. |
| `rm_pressure_saddle_longitudinal_stress_batch` | m, r, t, k1, n, out, bad_index, detail | Batch `saddle_longitudinal_stress`: inputs in N m, m, m, factor; results in Pa. |
| `rm_pressure_cylinder_thickness_hoop_batch` | p, r, s, e, n, out, bad_index, detail | Batch `cylinder_thickness_hoop`: inputs in Pa, m, Pa, joint factor; results in m. |
| `rm_pressure_cylinder_pressure_hoop_batch` | t, r, s, e, n, out, bad_index, detail | Batch `cylinder_pressure_hoop`: inputs in m, m, Pa, joint factor; results in Pa. |
<!-- functions:end -->

## Release notes

- Version 0.1.0: first COBOL package. It has the plain, `_u` and `_propagate` calls and the settings calls.
  The tests are `cobol/tests/test_*.cob`.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
