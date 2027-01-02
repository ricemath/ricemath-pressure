<!-- user-page -->
# Blood

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

**Languages:**

Blood itself is pre-alpha, changes often and is not for production use; this package is tested with
Blood 0.0.25 only.

Formulas for pressure vessels, thick cylinders and process piping, written natively in Blood (`f64`
only, zero dependencies, `caps: []`). It calls no C library and no Rust library. Units are SI
(Pa, m, N, rad, K). This is a calculation aid, not a code check. The source folder is
[`blood/pressure/`](https://github.com/ricemath/ricemath-pressure/tree/main/blood/pressure).

## Install

Blood has no package registry. Add the package from Git with `blood pkg add`, giving the Git
address, a tag or a full 40-character commit SHA, and `--path blood/pressure` (see
`blood guide packages`):

```sh
blood pkg add github:ricemath/ricemath-pressure@<40-hex-commit-sha> --path blood/pressure
```

With a full Git URL, pass one of `--rev`, `--tag` or `--branch` alongside `--path blood/pressure`:

```sh
blood pkg add https://github.com/ricemath/ricemath-pressure.git --rev <40-hex-commit-sha> --path blood/pressure
```

Or add the dependency in `package.blood` with `.Git { url, rev, path: "blood/pressure" }` (or `tag`
when a release tag exists) and run `blood pkg lock`. Inside a workspace with a local checkout, you
can also add the folder by path (`blood pkg add ../ricemath-pressure/blood/pressure`).

## Example

```blood
namespace example

/// Calculate a cylinder wall thickness, size a pipe wall, and handle an input error.
pub fn main() fails { ricemath_pressure.Error, std.sys.IoError } {
    provide { std.sys.Host } {
        // Cylinder wall thickness for 2 MPa internal pressure, 0.5 m inner radius,
        // 137.9 MPa permitted stress and joint efficiency 1.0 (all SI: Pa, m).
        let t_cyl = ricemath_pressure.thickness.cylinder_thickness_hoop(
            2.0e6, 0.5, 137.9e6, 1.0,
        )?
        std.sys.Stdio.write_out("cylinder wall: $t_cyl m\n")?

        // Pipe wall selection: pressure thickness, corrosion allowance (3 mm), mill tolerance (12.5%).
        let t_pipe = ricemath_pressure.piping.pipe_pressure_thickness(
            5.0e6, 0.2191, 137.9e6,
        )?
        let t_allow = ricemath_pressure.piping.pipe_thickness_with_allowances(t_pipe, 0.003)?
        let t_order = ricemath_pressure.piping.pipe_order_thickness(t_allow, 0.125)?
        std.sys.Stdio.write_out("pipe order wall: $t_order m\n")?

        // A wrong input fails with ricemath_pressure.Error; catch it with `try`.
        let bad: Result<f64, ricemath_pressure.Error> =
            try ricemath_pressure.thickness.cylinder_thickness_hoop(-1.0, 0.5, 137.9e6, 1.0)
        match bad {
            .Ok(_) => std.sys.Stdio.write_out("unexpected ok\n")?,
            .Err(e) => std.sys.Stdio.write_out("error: ${e.message()}\n")?,
        }
    }
}
```

The workspace member [`blood/example/`](https://github.com/ricemath/ricemath-pressure/tree/main/blood/example)
runs this program (`blood build example.main -o ./example && ./example`). The output is:

```text
cylinder wall: 0.007304988866867598 m
pipe order wall: 0.00788870114076275 m
error: argument `p` is outside its range
```

## Errors

Plain calculation functions fail with `ricemath_pressure.Error`:

- `.OutOfRange { argument }`: an input is outside its valid domain (or not finite).
- `.NotFinite { argument }`: the computed value or gradient is not finite.
- `.BadSetting { setting }`: a setting value is not valid.

Call `e.message()` to get the plain-text message, or catch a failing call into a `Result` with
`try` and `match` on `.Ok` / `.Err(e)`.

Other modules have their own error types, each with `.message()`:

- `ricemath_pressure.uncertain.UncertainError`: `.BadStdDev { input }`, `.BadCorrelation { reason }`,
  `.Unavailable(Unavailable)`, or `.Plain(ricemath_pressure.Error)`.
- `ricemath_pressure.batch.BatchError`: `.LengthMismatch { name, got, expected }` when input or
  output slices differ in length; per-element failures return `.Some(ElementError { index, error })`.
- `ricemath_pressure.config.ConfigError`: carries `kind: ConfigErrorKind`, `line`, `key`, and
  `detail` for YAML and environment configuration parsing.

## Functions

All inputs and outputs use SI units (Pa, m, N, rad, K) unless noted. Each function lives in its
`ricemath_pressure.<module>` namespace.

### Module `ricemath_pressure.thickness`

| Function | Inputs, units and result |
|---|---|
| `cylinder_thickness_hoop(p, r, s, e)` | thickness in m with the Lame hoop stress at the bore equal to `s e`; `p`, `s` in Pa, `r` in m, `e` in (0, 1] |
| `cylinder_pressure_hoop(t, r, s, e)` | pressure in Pa of a cylinder wall `t` in m for the hoop stress limit (`r` in m, `s` in Pa, `e` in (0, 1]) |
| `cylinder_thickness_axial(p, r, s, e)` | thickness in m for the axial stress of a closed-end cylinder (`p`, `s` in Pa, `r` in m, `e` in (0, 1]) |
| `cylinder_pressure_axial(t, r, s, e)` | pressure in Pa for the axial stress of a closed-end cylinder (`t`, `r` in m, `s` in Pa, `e` in (0, 1]) |
| `sphere_thickness(p, r, s, e)` | thickness in m of a sphere or hemispherical head (`p`, `s` in Pa, `r` in m, `e` in (0, 1]) |
| `sphere_pressure(t, r, s, e)` | pressure in Pa of a sphere wall `t` in m (`r` in m, `s` in Pa, `e` in (0, 1]) |
| `ellipsoidal_head_stresses(p, a, b, t)` | crown, equator meridian and equator hoop stress in Pa (`EllipsoidalHeadStresses`; membrane theory, no bending at the joint; `p` in Pa, `a`, `b`, `t` in m) |
| `ellipsoidal_head_thickness(p, a, b, s, e)` | thickness in m of an ellipsoidal head for a limit on the largest stress in size (`p`, `s` in Pa, `a`, `b` in m) |
| `ellipsoidal_head_pressure(t, a, b, s, e)` | pressure in Pa of an ellipsoidal head of wall `t` in m (`a`, `b`, `t` in m, `s` in Pa) |
| `conical_shell_stresses(p, r, t, alpha)` | cone hoop and meridian stresses in Pa (`ConicalShellStresses`; `p` in Pa, `r`, `t` in m, `alpha` in rad) |
| `conical_shell_thickness(p, r, s, e, alpha)` | thickness in m of a cone (`p`, `s` in Pa, `r` in m, `alpha` in rad) |
| `conical_shell_pressure(t, r, s, e, alpha)` | pressure in Pa of a cone of wall `t` in m (`t`, `r` in m, `s` in Pa, `alpha` in rad) |
| `flat_circular_cover_thickness(p, a, s, e, nu, edge)` | thickness in m of a thin plate cover (`CoverEdge.Clamped` or `CoverEdge.FreeTurning`; `p`, `s` in Pa, `a` in m) |
| `flat_circular_cover_pressure(t, a, s, e, nu, edge)` | pressure in Pa of a thin plate cover of wall `t` in m (`t`, `a` in m, `s` in Pa) |
| `opening_area_balance(d, t_r, t, width, t_n, t_rn, height, extra)` | removed, shell, nozzle, extra and spare areas in m^2 and the difference (`OpeningBalance`; lengths in m, `extra` in m^2) |
| `flange_bolt_loads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress)` | operating, seating and governing load in N and the bolt area in m^2 (`FlangeBoltLoads`; `g`, `b` in m, stresses and `p` in Pa) |

### Module `ricemath_pressure.piping`

| Function | Inputs, units and result |
|---|---|
| `pipe_pressure_thickness(p, d_o, s)` | wall `d_o/2 (1 - sqrt((s-p)/(s+p)))` in m from the Lame hoop stress at the bore (`p`, `s` in Pa, `d_o` in m) |
| `pipe_pressure_thickness_simple(p, d_o, s)` | `p d_o / (2 s)` in m (`p`, `s` in Pa, `d_o` in m) |
| `pipe_pressure_from_thickness(t, d_o, s)` | pressure in Pa of a wall `t` in m (`d_o` in m, `s` in Pa) |
| `pipe_thickness_with_allowances(t, c)` | `t + c` in m (`t`, `c` in m) |
| `pipe_order_thickness(t_m, tol)` | `t_m / (1 - tol)` in m, the thickness to order for a mill tolerance `tol` (fraction in [0, 1)) |
| `pipe_bending_stress(m_in, m_out, i_in, i_out, z)` | `sqrt((i_in m_in)^2 + (i_out m_out)^2) / z` in Pa (moments in N m, `z` in m^3) |
| `pipe_torsion_stress(m_t, z)` | `M_t / (2 Z)` in Pa (`m_t` in N m, `z` in m^3) |
| `pipe_displacement_stress(s_a, s_b, s_t)` | `sqrt((abs(s_a) + s_b)^2 + 4 s_t^2)` in Pa (stresses in Pa) |
| `pipe_sustained_stress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)` | axial stress with the pressure force, then the same combination, in Pa (`p` in Pa, `d`, `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3) |
| `pipe_sustained_check(s_l, s_h)` | `SustainedCheck { ratio, margin }` (`s_l`, `s_h` in Pa; `ratio` no unit, `margin` in Pa) |
| `saddle_bending_moments(q, l, r, h, a)` | `SaddleMoments { midspan, saddle }` in N m (`q` in N, lengths in m) |
| `saddle_longitudinal_stress(m, r, t, k1)` | `M / (K1 pi R^2 t)` in Pa (`m` in N m, `r`, `t` in m, `k1` no unit) |
| `saddle_shear_stress(v, r, t)` | `V / (pi R t)` in Pa (`v` in N, `r`, `t` in m) |

### Module `ricemath_pressure.external`

| Function | Inputs, units and result |
|---|---|
| `external_collapse_long(e, nu, t, d)` | `2 E/(1 - nu^2) (t/D)^3` in Pa (`e` in Pa, `t`, `d` in m) |
| `external_collapse_finite(e, nu, t, d, length)` | formula [9] of report 385 (Windenburg and Trilling 1934) in Pa (`e` in Pa, `t`, `d`, `length` in m) |
| `external_collapse(e, nu, t, d, length)` | the larger of the two in Pa, and `CollapseMode` (`LongTube` or `FiniteLength`) in `ExternalCollapse` |
| `external_strain_factor(nu, d, t, length)` | `p_cr D/(2 t E)`, derived (no unit; `d`, `t`, `length` in m); it is not a value of a code chart |

### Module `ricemath_pressure.limit`

| Function | Inputs, units and result |
|---|---|
| `largest_unsupported_length(p, e, nu, t, d, design_factor)` | `LengthLimit.Length(m)` or `LengthLimit.AnyLength` (`p`, `e` in Pa, `t`, `d` in m) |
| `autofrettage_pressure(r_i, r_o, c, sy, criterion)` | pressure in Pa that brings the plastic zone to radius `c` (radii in m, `sy` in Pa, `Criterion.VonMises` or `Criterion.Tresca`) |
| `autofrettage_residual_stresses(r_i, r_o, c, sy, criterion, r)` | residual radial and hoop stress in Pa and `bore_reyields` flag (`AutofrettageResidual`; radii in m, `sy` in Pa) |
| `full_yield_pressure(r_i, r_o, sy, criterion)` | `2 k Sy ln(r_o/r_i)` in Pa (radii in m, `sy` in Pa); it is **not** a burst pressure |
| `thick_cylinder_thermal_stress(e, alpha, nu, r_i, r_o, dt, r)` | radial, hoop and axial stress in Pa (`ThermalStresses`; `e` in Pa, `alpha` in 1/K, `dt` in K, radii in m) |

### Module `ricemath_pressure.batch`

Each batch call takes equal-length `[f64]` input slices and writes into `mut out: [f64]`, returning
`Option<ElementError>` and failing with `BatchError` on length mismatch.

| Function | Plain function |
|---|---|
| `batch_kernel()` | returns `"scalar"` (name of the active batch kernel) |
| `pipe_pressure_thickness_batch(p, d_o, s, mut out)` | `pipe_pressure_thickness` |
| `pipe_pressure_thickness_simple_batch(p, d_o, s, mut out)` | `pipe_pressure_thickness_simple` |
| `pipe_bending_stress_batch(m_in, m_out, i_in, i_out, z, mut out)` | `pipe_bending_stress` |
| `pipe_displacement_stress_batch(s_a, s_b, s_t, mut out)` | `pipe_displacement_stress` |
| `saddle_shear_stress_batch(v, r, t, mut out)` | `saddle_shear_stress` |
| `saddle_longitudinal_stress_batch(m, r, t, k1, mut out)` | `saddle_longitudinal_stress` |
| `cylinder_thickness_hoop_batch(p, r, s, e, mut out)` | `cylinder_thickness_hoop` |
| `cylinder_pressure_hoop_batch(t, r, s, e, mut out)` | `cylinder_pressure_hoop` |

### Modules `exact`, `uncertain`, `settings`, `config`

| Function | Inputs, units and result |
|---|---|
| `ricemath_pressure.exact.fraction(num, den)` | `Option<f64>` nearest to `num / den`; `.None` for `den < 1` or a part above `2^53` |
| `ricemath_pressure.uncertain.Measured.new(value, std_dev)` | measured value with finite non-negative standard deviation (fails with `UncertainError`) |
| `ricemath_pressure.uncertain.Measured.exact(value)` | exact measured value (standard deviation 0) |
| `ricemath_pressure.uncertain.Measured.value(m)`, `Measured.std_dev(m)` | read value and standard deviation of a `Measured` |
| `ricemath_pressure.uncertain.linear_from_log10(value_dex)` | `(value, low, high)` from a log10 value with standard deviation in dex |
| `ricemath_pressure.uncertain.log10_from_linear(value, std_dev)` | `Measured` in log10 (dex) from positive linear value and non-negative standard deviation |
| `ricemath_pressure.settings.Constants.codata2022()`, `Constants.by_key(key)` | physical constants set (`CODATA 2022`) |
| `ricemath_pressure.settings.Settings.new()`, `info()`, `get(s, key)`, `set(mut s, key, move value)`, `set_fraction(mut s, key, num, den)`, `set_named(mut s, key, set_key)`, `validate(s)`, `named_set_value(set_key, name)` | inspect, update and validate library settings and named sets |
| `ricemath_pressure.config.apply_yaml(mut settings, text)`, `apply_env_text(mut settings, text)`, `apply_env_var(mut settings, name, value)`, `from_yaml(text)`, `yaml(settings)`, `fingerprint(settings)` | load, format and fingerprint `Settings` from YAML or environment variables |

Not in this language: `apply_text` (`// Not ported:` in `config.blood`: generic over a Rust `Source` trait, replaced by a `yaml` flag); `from_parts` (`// Not ported:` in `uncertain.blood`: crate-private helper, unused by ported functions); `external_collapse_long_u`, `external_collapse_long_propagate`, `external_collapse_finite_u`, `external_collapse_finite_propagate`, `external_collapse_u`, `external_strain_factor_u`, `external_strain_factor_propagate` (`// Not ported:` in `external.blood`: need the uncertainty propagation engine of `src/cylinder.rs`); `largest_unsupported_length_u`, `autofrettage_pressure_u`, `autofrettage_pressure_propagate`, `full_yield_pressure_u`, `full_yield_pressure_propagate`, `autofrettage_residual_stresses_u`, `autofrettage_residual_stresses_propagate`, `thick_cylinder_thermal_stress_u`, `thick_cylinder_thermal_stress_propagate` (`// Not ported:` in `limit.blood`: need the uncertainty propagation engine of `src/cylinder.rs`); `src/cylinder.rs` functions and their uncertainty forms (`thin_wall_membrane_stresses`, `thin_wall_membrane_stresses_u`, `thin_wall_membrane_stresses_propagate`, `thin_wall_required_thickness`, `thin_wall_required_thickness_u`, `thin_wall_required_thickness_propagate`, `lame_radial_stress`, `lame_radial_stress_u`, `lame_radial_stress_propagate`, `lame_hoop_stress`, `lame_hoop_stress_u`, `lame_hoop_stress_propagate`, `thick_cylinder_axial_stress`, `thick_cylinder_axial_stress_u`, `thick_cylinder_axial_stress_propagate`, `lame_radial_displacement`, `lame_radial_displacement_u`, `lame_radial_displacement_propagate`, `thick_cylinder_bore_check`, `thick_cylinder_bore_check_u`, `thick_cylinder_bore_check_propagate`, `thick_sphere_stresses`, `thick_sphere_stresses_u`, `thick_sphere_stresses_propagate`, `compound_cylinder_interface_pressure`, `compound_cylinder_interface_pressure_u`, `compound_cylinder_interface_pressure_propagate`, `compound_cylinder_stresses`, `compound_cylinder_stresses_u`, `compound_cylinder_stresses_propagate`); `src/thickness.rs` uncertainty forms (`cylinder_thickness_hoop_u`, `cylinder_thickness_hoop_propagate`, `cylinder_pressure_hoop_u`, `cylinder_pressure_hoop_propagate`, `cylinder_thickness_axial_u`, `cylinder_thickness_axial_propagate`, `cylinder_pressure_axial_u`, `cylinder_pressure_axial_propagate`, `sphere_thickness_u`, `sphere_thickness_propagate`, `sphere_pressure_u`, `sphere_pressure_propagate`, `ellipsoidal_head_stresses_u`, `ellipsoidal_head_stresses_propagate`, `ellipsoidal_head_thickness_u`, `ellipsoidal_head_thickness_propagate`, `ellipsoidal_head_pressure_u`, `ellipsoidal_head_pressure_propagate`, `conical_shell_stresses_u`, `conical_shell_stresses_propagate`, `conical_shell_thickness_u`, `conical_shell_thickness_propagate`, `conical_shell_pressure_u`, `conical_shell_pressure_propagate`, `flat_circular_cover_thickness_u`, `flat_circular_cover_thickness_propagate`, `flat_circular_cover_pressure_u`, `flat_circular_cover_pressure_propagate`, `opening_area_balance_u`, `opening_area_balance_propagate`, `flange_bolt_loads_u`, `flange_bolt_loads_propagate`); `src/piping.rs` uncertainty forms (`pipe_pressure_thickness_u`, `pipe_pressure_thickness_propagate`, `pipe_pressure_thickness_simple_u`, `pipe_pressure_thickness_simple_propagate`, `pipe_pressure_from_thickness_u`, `pipe_pressure_from_thickness_propagate`, `pipe_thickness_with_allowances_u`, `pipe_thickness_with_allowances_propagate`, `pipe_order_thickness_u`, `pipe_order_thickness_propagate`, `pipe_bending_stress_u`, `pipe_bending_stress_propagate`, `pipe_torsion_stress_u`, `pipe_torsion_stress_propagate`, `pipe_displacement_stress_u`, `pipe_displacement_stress_propagate`, `pipe_sustained_stress_u`, `pipe_sustained_stress_propagate`, `pipe_sustained_check_u`, `pipe_sustained_check_propagate`, `saddle_bending_moments_u`, `saddle_bending_moments_propagate`, `saddle_longitudinal_stress_u`, `saddle_longitudinal_stress_propagate`, `saddle_shear_stress_u`, `saddle_shear_stress_propagate`).

## Release notes

- 0.1.0: first native Blood release, tested with Blood 0.0.25 only. Includes `exact`, `error`,
  `uncertain`, `settings`, `config`, `batch`, `thickness`, `piping`, `external` and `limit` plain
  functions with no C or Rust library linkage.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
