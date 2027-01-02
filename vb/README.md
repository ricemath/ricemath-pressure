<!-- user-page -->
# Visual Basic

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Formulas for pressure vessels, thick cylinders and process piping, for Visual Basic (VB.NET) on .NET 10 or
newer. You give plain numbers and get plain numbers. A number with a standard deviation gives a result with a
standard deviation. Units are SI (Pa, m, N); angles are in radians. This is a calculation aid, not a code check.

Visual Basic calls the assembly `Ricemath.Pressure` of the C# package. This page has no second wrapper. VBA in
Office is not covered. For Excel, see the page [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md).

## Install from the source folder

The package is not in a registry. Build the C library, then add a project reference to the C# project:

```sh
cargo build --release -p ricemath-pressure-capi
```

```xml
<ItemGroup>
  <ProjectReference Include="csharp/src/Ricemath.Pressure.csproj" />
</ItemGroup>
```

Set the variable `RICEMATH_PRESSURE_LIB` to the full path of the built C library
(`target/release/libricemath_pressure_capi.so`, or the file of your system). Use `Option Strict On`.

## Example

```vb
Imports System.Globalization
Imports Ricemath.Pressure

Module Program
    Sub Main()
        Dim c As CultureInfo = CultureInfo.InvariantCulture

        ' Wall thickness of a cylinder: 2 MPa, inner radius 0.5 m, limit 138 MPa, joint efficiency 0.85.
        Dim t As Double = Pressure.CylinderThicknessHoop(2.0E6, 0.5, 138.0E6, 0.85)
        Console.WriteLine("thickness = " & t.ToString("0.000000", c) & " m")

        ' The same call with a measured number: it has a standard deviation.
        Dim u As Uncertain = Pressure.CylinderThicknessHoopUncertain(
            New Measured(2.0E6, 0.1E6), 0.5, 138.0E6, 0.85)
        Console.WriteLine("standard deviation = " & u.StdDev.ToString("0.000000", c) & " m")

        ' A wrong input throws a PressureException with the kind and the argument.
        Try
            Pressure.CylinderThicknessHoop(-1.0, 0.5, 138.0E6, 0.85)
        Catch e As PressureException
            Console.WriteLine("error kind = " & e.Kind & ", argument = " & e.Argument)
        End Try
    End Sub
End Module
```

The output is:

```text
thickness = 0.008599 m
standard deviation = 0.000434 m
error kind = OutOfRange, argument = p
```

## Errors

A wrong input throws `PressureException`. It has these fields:

- `Kind`: the kind, for example `OutOfRange`, `NotFinite`, `BadStdDev` or `BadCorrelation`.
- `Argument`: the name of the input.
- `Reason`: the reason in words.
- `Index`: for an array call, the first wrong row.

Catch it with `Catch e As PressureException`.

## Results with a standard deviation

Call the `Uncertain` form of a function (the name and `Uncertain`) with `New Measured(value, stdDev)` for
each number. A plain `Double` has standard deviation 0. The result is an `Uncertain` with `Value`, `StdDev`,
`Warning` and `WarningInput`. `Warning` tells you that an input is near a limit or outside the calibration;
`WarningInput` is the name of that input. A function with several results gives a structure of `Uncertain`
numbers. The standard deviations are independent. The `Propagate` form takes a correlation matrix.

## Settings

A function takes an optional last argument `settings`. No function reads a setting yet, so the result does
not change. The class `Settings` is the one of the C# package.

## Functions

