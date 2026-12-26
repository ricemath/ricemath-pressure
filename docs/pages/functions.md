# Functions and types

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/under-construction.md#vb)


The formulas of the library are added version by version. This page lists the types that all functions use and then the functions of each module.

| Type | Use |
|---|---|
| `Error` | the plain error: `OutOfRange`, `NotFinite`, `BadSetting`; each names the argument or setting |
| `Measured<f64>` | a value with a standard deviation (`new`, `exact`, `value`, `std_dev`); 0 means exact |
| `Uncertain<T>` | a result with `value`, `std_dev` and an optional `Warning` |
| `Warning`, `WarningKind` | `NearLimit` or `OutsideCalibration`, with the input name |
| `Unavailable`, `Field<T>` | an output that cannot be given, with the reason |
| `UncertainError` | the error of the calls with uncertainty |
| `Propagated<T, N>` | a result with its gradient |
| `Budget<T>` | the parts of an estimate: inputs, settings, scatter and total |
| `linear_from_log10`, `log10_from_linear` | change between a value in log10 (dex) and a linear value |
| `exact::fraction` | the `f64` nearest to a fraction of two integers; `None` for a denominator below 1 or a part above 2^53 |
| `Settings`, `Constants` | the settings and the physical constants; see `settings.md` |

```rust
use ricemath_pressure::uncertain::{linear_from_log10, Measured};
let (value, low, high) = linear_from_log10(Measured::new(2.0, 0.1).unwrap());
assert!(low < value && value < high);
```

## Module `cylinder`: thin and thick cylinders, spheres and shrink fits

These functions give the stresses and the wall movement of a cylinder or a sphere under inner and outer
pressure. A student or an engineer uses them to check one wall, to compare the thin-wall rule with the
exact thick-wall result, or to size a shrink fit. Units are SI (Pa, m); a tension is positive; `EndCondition`
is `Open`, `Closed` or `PlaneStrain`. No function uses a setting, so there are no `_with` forms. Each function
has the plain call, a `_u` form (inputs as `Measured`) and a `_propagate` form (values, standard deviations,
optional correlation matrix, and the gradient).

| Function | Gives |
|---|---|
| `thin_wall_membrane_stresses(p, r, t, shape, ends)` | hoop, axial and mean radial stress of a thin wall |
| `thin_wall_required_thickness(p, r, sigma_allow, joint_efficiency, shape)` | `p r / (eff s)` or `p r / (2 eff s)` |
| `lame_radial_stress(p_i, p_o, r_i, r_o, r)`, `lame_hoop_stress(...)` | Lame stresses of a thick cylinder at radius `r` |
| `thick_cylinder_axial_stress(p_i, p_o, r_i, r_o, nu, ends)` | axial stress for each end condition |
| `lame_radial_displacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends)` | radial movement `u` in m |
| `thick_cylinder_bore_check(p_i, p_o, r_i, r_o, nu, sy, ends)` | stresses at the bore, von Mises, Tresca and `n = Sy / von Mises` |
| `thick_sphere_stresses(p_i, p_o, r_i, r_o, r)` | radial and hoop stress of a thick sphere |
| `compound_cylinder_interface_pressure(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer)` | contact pressure of a shrink fit (open ends) |
| `compound_cylinder_stresses(delta, p_i, p_o, r_i, r_c, r_o, ...materials..., r)` | fit stress plus the stress of `p_i` and `p_o`; one material when a pressure is not 0 |

The membrane formulas are also in the library `ricemath-plates-shells`; here they are written again with
no dependency. For a thick wall the thin hoop stress at the mean radius is too high by the fraction
`1 / (1 - e - e^2/2 + e^4/2) - 1` with `e = t / (2 r)`: 0.05 percent at `t/r = 0.001`, 5.4 percent at 0.1.
A function with several outputs returns a struct (`Membrane`, `ThickSphere`, `BoreCheck`,
`CompoundStresses`); its `_u` and `_propagate` forms give a `Field` for each output, and `Unavailable` where
a derivative does not exist (von Mises stress 0, a tie of two principal stresses for the Tresca stress).
`r_o^2 - r_i^2` is computed as `(r_o - r_i)(r_o + r_i)`, so a thin wall keeps its digits. `thick_cylinder_axial_stress`
checks `nu` for every end condition, but uses it for plane strain only. In `compound_cylinder_stresses` the derivative
for `r_c` has a seam at `r = r_c` (the point belongs to the inner part).

