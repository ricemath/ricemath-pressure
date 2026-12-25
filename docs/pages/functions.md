# Functions and types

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

The module gives the wall thickness of a cylinder, a sphere, an ellipsoidal head, a cone and a flat cover for a pressure, and the pressure for a thickness. It also gives the area balance of an opening and the loads of flange bolts. A person who sizes a vessel wall by hand needs it. Each formula is derived from mechanics (Lame, membrane theory, thin plate theory, balance of forces); no rule of a code is used. `s` is the largest permitted stress in Pa and `e` a weld efficiency above 0 and at most 1; both are arguments with no default. The corrosion allowance is not added.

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
