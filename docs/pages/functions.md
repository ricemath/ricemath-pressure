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