```rust
use ricemath_pressure::cylinder::{thick_cylinder_bore_check_u, EndCondition};
use ricemath_pressure::Measured;
// Bore of a thick cylinder: r_i 50 mm, r_o 100 mm, p_i 50 MPa +/- 1 MPa, closed ends, Sy 400 MPa.
let m = |x| Measured::exact(x);
let c = thick_cylinder_bore_check_u(Measured::new(50e6, 1e6).unwrap(), m(0.0), m(0.05), m(0.1), m(0.3), m(400e6), EndCondition::Closed).unwrap();
// hoop 83.33 MPa +/- 1.67 MPa; von Mises 115.47 MPa +/- 2.31 MPa; n = 3.46 +/- 0.07
let vm = c.von_mises.unwrap();
assert!((vm.value - 115.47e6).abs() < 1e4 && (vm.std_dev - 2.309e6).abs() < 1e4);
```

### When not to use this

Do not use these functions for a vessel with openings, supports, cracks or creep, or for a real vessel
design. The governing code and a licensed engineer decide.

## Module `thickness`

This is a calculation aid. It does not show that a vessel meets a code.

The module gives the wall thickness of a cylinder, a sphere, an ellipsoidal head, a cone and a flat cover for a pressure, and the pressure for a thickness. It also gives the area balance of an opening and the loads of flange bolts. A person who sizes a vessel wall by hand needs it. The Go library has all these functions (see `go/README.md`). Each formula is derived from mechanics (Lame, membrane theory, thin plate theory, balance of forces); no rule of a code is used. `s` is the largest permitted stress in Pa and `e` a weld efficiency above 0 and at most 1; both are arguments with no default. The corrosion allowance is not added.

| Function | Result |
|---|---|
| `cylinder_thickness_hoop(p, r, s, e)`, `cylinder_pressure_hoop(t, r, s, e)` | thickness in m with the Lame hoop stress at the bore equal to `s e`; and the inverse |
| `cylinder_thickness_axial(p, r, s, e)`, `cylinder_pressure_axial(t, r, s, e)` | the same for the axial stress of a closed-end cylinder |
| `sphere_thickness(p, r, s, e)`, `sphere_pressure(t, r, s, e)` | the same for a sphere or hemispherical head |
| `ellipsoidal_head_stresses(p, a, b, t)` | crown, equator meridian and equator hoop stress in Pa (membrane theory, no bending at the joint) |
| `ellipsoidal_head_thickness(p, a, b, s, e)`, `ellipsoidal_head_pressure(t, a, b, s, e)` | thickness or pressure for a limit on the largest of these stresses in size |
| `conical_shell_stresses(p, r, t, alpha)`, `conical_shell_thickness(p, r, s, e, alpha)`, `conical_shell_pressure(t, r, s, e, alpha)` | cone stresses (hoop and meridian), thickness and pressure; `alpha` in rad |
| `flat_circular_cover_thickness(p, a, s, e, nu, edge)`, `flat_circular_cover_pressure(t, a, s, e, nu, edge)` | thin plate cover, `CoverEdge::Clamped` or `CoverEdge::FreeTurning` |
| `opening_area_balance(d, t_r, t, width, t_n, t_rn, height, extra)` | removed, shell, nozzle, extra and spare areas in m^2 and the difference |
| `flange_bolt_loads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress)` | operating, seating and governing load in N and the bolt area in m^2 |

Each function has the plain call, `name_u` (inputs `Measured<f64>`) and `name_propagate` (values, standard deviations, correlation, gradient). There are no `_with` forms: no function uses a setting. A pressure that no wall can carry (`p >= s e` for a cylinder hoop, `p >= 2 s e` for a sphere) is an `OutOfRange` error. A torispherical head needs a knuckle factor that has no public source here; it is not in the module.

