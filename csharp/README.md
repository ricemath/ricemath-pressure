<!-- user-page -->
# Ricemath.Pressure for C#

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Ricemath.Pressure gives the formulas of pressure vessels and pressure piping to a C# program. It calls
the ricemath-pressure C library. Each function has the same name, the same inputs and the same errors as in
the Python and JavaScript packages. All units are SI: m, kg, s, N, Pa, rad and K.

## Install

Add the package to your .NET 10 project:

```sh
dotnet add package RiceMath.Pressure
```

The package includes the native C library for these platforms:

| Platform | Runtime identifier |
| --- | --- |
| Linux x64 (glibc) | `linux-x64` |
| Linux ARM64 (glibc) | `linux-arm64` |
| macOS Intel | `osx-x64` |
| macOS Apple silicon | `osx-arm64` |
| Windows x64 | `win-x64` |

The assembly and namespace are `Ricemath.Pressure`. The native library loads without a setting.
To build from source, build the C library and the assembly:

```sh
nice -n 10 cargo build --release --offline --locked -j 2 -p ricemath-pressure-capi
dotnet build csharp/src -c Release
```

For a source build, place the native library beside your program or set `RICEMATH_PRESSURE_LIB`
to its full path.

## Example

```csharp
using System.Globalization;
using Ricemath.Pressure;

public static class Example
{
    public static void Run()
    {
        CultureInfo c = CultureInfo.InvariantCulture;

        // Wall thickness of a cylinder: 2 MPa, inner radius 0.5 m, limit 138 MPa, joint efficiency 0.85.
        double t = Pressure.CylinderThicknessHoop(2.0e6, 0.5, 138.0e6, 0.85);
        Console.WriteLine("thickness = " + t.ToString("0.000000", c) + " m");

        // The same call with uncertain numbers: each number has a standard deviation.
        Uncertain u = Pressure.CylinderThicknessHoopUncertain(
            new Measured(2.0e6, 0.1e6), 0.5, 138.0e6, 0.85);
        Console.WriteLine("standard deviation = " + u.StdDev.ToString("0.000000", c) + " m");

        // A wrong input gives a PressureException with the kind, the argument and the reason.
        try
        {
            Pressure.CylinderThicknessHoop(-1.0, 0.5, 138.0e6, 0.85);
        }
        catch (PressureException e)
        {
            Console.WriteLine("error kind = " + e.Kind + ", argument = " + e.Argument);
        }
    }
}
```

The output:

```text
thickness = 0.008599 m
standard deviation = 0.000434 m
error kind = OutOfRange, argument = p
```

## Errors

A wrong input throws `PressureException`. It has `Kind` (for example `OutOfRange` or `NotFinite`), `Argument` (the name of the
input), `Reason`, `Status` (the number of the C library) and `Line` (for a config text). An array call sets `Index` to
the first wrong row. A number that is not finite gives `NotFinite`; a number outside its range gives `OutOfRange`.

## Uncertain numbers

Each function that has an uncertain form has two more methods. `NameUncertain` takes a `Measured` (a value and a
standard deviation) for each number; a plain `double` converts to a `Measured` with standard deviation 0. It returns an
`Uncertain` (`Value`, `StdDev`, `Warning`, `WarningInput`), or a record of `Uncertain` numbers for a function with
several results. `NamePropagate` takes the values, the standard deviations and an optional correlation matrix
(`double[,]`, or `null` for no correlation). It returns `Propagated<T>`: the result and the gradient, one row for each result.
A negative standard deviation gives `BadStdDev`. A matrix that is not a correlation matrix gives `BadCorrelation`.

## Settings

Some formulas use a constant of a paper. These constants are in `Settings`. Each function takes an optional last
argument `settings`. No formula reads a setting today, but the argument is checked in the same way as in the other languages.

| Call | What it does |
| --- | --- |
| `new Settings()` | The default values. |
| `Settings.FromFile(path)` | The defaults, then a `.yml` file. |
| `Settings.FromEnv()` | The defaults, then the variables `RICEMATH_PRESSURE_*`. |
| `ApplyYaml(text)`, `ApplyEnvText(text)` | Apply config text. Gives the number of lines applied. |
| `Get(key)`, `Set(key, value, stdDev)` | Read or write a number. |
| `SetFraction(key, n, d)`, `SetNamed(key, set)` | Write an exact fraction or choose a named set. |
| `Settings.SetDefault(settings)` | The settings that a call uses when it gets none. |
| `Yaml()` | The settings as config text. |
| `Describe()`, `DescribeText()` | Each key with its value, unit and citation. |

The parser is the one of the C library, so the errors are the same in each language.

## Functions

