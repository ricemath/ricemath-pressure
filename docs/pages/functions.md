# Functions and types

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

See [numbers with an uncertainty](../guide/numbers-with-an-uncertainty.md) for plain and measured calls.

## In plain words

This library helps you find wall thickness and [stress](https://en.wikipedia.org/wiki/Stress_(mechanics)) in a [pressure vessel](https://en.wikipedia.org/wiki/Pressure_vessel) or pipe. It also estimates [collapse](https://en.wikipedia.org/wiki/Buckling) under outside pressure and carries input [uncertainty](https://en.wikipedia.org/wiki/Measurement_uncertainty) through a calculation.

**What you can do with it:**

- Size a wall with [`thin_wall_required_thickness`](#thin_wall_required_thickness).
- Check a thick tube with [`thick_cylinder_bore_check`](#thick_cylinder_bore_check).
- Estimate collapse with [`external_collapse`](#external_collapse).
- Find the stress left after pressure treatment with [`autofrettage_residual_stresses`](#autofrettage_residual_stresses).
- Choose a pipe wall with [`pipe_pressure_thickness`](#pipe_pressure_thickness).
- Check a supported tank with [`saddle_bending_moments`](#saddle_bending_moments).

**Who uses it:**

- Vessel engineers compare wall thicknesses for a stated pressure and allowed stress.
- Piping engineers check a pipe section under pressure and loads supplied by their analysis.
- Plant engineers estimate how a temperature difference loads a thick tube.
- Mechanical engineering teachers show how wall shape changes stress.

**Main topics:**

- [Pressure vessels](https://en.wikipedia.org/wiki/Pressure_vessel): find wall stresses and thicknesses for shells and ends.
- [Piping](https://en.wikipedia.org/wiki/Piping): combine loads on a pipe section and choose its wall thickness.
- [Buckling](https://en.wikipedia.org/wiki/Buckling): estimate when outside pressure makes a shell lose its shape.
- [Autofrettage](https://en.wikipedia.org/wiki/Autofrettage): estimate the stresses left after pressure makes part of a wall [yield](https://en.wikipedia.org/wiki/Yield_(engineering)).
- [Thermal stress](https://en.wikipedia.org/wiki/Thermal_stress): find stress caused by a temperature difference through a wall.
- [Propagation of uncertainty](https://en.wikipedia.org/wiki/Propagation_of_uncertainty): find how uncertain inputs affect a result.

## Words to know

Wikipedia links on this page are reading aids, not formula sources.

- [Pressure](https://en.wikipedia.org/wiki/Pressure): Pressure is force spread over an area.
- [Pressure vessel](https://en.wikipedia.org/wiki/Pressure_vessel): A pressure vessel holds fluid at a pressure different from its surroundings.
- [Stress](https://en.wikipedia.org/wiki/Stress_(mechanics)): Stress is the internal force carried per unit area of material.
- [Hoop stress](https://en.wikipedia.org/wiki/Cylinder_stress): Hoop stress acts around the circle of a tube or shell.
- [Axial and longitudinal stress](https://en.wikipedia.org/wiki/Stress_(mechanics)): Axial or longitudinal stress acts along the length of a tube.
- [Radial stress](https://en.wikipedia.org/wiki/Cylinder_stress): Radial stress acts through the thickness of a curved wall.
- [Tension and compression](https://en.wikipedia.org/wiki/Stress_(mechanics)): Tension pulls material apart, while compression squeezes it.
- [Shear stress](https://en.wikipedia.org/wiki/Shear_stress): Shear stress acts along a surface and tends to slide material across it.
- [Principal stresses](https://en.wikipedia.org/wiki/Stress_(mechanics)): Principal stresses act in directions where no shear stress acts on the corresponding faces.
- [Strain](https://en.wikipedia.org/wiki/Deformation_(mechanics)): Strain measures a change of shape or size relative to the original shape or size.
- [Displacement](https://en.wikipedia.org/wiki/Displacement_(vector)): Displacement is the distance and direction that a point moves.
- [Bore](https://en.wikipedia.org/wiki/Cylinder_(engine)): The bore is the inside opening of a tube or cylinder.
- [Shell](https://en.wikipedia.org/wiki/Shell_(structure)): A shell is a curved wall whose thickness is small compared with its other dimensions.
- [Membrane stress](https://en.wikipedia.org/wiki/Membrane_stress): Membrane stress is the stress carried across a thin wall when wall bending is left out.
- [Meridian, crown and equator](https://en.wikipedia.org/wiki/Surface_of_revolution): On a rounded head, a meridian runs from the crown at the tip to the equator at the widest circle.
- [Ellipsoid and cone](https://en.wikipedia.org/wiki/Quadric): An ellipsoid is a stretched sphere, and a cone narrows toward a point.
- [Neutral axis](https://en.wikipedia.org/wiki/Neutral_axis): The neutral axis is the line in a bent section where bending causes no length change.
- [End condition](https://en.wikipedia.org/wiki/Boundary_value_problem): An end condition states how the ends of a tube can move or carry loads.
- [Plane strain](https://en.wikipedia.org/wiki/Infinitesimal_strain_theory): Plane strain means that strain in one direction is held at zero.
- [Elasticity](https://en.wikipedia.org/wiki/Elasticity_(physics)): Elasticity is the ability of a material to return to its shape after a load is removed.
- [Linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity): Linear elasticity models stress as proportional to strain for small changes of shape.
- [Plate bending](https://en.wikipedia.org/wiki/Plate_theory): Plate bending describes how a flat thin wall curves under loads across its surface.
- [Thermoelasticity](https://en.wikipedia.org/wiki/Thermoelasticity): Thermoelasticity describes elastic deformation and stress with temperature changes.
- [Young’s modulus](https://en.wikipedia.org/wiki/Young%27s_modulus): Young’s modulus measures how strongly a material resists elastic stretching.
- [Poisson’s ratio](https://en.wikipedia.org/wiki/Poisson%27s_ratio): Poisson’s ratio compares sideways contraction with stretching along a load.
- [Yield and plasticity](https://en.wikipedia.org/wiki/Yield_(engineering)): Yield starts permanent deformation that remains after the load is removed.
- [Perfect plasticity](https://en.wikipedia.org/wiki/Plasticity_(physics)): A perfectly plastic model keeps the yield stress fixed as permanent deformation grows.
- [Hardening](https://en.wikipedia.org/wiki/Work_hardening): Hardening means that further permanent deformation needs a higher stress.
- [Bauschinger effect](https://en.wikipedia.org/wiki/Bauschinger_effect): The Bauschinger effect is a change of yield strength when the load direction reverses after plastic deformation.
- [Residual stress](https://en.wikipedia.org/wiki/Residual_stress): Residual stress remains in a material after an applied load is removed.
- [Autofrettage](https://en.wikipedia.org/wiki/Autofrettage): Autofrettage uses internal pressure to leave residual stress in a thick wall.
- [Shrink fit and interference](https://en.wikipedia.org/wiki/Interference_fit): A shrink fit joins parts whose free sizes overlap, so contact pressure holds them together.
- [Superposition](https://en.wikipedia.org/wiki/Superposition_principle): Superposition adds the separate responses to loads in a linear model.
- [Von Mises and Tresca criteria](https://en.wikipedia.org/wiki/Yield_surface): The von Mises and Tresca criteria compare combined stresses with a yield limit.
- [Safety factor and design factor](https://en.wikipedia.org/wiki/Factor_of_safety): A safety or design factor provides a stated margin between a calculated load and a chosen limit.
- [Joint efficiency](https://en.wikipedia.org/wiki/Welding): Joint efficiency is the supplied factor that reduces the stress allowed at a joint.
- [Buckling and collapse](https://en.wikipedia.org/wiki/Buckling): Buckling is a loss of stable shape under load that can lead to collapse.
- [Stiffening ring](https://en.wikipedia.org/wiki/Buckling): A stiffening ring helps a shell keep its shape against bending or buckling.
- [Thermal stress and thermal expansion](https://en.wikipedia.org/wiki/Thermal_stress): Thermal stress arises when a temperature change cannot produce free expansion or contraction.
- [Bending moment](https://en.wikipedia.org/wiki/Bending_moment): A bending moment is the turning effect of loads that bend a section.
- [Torsion](https://en.wikipedia.org/wiki/Torsion_(mechanics)): Torsion is twisting caused by a turning load along a member.
- [Section modulus](https://en.wikipedia.org/wiki/Section_modulus): Section modulus describes how the shape of a section resists bending stress.
- [Stress intensification](https://en.wikipedia.org/wiki/Stress_concentration): A stress intensification factor represents a local increase of stress due to shape.
- [Saddle support](https://en.wikipedia.org/wiki/Pressure_vessel): A saddle supports a horizontal vessel along part of its curved wall.
- [Allowance and mill tolerance](https://en.wikipedia.org/wiki/Engineering_tolerance): An allowance adds wall for expected loss, while mill tolerance permits a departure from the ordered thickness.
- [Flange, gasket and nozzle](https://en.wikipedia.org/wiki/Flange): A flange makes a bolted joint, a gasket seals it, and a nozzle connects an opening to a pipe.
- [Fatigue and creep](https://en.wikipedia.org/wiki/Deformation_(engineering)): Fatigue is damage from repeated loads, while creep is deformation that grows under a sustained load.
- [SI units](https://en.wikipedia.org/wiki/International_System_of_Units): SI units express the calculations in metres, kilograms, seconds and the units built from them.
- [Pascal](https://en.wikipedia.org/wiki/Pascal_(unit)): A pascal is a newton of force per square metre.
- [Radian](https://en.wikipedia.org/wiki/Radian): A radian measures an angle by arc length divided by radius.
- [Uncertainty and standard deviation](https://en.wikipedia.org/wiki/Measurement_uncertainty): A standard deviation states the spread used here to describe uncertainty in a value.
- [Correlation matrix](https://en.wikipedia.org/wiki/Correlation): A correlation matrix states how pairs of uncertain inputs tend to vary together.
- [Variance](https://en.wikipedia.org/wiki/Variance): Variance is the square of a standard deviation.
- [Gradient and derivative](https://en.wikipedia.org/wiki/Gradient): A gradient collects derivatives that tell how a result changes as each input changes.
- [Calibration, coefficients and scatter](https://en.wikipedia.org/wiki/Calibration): A calibration fits a relation to data, with coefficients that set its form and scatter that describes the remaining spread.
- [Logarithm and dex](https://en.wikipedia.org/wiki/Dex_(unit)): A dex measures a difference between base-ten logarithms.
- [Batch and slice](https://en.wikipedia.org/wiki/Array_(data_structure)): A batch evaluates many inputs held in slices, which are views of sequences of values.
- [Monte Carlo sample](https://en.wikipedia.org/wiki/Monte_Carlo_method): A Monte Carlo sample draws input values to explore the spread of calculated results.
- [SIMD](https://en.wikipedia.org/wiki/Single_instruction,_multiple_data): SIMD applies one instruction to several data values at once.

## How the parts fit together

- **Wall stresses:** start with [`thin_wall_required_thickness`](#thin_wall_required_thickness) for a thin-wall estimate, then use [`thin_wall_membrane_stresses`](#thin_wall_membrane_stresses) to check that model. Use [`lame_hoop_stress`](#lame_hoop_stress) and [`lame_radial_stress`](#lame_radial_stress) for a thick cylinder instead.
- **Wall sizing:** choose the shape in the `thickness` module. Each thickness call has a pressure call for the reverse question, such as [`cylinder_thickness_hoop`](#cylinder_thickness_hoop) and [`cylinder_pressure_hoop`](#cylinder_pressure_hoop).
- **Outside pressure:** use [`external_collapse`](#external_collapse) to compare shell models. Use [`largest_unsupported_length`](#largest_unsupported_length) to ask for a support spacing instead of a collapse pressure.
- **Pressure treatment and heat:** choose a plastic-zone radius for [`autofrettage_pressure`](#autofrettage_pressure), then inspect [`autofrettage_residual_stresses`](#autofrettage_residual_stresses). Use [`thick_cylinder_thermal_stress`](#thick_cylinder_thermal_stress) for the separate temperature load.
- **Pipe wall selection:** pass the wall from [`pipe_pressure_thickness`](#pipe_pressure_thickness) to [`pipe_thickness_with_allowances`](#pipe_thickness_with_allowances), then pass that result to [`pipe_order_thickness`](#pipe_order_thickness).
- **Pipe loads and supports:** combine [`pipe_bending_stress`](#pipe_bending_stress) and [`pipe_torsion_stress`](#pipe_torsion_stress) in [`pipe_displacement_stress`](#pipe_displacement_stress) for a displacement load case. For sustained loads, pass [`pipe_sustained_stress`](#pipe_sustained_stress) to [`pipe_sustained_check`](#pipe_sustained_check); for a tank on saddles, pass [`saddle_bending_moments`](#saddle_bending_moments) to [`saddle_longitudinal_stress`](#saddle_longitudinal_stress).
- **Repeated calls and uncertainty:** replace a supported scalar call with its [batch call](#pipe_pressure_thickness_batch) for arrays. Choose a `_u` form for uncertain inputs or a `_propagate` form when input correlation matters.

![Pipe wall selection passes the pressure wall to an allowance call and then to the order thickness call.](../images/pressure-pipe-wall-flow.svg)

![A hollow cylinder wall has radial stress through its thickness, hoop stress around its circle and axial stress along its length; illustration, not to scale.](../images/pressure-wall-directions.svg)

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

### `thin_wall_membrane_stresses`

**How it fits:** Check the wall chosen by [`thin_wall_required_thickness`](#thin_wall_required_thickness); use [`lame_hoop_stress`](#lame_hoop_stress) for a thick cylindrical wall. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### `thin_wall_required_thickness`

**How it fits:** Use this first for a thin-wall estimate, then check stresses with [`thin_wall_membrane_stresses`](#thin_wall_membrane_stresses). For a thick cylinder, use [`cylinder_thickness_hoop`](#cylinder_thickness_hoop) instead. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### `lame_radial_stress`

**How it fits:** Call alongside [`lame_hoop_stress`](#lame_hoop_stress) at the same radius. Use [`thick_cylinder_bore_check`](#thick_cylinder_bore_check) for a combined check at the inner face. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `lame_hoop_stress`

**How it fits:** Call alongside [`lame_radial_stress`](#lame_radial_stress) at the same radius. Use [`thick_cylinder_bore_check`](#thick_cylinder_bore_check) for a combined check at the inner face. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `thick_cylinder_axial_stress`

**How it fits:** Use with [`lame_hoop_stress`](#lame_hoop_stress) and [`lame_radial_stress`](#lame_radial_stress) to describe all wall stress directions for the chosen end condition. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `lame_radial_displacement`

**How it fits:** Use alongside [`lame_hoop_stress`](#lame_hoop_stress) when wall movement matters. Use [`compound_cylinder_interface_pressure`](#compound_cylinder_interface_pressure) when interference between tubes sets the contact pressure. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `thick_cylinder_bore_check`

**How it fits:** Use after selecting a wall with [`cylinder_thickness_hoop`](#cylinder_thickness_hoop). It combines the stress components that [`lame_hoop_stress`](#lame_hoop_stress) and [`lame_radial_stress`](#lame_radial_stress) give separately. The model uses [von Mises and Tresca yield criteria](https://en.wikipedia.org/wiki/Yield_surface).

### `thick_sphere_stresses`

**How it fits:** Use after [`sphere_thickness`](#sphere_thickness) to inspect stress through a spherical wall. Use [`lame_hoop_stress`](#lame_hoop_stress) for a cylinder instead. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `compound_cylinder_interface_pressure`

**How it fits:** Inspect the contact pressure first, then use [`compound_cylinder_stresses`](#compound_cylinder_stresses) for the wall stresses from the same fit. The model uses [interference fitting](https://en.wikipedia.org/wiki/Interference_fit).

### `compound_cylinder_stresses`

**How it fits:** Use after [`compound_cylinder_interface_pressure`](#compound_cylinder_interface_pressure) when the fit pressure alone is insufficient. Use [`lame_hoop_stress`](#lame_hoop_stress) for a cylinder without a fitted sleeve. The model uses [superposition](https://en.wikipedia.org/wiki/Superposition_principle).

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

### `cylinder_thickness_hoop`

**How it fits:** Use [`cylinder_pressure_hoop`](#cylinder_pressure_hoop) for the reverse question when the wall thickness is known. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `cylinder_pressure_hoop`

**How it fits:** Use after [`cylinder_thickness_hoop`](#cylinder_thickness_hoop) to check a chosen wall, or use it directly to rate an existing wall. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `cylinder_thickness_axial`

**How it fits:** Use [`cylinder_pressure_axial`](#cylinder_pressure_axial) for the reverse question when the wall thickness is known. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `cylinder_pressure_axial`

**How it fits:** Use after [`cylinder_thickness_axial`](#cylinder_thickness_axial) to check a chosen wall, or use it directly to rate an existing wall. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `sphere_thickness`

**How it fits:** Use [`sphere_pressure`](#sphere_pressure) for the reverse question when the wall thickness is known. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `sphere_pressure`

**How it fits:** Use after [`sphere_thickness`](#sphere_thickness) to check a chosen wall, or use it directly to rate an existing wall. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `ellipsoidal_head_stresses`

**How it fits:** Inspect a wall chosen with [`ellipsoidal_head_thickness`](#ellipsoidal_head_thickness). Use [`ellipsoidal_head_pressure`](#ellipsoidal_head_pressure) when the desired result is a pressure for a fixed wall. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### `ellipsoidal_head_thickness`

**How it fits:** Use [`ellipsoidal_head_pressure`](#ellipsoidal_head_pressure) for the reverse question when the wall thickness is known. Inspect the stresses with [`ellipsoidal_head_stresses`](#ellipsoidal_head_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `ellipsoidal_head_pressure`

**How it fits:** Use after [`ellipsoidal_head_thickness`](#ellipsoidal_head_thickness) to check a chosen wall, or use it directly to rate an existing wall. Inspect the stresses with [`ellipsoidal_head_stresses`](#ellipsoidal_head_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `conical_shell_stresses`

**How it fits:** Inspect a wall chosen with [`conical_shell_thickness`](#conical_shell_thickness). Use [`conical_shell_pressure`](#conical_shell_pressure) when the desired result is a pressure for a fixed wall. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### `conical_shell_thickness`

**How it fits:** Use [`conical_shell_pressure`](#conical_shell_pressure) for the reverse question when the wall thickness is known. Inspect the stresses with [`conical_shell_stresses`](#conical_shell_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `conical_shell_pressure`

**How it fits:** Use after [`conical_shell_thickness`](#conical_shell_thickness) to check a chosen wall, or use it directly to rate an existing wall. Inspect the stresses with [`conical_shell_stresses`](#conical_shell_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `flat_circular_cover_thickness`

**How it fits:** Use [`flat_circular_cover_pressure`](#flat_circular_cover_pressure) for the reverse question when the wall thickness is known. The model uses [plate bending](https://en.wikipedia.org/wiki/Plate_theory).

### `flat_circular_cover_pressure`

**How it fits:** Use after [`flat_circular_cover_thickness`](#flat_circular_cover_thickness) to check a chosen wall, or use it directly to rate an existing wall. The model uses [plate bending](https://en.wikipedia.org/wiki/Plate_theory).

### `opening_area_balance`

**How it fits:** Use the required shell thickness from [`cylinder_thickness_hoop`](#cylinder_thickness_hoop) and supply the nozzle dimensions separately. Use [`flange_bolt_loads`](#flange_bolt_loads) for the separate bolt-load question. The model uses [area replacement for a pressure vessel opening](https://en.wikipedia.org/wiki/Pressure_vessel).

### `flange_bolt_loads`

**How it fits:** Use alongside [`opening_area_balance`](#opening_area_balance) when a connection needs both an opening check and a bolt-load check. Neither result supplies the other call’s inputs. The model uses [force balance](https://en.wikipedia.org/wiki/Statics).

## Module `external`: collapse of a shell under external pressure

These functions give the elastic collapse pressure of a long or a finite cylindrical shell under external
pressure, and the hoop strain at that pressure. A student or an engineer uses them to compare a tube with its
buckling limit before looking at a full analysis. Units are SI (Pa, m); `d` is the diameter to the neutral
axis. No function uses a setting, so there are no `_with` forms. Each real function has the plain call, `_u`
and `_propagate`; `external_collapse` returns a value and the formula that governs; it has the plain call and `external_collapse_u`, which returns an `ExternalCollapseU` (the pressure with its standard deviation, and the governing formula).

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

### `external_collapse_long`

**How it fits:** Compare with [`external_collapse_finite`](#external_collapse_finite), or call [`external_collapse`](#external_collapse) to select between the two models. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### `external_collapse_finite`

**How it fits:** Compare with [`external_collapse_long`](#external_collapse_long), or call [`external_collapse`](#external_collapse) to select between the two models. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### `external_collapse`

**How it fits:** Use in place of separate calls to [`external_collapse_long`](#external_collapse_long) and [`external_collapse_finite`](#external_collapse_finite). Use [`largest_unsupported_length`](#largest_unsupported_length) when support spacing is the unknown. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### `external_strain_factor`

**How it fits:** Use alongside [`external_collapse`](#external_collapse) to express collapse as a strain factor instead of a pressure. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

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

### `largest_unsupported_length`

**How it fits:** Use instead of [`external_collapse`](#external_collapse) when the applied pressure is known and support spacing is sought. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### `autofrettage_pressure`

**How it fits:** Choose the plastic-zone radius, then inspect [`autofrettage_residual_stresses`](#autofrettage_residual_stresses) for that radius. Compare with [`full_yield_pressure`](#full_yield_pressure) for the ideal full-wall yield limit. The model uses [autofrettage](https://en.wikipedia.org/wiki/Autofrettage).

### `autofrettage_residual_stresses`

**How it fits:** Use the same plastic-zone radius and yield criterion as [`autofrettage_pressure`](#autofrettage_pressure). Use [`thick_cylinder_bore_check`](#thick_cylinder_bore_check) for a separate elastic pressure-load check. The model uses [autofrettage](https://en.wikipedia.org/wiki/Autofrettage).

### `full_yield_pressure`

**How it fits:** Compare with [`autofrettage_pressure`](#autofrettage_pressure) to distinguish partial-wall yielding from full-wall yielding. The model uses [perfect plasticity](https://en.wikipedia.org/wiki/Plasticity_(physics)).

### `thick_cylinder_thermal_stress`

**How it fits:** Use alongside [`lame_hoop_stress`](#lame_hoop_stress) and [`thick_cylinder_axial_stress`](#thick_cylinder_axial_stress) to examine the separate temperature and pressure load cases. The model uses [thermoelasticity](https://en.wikipedia.org/wiki/Thermoelasticity).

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

### `pipe_pressure_thickness`

**How it fits:** Pass its wall to [`pipe_thickness_with_allowances`](#pipe_thickness_with_allowances), then to [`pipe_order_thickness`](#pipe_order_thickness). Use [`pipe_pressure_from_thickness`](#pipe_pressure_from_thickness) for the inverse pressure calculation. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `pipe_pressure_thickness_simple`

**How it fits:** Use as a quick alternative to [`pipe_pressure_thickness`](#pipe_pressure_thickness), then apply [`pipe_thickness_with_allowances`](#pipe_thickness_with_allowances) and [`pipe_order_thickness`](#pipe_order_thickness). The model uses [thin-wall membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### `pipe_pressure_from_thickness`

**How it fits:** Use in place of [`pipe_pressure_thickness`](#pipe_pressure_thickness) when the wall is known. Supply the wall available to carry pressure after accounting for expected losses. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### `pipe_thickness_with_allowances`

**How it fits:** Pass in the wall from [`pipe_pressure_thickness`](#pipe_pressure_thickness), then send the result to [`pipe_order_thickness`](#pipe_order_thickness). The model uses [engineering allowance](https://en.wikipedia.org/wiki/Engineering_tolerance).

### `pipe_order_thickness`

**How it fits:** Call after [`pipe_thickness_with_allowances`](#pipe_thickness_with_allowances) to account for the permitted mill shortfall. The model uses [engineering tolerance](https://en.wikipedia.org/wiki/Engineering_tolerance).

### `pipe_bending_stress`

**How it fits:** Pass the bending result to [`pipe_displacement_stress`](#pipe_displacement_stress) with the torsion result from [`pipe_torsion_stress`](#pipe_torsion_stress). Use [`pipe_sustained_stress`](#pipe_sustained_stress) for the sustained-load combination. The model uses [beam bending](https://en.wikipedia.org/wiki/Bending).

### `pipe_torsion_stress`

**How it fits:** Pass its result to [`pipe_displacement_stress`](#pipe_displacement_stress) alongside [`pipe_bending_stress`](#pipe_bending_stress). The model uses [torsion](https://en.wikipedia.org/wiki/Torsion_(mechanics)).

### `pipe_displacement_stress`

**How it fits:** Combine [`pipe_bending_stress`](#pipe_bending_stress) and [`pipe_torsion_stress`](#pipe_torsion_stress) with the axial displacement stress that you supply. Use [`pipe_sustained_stress`](#pipe_sustained_stress) for sustained loads instead. The model uses [maximum shear stress criterion](https://en.wikipedia.org/wiki/Yield_surface).

### `pipe_sustained_stress`

**How it fits:** Pass this result to [`pipe_sustained_check`](#pipe_sustained_check). Use [`pipe_displacement_stress`](#pipe_displacement_stress) for the separate displacement load case. The model uses [maximum shear stress criterion](https://en.wikipedia.org/wiki/Yield_surface).

### `pipe_sustained_check`

**How it fits:** Compare the result of [`pipe_sustained_stress`](#pipe_sustained_stress) with the allowed sustained stress that you supply. The model uses [stress comparison](https://en.wikipedia.org/wiki/Stress_(mechanics)).

### `saddle_bending_moments`

**How it fits:** Pass the moment at the section of interest to [`saddle_longitudinal_stress`](#saddle_longitudinal_stress). Supply a separate shear force for [`saddle_shear_stress`](#saddle_shear_stress). The model uses [beam bending](https://en.wikipedia.org/wiki/Bending).

### `saddle_longitudinal_stress`

**How it fits:** Use a moment from [`saddle_bending_moments`](#saddle_bending_moments) and a shell factor that you supply. Check shear separately with [`saddle_shear_stress`](#saddle_shear_stress). The model uses [beam bending](https://en.wikipedia.org/wiki/Bending).

### `saddle_shear_stress`

**How it fits:** Use alongside [`saddle_longitudinal_stress`](#saddle_longitudinal_stress) for a separate shear check. Its shear force is an input from your load analysis, not an output of [`saddle_bending_moments`](#saddle_bending_moments). The model uses [shear stress](https://en.wikipedia.org/wiki/Shear_stress).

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

### `pipe_pressure_thickness_batch`

**How it fits:** Use in place of [`pipe_pressure_thickness`](#pipe_pressure_thickness) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

### `pipe_pressure_thickness_simple_batch`

**How it fits:** Use in place of [`pipe_pressure_thickness_simple`](#pipe_pressure_thickness_simple) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

### `pipe_bending_stress_batch`

**How it fits:** Use in place of [`pipe_bending_stress`](#pipe_bending_stress) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

### `pipe_displacement_stress_batch`

**How it fits:** Use in place of [`pipe_displacement_stress`](#pipe_displacement_stress) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

### `saddle_shear_stress_batch`

**How it fits:** Use in place of [`saddle_shear_stress`](#saddle_shear_stress) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

### `saddle_longitudinal_stress_batch`

**How it fits:** Use in place of [`saddle_longitudinal_stress`](#saddle_longitudinal_stress) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

### `cylinder_thickness_hoop_batch`

**How it fits:** Use in place of [`cylinder_thickness_hoop`](#cylinder_thickness_hoop) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

### `cylinder_pressure_hoop_batch`

**How it fits:** Use in place of [`cylinder_pressure_hoop`](#cylinder_pressure_hoop) for arrays of independent input values. Follow the same call sequence as the scalar function. The model uses [array processing](https://en.wikipedia.org/wiki/Array_programming).

## Fortran

Each function above is a subroutine of the Fortran module `ricemath_pressure` with the same name. The generic name takes `real(c_double)` arguments or `measured` arguments. See `fortran/README.md`.

## Java

The Java package has each function of this page as a static method of `Pressure` in camel case, for example `lameHoopStress`. A `Measured` argument gives an uncertain result. Batch methods take one array per input and a final output array; see the eight `Batch` signatures in `java/README.md`. Invalid elements become `NaN`, and `PressureException.elementIndex()` identifies the first invalid element.

## C#

Each function is a static method of `Pressure` in the assembly `Ricemath.Pressure` (`csharp/README.md`): `lame_hoop_stress` is `LameHoopStress`, with the same inputs, units and results.

## MATLAB and GNU Octave

The eight C batch operations for cylinder hoop pressure and thickness, pipe pressure thickness
(full and simple), pipe bending and displacement stress, and saddle longitudinal and shear stress
use the plain MATLAB names with array arguments; see the batch names in `matlab/README.md`.

Each function of this page is also in the MATLAB and GNU Octave package `matlab/` as `ricemath.pressure.<name>`; see `matlab/README.md`.

Each function of this page is available in COBOL under its C name `rm_pressure_<name>`; the list with the arguments is in `cobol/README.md`.

## Ada

The Ada library (`ada/`) has all functions of the modules `cylinder`, `external`, `thickness`, `limit` and `piping` of this page (for example `Lame_Hoop_Stress` and `Thick_Cylinder_Bore_Check` in the package `Ricemath_Pressure.Cylinder`, `External_Collapse` in `Ricemath_Pressure.External`, `Autofrettage_Pressure` in `Ricemath_Pressure.Limit` and `Pipe_Pressure_Thickness` in `Ricemath_Pressure.Piping`, and `Cylinder_Thickness_Hoop` in `Ricemath_Pressure.Thickness`), each with the plain, `_U` and `_Propagate` forms, and the same inputs, units and results. The eight array calls of the C header are procedures in `Ricemath_Pressure.Batch`, with caller-supplied output arrays and a status with the failing index. A call gives a result record with a status, not an exception. See `ada/README.md`.

## Perl

The Perl package (`perl/`) has each function of this page under the same name. A call returns a number, or a hash for several results; the option `std_dev` gives an uncertain result. Inputs, units and results are in `perl/README.md`.

The batch calls `cylinder_pressure_hoop_batch`, `cylinder_thickness_hoop_batch`, `pipe_bending_stress_batch`, `pipe_displacement_stress_batch`, `pipe_pressure_thickness_batch`, `pipe_pressure_thickness_simple_batch`, `saddle_longitudinal_stress_batch` and `saddle_shear_stress_batch` take equally sized array references and return an array reference. A rejected C row raises an error with a zero based `bad_index`. See [the Perl function list](../../perl/README.md#functions) for argument order.

## Excel

Each function of this page is an Excel function `RICEMATH.PRESSURE.<NAME>` with the name in capitals, for example `RICEMATH.PRESSURE.LAME_HOOP_STRESS`. A range for an input gives an array. A function with a `_u` or `_propagate` form also has `<NAME>_U` (inputs, one standard deviation for each number, optional correlation matrix; the result is value, std_dev and note). An error gives `#VALUE!` or `#NUM!` with the argument name. See `excel/README.md`.

In Excel each function above is `PRESSURE_<NAME>` and the `_u` form is `PRESSURE_<NAME>_U`, with a standard deviation after each number. See `excel-xll/README.md`.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