```rust
use ricemath_pressure::thickness::{cylinder_thickness_hoop, cylinder_thickness_hoop_u};
use ricemath_pressure::Measured;
// R = 500 mm, S = 138 MPa, E = 0.85, P = 2 MPa.
let t = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap(); // 8.599 mm
// With P = 2 MPa +/- 0.1 MPa and R = 500 mm +/- 1 mm: t = 8.599 mm +/- 0.434 mm.
let u = cylinder_thickness_hoop_u(Measured::new(2e6, 1e5).unwrap(), Measured::new(0.5, 1e-3).unwrap(),
    Measured::exact(138e6), Measured::exact(0.85)).unwrap();
assert_eq!(u.value, t);
assert!((u.std_dev - 0.434e-3).abs() < 1e-6);
```

### When not to use this

Do not use these functions as proof that a vessel meets a code, for external pressure, or for a vessel with fatigue load. Bending near the joint of a head or cone and the effect of a nozzle load are not in them.

## Module `external`: collapse of a shell under external pressure

These functions give the elastic collapse pressure of a long or a finite cylindrical shell under external
pressure, and the hoop strain at that pressure. A student or an engineer uses them to compare a tube with its
buckling limit before looking at a full analysis. Units are SI (Pa, m); `d` is the diameter to the neutral
axis. No function uses a setting, so there are no `_with` forms. Each real function has the plain call, `_u`
and `_propagate`; `external_collapse` returns a value and the formula that governs, so it has the plain call only.

| Function | Gives |
|---|---|
| `external_collapse_long(e, nu, t, d)` | `2 E/(1 - nu^2) (t/D)^3` in Pa |
| `external_collapse_finite(e, nu, t, d, length)` | formula [9] of report 385 (Windenburg and Trilling 1934) in Pa |
| `external_collapse(e, nu, t, d, length)` | the larger of the two, and `CollapseMode` (`LongTube` or `FiniteLength`) |
| `external_strain_factor(nu, d, t, length)` | `p_cr D/(2 t E)`, derived; it is not a value of a code chart |

```rust
use ricemath_pressure::external::{external_collapse_long, external_collapse_long_u};
use ricemath_pressure::Measured;
let p = external_collapse_long(200e9, 0.3, 0.01, 1.0).unwrap();
assert!((p - 439_560.44).abs() < 0.01);
let m = |v, s| Measured::new(v, s).unwrap();
let u = external_collapse_long_u(m(200e9, 0.0), m(0.3, 0.0), m(0.01, 1e-4), m(1.0, 2e-3)).unwrap();
assert!((u.std_dev - 13_448.0).abs() < 1.0); // 439 560 Pa, standard deviation 13 450 Pa
```

When not to use this: a dent, an out-of-round shell, a shell that yields before it buckles, a real safety limit
(the formulas give an elastic limit of a perfect shell), or a stiffened shell without tests.

## Module `limit`: length limit, autofrettage, full yield and thermal stress

These functions give the longest unsupported length for an external pressure, the pressure and the residual
stresses of autofrettage of a thick cylinder, the pressure of full yield, and the thermal stress of a thick
cylinder. A designer of a high-pressure vessel uses them for a first estimate. `Criterion` is `Tresca` or
`VonMisesClosedEnds` (a wall that does not get longer). The material is elastic and perfectly plastic.

| Function | Gives |
|---|---|
| `largest_unsupported_length(p, e, nu, t, d, design_factor)` | `LengthLimit::Length(m)` or `AnyLength`; plain call only |
| `autofrettage_pressure(r_i, r_o, c, sy, criterion)` | pressure that brings the plastic zone to radius `c` |
| `autofrettage_residual_stresses(r_i, r_o, c, sy, criterion, r)` | residual radial and hoop stress; `bore_reyields` flag |
| `full_yield_pressure(r_i, r_o, sy, criterion)` | `2 k Sy ln(r_o/r_i)`; it is **not** a burst pressure |
| `thick_cylinder_thermal_stress(e, alpha, nu, r_i, r_o, dt, r)` | radial, hoop and axial stress |