Each function is a shared method of `Pressure`. The inputs, the units and the results are those of
[docs/pages/functions.md](https://github.com/ricemath/ricemath-pressure/blob/main/docs/pages/functions.md). A function with several results returns a structure.
The array forms have the name and `Batch`; they take one `Double()` for each input. The package has no `Single` form.

| Call | What it does |
|---|---|
| `ThinWallMembraneStresses(p, r, t, shape, ends)` | Shape: a long circular cylinder. |
| `ThinWallRequiredThickness(p, r, sigma_allow, joint_efficiency, shape)` | Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa. |
| `LameRadialStress(p_i, p_o, r_i, r_o, r)` | Lame radial stress in Pa at radius r in m. |
| `LameHoopStress(p_i, p_o, r_i, r_o, r)` | Lame hoop stress in Pa at radius r in m. |
| `ThickCylinderAxialStress(p_i, p_o, r_i, r_o, nu, ends)` | Axial stress of a thick cylinder in Pa. |
| `LameRadialDisplacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends)` | Radial movement in m at radius r; e_modulus in Pa. |
| `ThickCylinderBoreCheck(p_i, p_o, r_i, r_o, nu, sy, ends)` | Stresses at the bore of a thick cylinder; sy in Pa. |
| `ThickSphereStresses(p_i, p_o, r_i, r_o, r)` | Stresses of a thick sphere at radius r in m. |
| `CompoundCylinderInterfacePressure(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer)` | Contact pressure in Pa of a shrink fit; delta is the radial interference in m. |
| `CompoundCylinderStresses(delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r)` | Stresses of a compound cylinder at radius r in m. |
| `CylinderThicknessHoop(p, r, s, e)` | Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e. |
| `CylinderPressureHoop(t, r, s, e)` | Pressure in Pa of a cylinder wall t in m for the hoop stress limit. |
| `CylinderThicknessAxial(p, r, s, e)` | Wall thickness in m of a closed-end cylinder for the axial stress limit. |
| `CylinderPressureAxial(t, r, s, e)` | Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit. |
| `SphereThickness(p, r, s, e)` | Wall thickness in m of a sphere. |
| `SpherePressure(t, r, s, e)` | Pressure in Pa of a sphere wall t in m. |
| `EllipsoidalHeadStresses(p, a, b, t)` | Membrane stresses of an ellipsoidal head; a and b in m. |
| `EllipsoidalHeadThickness(p, a, b, s, e)` | Thickness in m of an ellipsoidal head. |
| `EllipsoidalHeadPressure(t, a, b, s, e)` | Pressure in Pa of an ellipsoidal head of wall t in m. |
| `ConicalShellStresses(p, r, t, alpha)` | Stresses of a cone; alpha in rad. |
| `ConicalShellThickness(p, r, s, e, alpha)` | Thickness in m of a cone; alpha in rad. |
| `ConicalShellPressure(t, r, s, e, alpha)` | Pressure in Pa of a cone of wall t in m; alpha in rad. |
| `FlatCircularCoverThickness(p, a, s, e, nu, edge)` | Thickness in m of a flat circular cover. |
| `FlatCircularCoverPressure(t, a, s, e, nu, edge)` | Pressure in Pa of a flat circular cover of wall t in m. |
| `OpeningAreaBalance(d, t_r, t, width, t_n, t_rn, height, extra)` | Area balance of an opening in m^2. |
| `FlangeBoltLoads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress)` | Flange bolt loads in N and the bolt area in m^2. |
| `ExternalCollapseLong(e, nu, t, d)` | Collapse formula: the long-tube formula governs. |
| `ExternalCollapseFinite(e, nu, t, d, length)` | Finite-length collapse pressure in Pa: e in Pa, t, d and length in m. |
| `ExternalCollapse(e, nu, t, d, length)` | The larger of the two collapse pressures in Pa, and the formula that governs. |
| `ExternalStrainFactor(nu, d, t, length)` | Hoop strain at elastic collapse (no unit): d, t and length in m. |
| `LargestUnsupportedLength(p, e, nu, t, d, design_factor)` | Longest unsupported length in m for the external pressure p in Pa and a design factor. |
| `AutofrettagePressure(r_i, r_o, c, sy, criterion)` | Autofrettage pressure in Pa: radii and c in m, sy in Pa. |
| `AutofrettageResidualStresses(r_i, r_o, c, sy, criterion, r)` | Residual stresses in Pa at radius r in m after autofrettage. |
| `FullYieldPressure(r_i, r_o, sy, criterion)` | Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa. |
| `ThickCylinderThermalStress(e, alpha, nu, r_i, r_o, dt, r)` | Thermal stresses in Pa of a thick cylinder: dt in K, radii in m. |
| `PipePressureThickness(p, d_o, s)` | Pipe wall in m for p and s in Pa and d_o in m. |
| `PipePressureThicknessSimple(p, d_o, s)` | Pipe wall in m, p d_o / (2 s). |
| `PipePressureFromThickness(t, d_o, s)` | Pressure in Pa of a pipe wall t in m. |
| `PipeThicknessWithAllowances(t, c)` | Wall plus allowances in m. |
| `PipeOrderThickness(t_m, tol)` | Thickness in m to order for a mill tolerance tol (a fraction). |
| `PipeBendingStress(m_in, m_out, i_in, i_out, z)` | Bending stress in Pa from moments in N m and section modulus z in m^3. |
| `PipeTorsionStress(m_t, z)` | Torsion stress in Pa: m_t in N m, z in m^3. |
| `PipeDisplacementStress(s_a, s_b, s_t)` | Displacement stress range in Pa. |
| `PipeSustainedStress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)` | Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3. |
| `PipeSustainedCheck(s_l, s_h)` | Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa). |
| `SaddleBendingMoments(q, l, r, h, a)` | Bending moments in N m of a vessel on two saddles: q in N, lengths in m. |
| `SaddleLongitudinalStress(m, r, t, k1)` | Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit. |
| `SaddleShearStress(v, r, t)` | Shear stress in Pa at a saddle: v in N, r and t in m. |

## Release notes

No release yet.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