Each function is a static method of `Pressure`. The inputs, the units and the results are those of
[docs/pages/functions.md](../docs/pages/functions.md): the C name `rm_pressure_lame_hoop_stress` is the method
`LameHoopStress`. A function with several results returns a `readonly record struct` (for example `Membrane` with `Hoop`,
`Axial` and `Radial`). Enum arguments are `Shape`, `Ends`, `CoverEdge` and `Criterion`. The array forms are named
`NameBatch`; they take one `double[]` for each input and return a `double[]`.

- `ThinWallMembraneStresses(p, r, t, shape, ends)`: Shape: a long circular cylinder. */ #define RM_PRESSURE_SHAPE_CYLINDER 0 /* Shape: a sphere. */ #define RM_PRESSURE_SHAPE_SPHERE 1 /* End condition: open ends. */ #define RM_PRESSURE_ENDS_OPEN 0 /* End condition: closed ends. */ #define RM_PRESSURE_ENDS_CLOSED 1 /* End condition: plane strain. */ #define RM_PRESSURE_ENDS_PLANE_STRAIN 2 /* Cover edge: clamped. */ #define RM_PRESSURE_COVER_EDGE_CLAMPED 0 /* Cover edge: free to turn. */ #define RM_PRESSURE_COVER_EDGE_FREE_TURNING 1 /* Stresses of a thin wall in Pa. */ typedef struct rm_pressure_membrane { double hoop; double axial; double radial; } rm_pressure_membrane; /* Stresses of a thick sphere in Pa. */ typedef struct rm_pressure_thick_sphere { double radial; double hoop; } rm_pressure_thick_sphere; /* Stresses at the bore in Pa, and the safety factor (no unit). */ typedef struct rm_pressure_bore_check { double radial; double hoop; double axial; double von_mises; double tresca; double safety_factor; } rm_pressure_bore_check; /* Stresses of a compound cylinder in Pa. */ typedef struct rm_pressure_compound_stresses { double radial; double hoop; } rm_pressure_compound_stresses; /* Stresses of an ellipsoidal head in Pa. */ typedef struct rm_pressure_head_stresses { double crown; double equator_meridian; double equator_hoop; } rm_pressure_head_stresses; /* Stresses of a cone in Pa. */ typedef struct rm_pressure_cone_stresses { double hoop; double meridian; } rm_pressure_cone_stresses; /* Areas of an opening in m^2. */ typedef struct rm_pressure_opening_balance { double removed; double shell; double nozzle; double extra; double spare; double difference; } rm_pressure_opening_balance; /* Loads in N and the bolt area in m^2. */ typedef struct rm_pressure_bolt_loads { double operating; double seating; double governing; double bolt_area; } rm_pressure_bolt_loads; /* Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m.
- `ThinWallRequiredThickness(p, r, sigma_allow, joint_efficiency, shape)`: Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa.
- `LameRadialStress(p_i, p_o, r_i, r_o, r)`: Lame radial stress in Pa at radius `r` in m.
- `LameHoopStress(p_i, p_o, r_i, r_o, r)`: Lame hoop stress in Pa at radius `r` in m.
- `ThickCylinderAxialStress(p_i, p_o, r_i, r_o, nu, ends)`: Axial stress of a thick cylinder in Pa.
- `LameRadialDisplacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends)`: Radial movement in m at radius `r`; `e_modulus` in Pa.
- `ThickCylinderBoreCheck(p_i, p_o, r_i, r_o, nu, sy, ends)`: Stresses at the bore of a thick cylinder; `sy` in Pa.
- `ThickSphereStresses(p_i, p_o, r_i, r_o, r)`: Stresses of a thick sphere at radius `r` in m.
- `CompoundCylinderInterfacePressure(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer)`: Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m.
- `CompoundCylinderStresses(delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r)`: Stresses of a compound cylinder at radius `r` in m.
- `CylinderThicknessHoop(p, r, s, e)`: Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`.
- `CylinderPressureHoop(t, r, s, e)`: Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit.
- `CylinderThicknessAxial(p, r, s, e)`: Wall thickness in m of a closed-end cylinder for the axial stress limit.
- `CylinderPressureAxial(t, r, s, e)`: Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit.
- `SphereThickness(p, r, s, e)`: Wall thickness in m of a sphere.
- `SpherePressure(t, r, s, e)`: Pressure in Pa of a sphere wall `t` in m.
- `EllipsoidalHeadStresses(p, a, b, t)`: Membrane stresses of an ellipsoidal head; `a` and `b` in m.
- `EllipsoidalHeadThickness(p, a, b, s, e)`: Thickness in m of an ellipsoidal head.
- `EllipsoidalHeadPressure(t, a, b, s, e)`: Pressure in Pa of an ellipsoidal head of wall `t` in m.
- `ConicalShellStresses(p, r, t, alpha)`: Stresses of a cone; `alpha` in rad.
- `ConicalShellThickness(p, r, s, e, alpha)`: Thickness in m of a cone; `alpha` in rad.
- `ConicalShellPressure(t, r, s, e, alpha)`: Pressure in Pa of a cone of wall `t` in m; `alpha` in rad.
- `FlatCircularCoverThickness(p, a, s, e, nu, edge)`: Thickness in m of a flat circular cover.
- `FlatCircularCoverPressure(t, a, s, e, nu, edge)`: Pressure in Pa of a flat circular cover of wall `t` in m.
- `OpeningAreaBalance(d, t_r, t, width, t_n, t_rn, height, extra)`: Area balance of an opening in m^2.
- `FlangeBoltLoads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress)`: Flange bolt loads in N and the bolt area in m^2.
- `ExternalCollapseLong(e, nu, t, d)`: Collapse formula: the long-tube formula governs. */ #define RM_PRESSURE_COLLAPSE_LONG_TUBE 0 /* Collapse formula: the finite-length formula governs. */ #define RM_PRESSURE_COLLAPSE_FINITE_LENGTH 1 /* Yield criterion: Tresca. */ #define RM_PRESSURE_CRITERION_TRESCA 0 /* Yield criterion: von Mises for a wall that does not get longer. */ #define RM_PRESSURE_CRITERION_VON_MISES_CLOSED_ENDS 1 /* Length limit: any length is allowed. */ #define RM_PRESSURE_LENGTH_ANY 0 /* Length limit: the `length` field holds the longest unsupported length. */ #define RM_PRESSURE_LENGTH_LIMITED 1 /* Collapse pressure in Pa and the governing formula (`RM_PRESSURE_COLLAPSE_*`). */ typedef struct rm_pressure_collapse_result { double pressure; int32_t governing; } rm_pressure_collapse_result; /* Answer of the length limit: a `RM_PRESSURE_LENGTH_*` kind and the length in m (0 for any length). */ typedef struct rm_pressure_length_limit { int32_t kind; double length; } rm_pressure_length_limit; /* Residual stresses in Pa after autofrettage, and 1 when the bore yields again on unloading. */ typedef struct rm_pressure_autofrettage_residual { double radial; double hoop; int32_t bore_reyields; } rm_pressure_autofrettage_residual; /* Thermal stresses of a thick cylinder in Pa. */ typedef struct rm_pressure_thermal_stresses { double radial; double hoop; double axial; } rm_pressure_thermal_stresses; /* Ratio of the sustained stress to the permitted stress (no unit) and the margin in Pa. */ typedef struct rm_pressure_sustained_check { double ratio; double margin; } rm_pressure_sustained_check; /* Bending moments in N m at midspan and at the saddle. */ typedef struct rm_pressure_saddle_moments { double midspan; double saddle; } rm_pressure_saddle_moments; /* Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m.
- `ExternalCollapseFinite(e, nu, t, d, length)`: Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m.
- `ExternalCollapse(e, nu, t, d, length)`: The larger of the two collapse pressures in Pa, and the formula that governs.
- `ExternalStrainFactor(nu, d, t, length)`: Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m.
- `LargestUnsupportedLength(p, e, nu, t, d, design_factor)`: Longest unsupported length in m for the external pressure `p` in Pa and a design factor.
- `AutofrettagePressure(r_i, r_o, c, sy, criterion)`: Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa.
- `AutofrettageResidualStresses(r_i, r_o, c, sy, criterion, r)`: Residual stresses in Pa at radius `r` in m after autofrettage.
- `FullYieldPressure(r_i, r_o, sy, criterion)`: Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa.
- `ThickCylinderThermalStress(e, alpha, nu, r_i, r_o, dt, r)`: Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m.
- `PipePressureThickness(p, d_o, s)`: Pipe wall in m for `p` and `s` in Pa and `d_o` in m.
- `PipePressureThicknessSimple(p, d_o, s)`: Pipe wall in m, `p d_o / (2 s)`.
- `PipePressureFromThickness(t, d_o, s)`: Pressure in Pa of a pipe wall `t` in m.
- `PipeThicknessWithAllowances(t, c)`: Wall plus allowances in m.
- `PipeOrderThickness(t_m, tol)`: Thickness in m to order for a mill tolerance `tol` (a fraction).
- `PipeBendingStress(m_in, m_out, i_in, i_out, z)`: Bending stress in Pa from moments in N m and section modulus `z` in m^3.
- `PipeTorsionStress(m_t, z)`: Torsion stress in Pa: `m_t` in N m, `z` in m^3.
- `PipeDisplacementStress(s_a, s_b, s_t)`: Displacement stress range in Pa.
- `PipeSustainedStress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)`: Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3.
- `PipeSustainedCheck(s_l, s_h)`: Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa).
- `SaddleBendingMoments(q, l, r, h, a)`: Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m.
- `SaddleLongitudinalStress(m, r, t, k1)`: Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit.
- `SaddleShearStress(v, r, t)`: Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m.

## Release notes

- 0.1.0: first version. All functions, the uncertain forms, the array forms and the settings.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