```rust
use ricemath_pressure::limit::{autofrettage_pressure_u, Criterion};
use ricemath_pressure::Measured;
let m = |v, s| Measured::new(v, s).unwrap();
let u = autofrettage_pressure_u(m(0.1, 0.0), m(0.2, 0.0), m(0.15, 0.002), m(700e6, 20e6), Criterion::Tresca).unwrap();
assert!(u.value > 0.0 && u.std_dev > 0.0);
```

When not to use this: a real safety limit, a gun or a high-pressure vessel without tests, a dent or an out-of-round
shell, a material that hardens or has the Bauschinger effect (the residual stress is then different), or a burst
estimate of a real metal (no formula is given).

## Module `piping`: pipe wall thickness, pipe stresses and vessels on two saddles

This module gives the wall thickness of a straight pipe for an internal pressure, the stresses in a pipe section from
pressure, force, bending and torsion, and the bending moments of a horizontal vessel on two saddles. Piping and vessel
engineers use it to check one number, and students use it to see how the equations are built. No setting is used, so
there are no `_with` forms. The stress intensification factors are arguments: no table is in the library.

| Function | Gives |
|---|---|
| `pipe_pressure_thickness(p, d_o, s)` | wall `d_o/2 (1 - sqrt((s-p)/(s+p)))` from the Lame hoop stress at the bore |
| `pipe_pressure_thickness_simple(p, d_o, s)` | `p d_o / (2 s)`; too large by about `p/(2 s)` (relative) |
| `pipe_pressure_from_thickness(t, d_o, s)` | the pressure of a wall |
| `pipe_thickness_with_allowances(t, c)` | `t + c` |
| `pipe_order_thickness(t_m, tol)` | `t_m / (1 - tol)`, the thickness to order for a mill tolerance |
| `pipe_bending_stress(m_in, m_out, i_in, i_out, z)` | `sqrt((i_in m_in)^2 + (i_out m_out)^2) / z` |
| `pipe_torsion_stress(m_t, z)` | `M_t / (2 Z)` |
| `pipe_displacement_stress(s_a, s_b, s_t)` | `sqrt((abs(s_a) + s_b)^2 + 4 s_t^2)` |
| `pipe_sustained_stress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)` | axial stress with the pressure force, then the same combination |
| `pipe_sustained_check(s_l, s_h)` | `SustainedCheck { ratio, margin }` |
| `saddle_bending_moments(q, l, r, h, a)` | `SaddleMoments { midspan, saddle }` in N m |
| `saddle_longitudinal_stress(m, r, t, k1)` | `M / (K1 pi R^2 t)`; `k1` is an argument |
| `saddle_shear_stress(v, r, t)` | `V / (pi R t)` |

Worked example: a pipe of outer diameter 219.1 mm for 5 MPa with a permitted stress of 138 MPa, with the standard deviations of the inputs.

```rust
use ricemath_pressure::piping::{pipe_pressure_thickness, pipe_pressure_thickness_u};
use ricemath_pressure::Measured;
let m = |v, s| Measured::new(v, s).unwrap();
let t = pipe_pressure_thickness(5e6, 0.2191, 138e6).unwrap();          // 3.8998 mm
let u = pipe_pressure_thickness_u(m(5e6, 1e5), m(0.2191, 5e-4), m(138e6, 3e6)).unwrap();
assert_eq!(u.value, t);
assert!(u.std_dev > 0.0 && u.std_dev < 1e-4);                           // about 0.08 mm
```

The result is the thickness for the stress only. Add the allowances with `pipe_thickness_with_allowances` and order the thickness with `pipe_order_thickness`.
The factors of the two-saddle method for a shell without stiffeners and the stress at the saddle horn are not in the library.

### When not to use this

A piping system that needs a flexibility analysis and the governing code: the functions check one section from loads that you give, they do not find the loads.
Also not for a shell that needs the stress at the saddle horn, for a thick wall with `p / s` near 1, or for a safety limit.

## Module `batch`: slices in, a slice out

A batch call takes one slice for each input and writes the results into a slice of the caller, for a table of loads or sizes or a Monte Carlo sample. Element `i` of the result has the same bits as the plain function called with element `i` of each input. The calls allocate no memory. Each returns `Result<Option<ElementError>, BatchError>`: a slice with a length other than that of `out` is a `BatchError::LengthMismatch` and nothing is written; an element with an invalid input gets NaN, the others are still computed, and the first bad index and the error of the plain function come back in `Ok(Some(..))`. `batch_kernel()` returns `"scalar"`. No function uses a setting, so there is no `_with` form.

| Function | Plain function |
|---|---|
| `pipe_pressure_thickness_batch(p, d_o, s, out)` | `pipe_pressure_thickness` |
| `pipe_pressure_thickness_simple_batch(p, d_o, s, out)` | `pipe_pressure_thickness_simple` |
| `pipe_bending_stress_batch(m_in, m_out, i_in, i_out, z, out)` | `pipe_bending_stress` |
| `pipe_displacement_stress_batch(s_a, s_b, s_t, out)` | `pipe_displacement_stress` |
| `saddle_shear_stress_batch(v, r, t, out)` | `saddle_shear_stress` |
| `saddle_longitudinal_stress_batch(m, r, t, k1, out)` | `saddle_longitudinal_stress` |
| `cylinder_thickness_hoop_batch(p, r, s, e, out)` | `cylinder_thickness_hoop` |
| `cylinder_pressure_hoop_batch(t, r, s, e, out)` | `cylinder_pressure_hoop` |

```rust
use ricemath_pressure::batch::saddle_shear_stress_batch;
let (v, r, t) = ([5e4, 6e4, 7e4], [1.0; 3], [0.01, 0.01, -1.0]);
let mut out = [0.0; 3];
let bad = saddle_shear_stress_batch(&v, &r, &t, &mut out).unwrap().unwrap();
assert_eq!(bad.index, 2);          // the third wall is invalid
assert!(out[2].is_nan() && out[0].is_finite());
```

## Fortran

Each function above is a subroutine of the Fortran module `ricemath_pressure` with the same name. The generic name takes `real(c_double)` arguments or `measured` arguments. See `fortran/README.md`.

## Java

The Java package has each function of this page as a static method of `Pressure` in camel case, for example `lameHoopStress`. A `Measured` argument gives an uncertain result. See `java/README.md`.

## C#

Each function is a static method of `Pressure` in the assembly `Ricemath.Pressure` (`csharp/README.md`): `lame_hoop_stress` is `LameHoopStress`, with the same inputs, units and results.

## MATLAB and GNU Octave

Each function of this page is also in the MATLAB and GNU Octave package `matlab/` as `ricemath.pressure.<name>`; see `matlab/README.md`.

Each function of this page is available in COBOL under its C name `rm_pressure_<name>`; the list with the arguments is in `cobol/README.md`.

## Ada

The Ada library (`ada/`) has all functions of the modules `cylinder`, `external`, `thickness`, `limit` and `piping` of this page (for example `Lame_Hoop_Stress` and `Thick_Cylinder_Bore_Check` in the package `Ricemath_Pressure.Cylinder`, `External_Collapse` in `Ricemath_Pressure.External`, `Autofrettage_Pressure` in `Ricemath_Pressure.Limit` and `Pipe_Pressure_Thickness` in `Ricemath_Pressure.Piping`, and `Cylinder_Thickness_Hoop` in `Ricemath_Pressure.Thickness`), each with the plain, `_U` and `_Propagate` forms, and the same inputs, units and results. The array calls are not in Ada: use a loop. A call gives a result record with a status, not an exception. See `ada/README.md`.

## Perl

The Perl package (`perl/`) has each function of this page under the same name. A call returns a number, or a hash for several results; the option `std_dev` gives an uncertain result. Inputs, units and results are in `perl/README.md`.

## Excel

Each function of this page is an Excel function `RICEMATH.PRESSURE.<NAME>` with the name in capitals, for example `RICEMATH.PRESSURE.LAME_HOOP_STRESS`. A range for an input gives an array. A function with a `_u` or `_propagate` form also has `<NAME>_U` (inputs, one standard deviation for each number, optional correlation matrix; the result is value, std_dev and note). An error gives `#VALUE!` or `#NUM!` with the argument name. See `excel/README.md`.

In Excel each function above is `PRESSURE_<NAME>` and the `_u` form is `PRESSURE_<NAME>_U`, with a standard deviation after each number. See `excel-xll/README.md`.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
