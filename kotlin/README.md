<!-- user-page -->
# Kotlin

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Formulas for pressure vessels, thick cylinders and process piping, for Kotlin on a desktop or a server JVM
with Java 22 or later. It does not run on Android. You give plain numbers and get plain numbers. A number
with a standard deviation gives a result with a standard deviation. Units are SI (Pa, m, N); angles are in
radians. This is a calculation aid, not a code check.

The package is a thin layer over the Java package of this library. It has named and default arguments,
and each function has a KDoc text. It does no calculation and no native call itself.

## Install from the source folder

The package is not in a registry. Build the C library, then compile the Java files and the Kotlin files of
this repository:

```sh
cargo build --release -p ricemath-pressure-capi
javac --release 22 -d kotlin/out/java $(find java/src java/generated -name '*.java')
kotlinc -jvm-target 22 -cp kotlin/out/java -d kotlin/out/classes \
    $(find kotlin/src/main -name '*.kt')
```

Put `kotlin/out/classes`, `kotlin/out/java` and `kotlin-stdlib.jar` on the class path. Run Java with
`--enable-native-access=ALL-UNNAMED` and with the property `ricemath.pressure.lib` set to the path of
`libricemath_pressure_capi.so` (or the file of your system).

## Example

```kotlin
import com.ricemath.pressure.PressureException
import com.ricemath.pressure.kotlin.lameHoopStress
import com.ricemath.pressure.kotlin.measured
import java.util.Locale

fun main() {
    // A number gives a number: hoop stress at the bore of a thick cylinder, in Pa.
    val hoop = lameHoopStress(pI = 50e6, pO = 0.0, rI = 0.05, rO = 0.1, r = 0.05)
    println("hoop stress: %.6e Pa".format(Locale.ROOT, hoop))

    // A measured number has a standard deviation, and the result has one too.
    val u = lameHoopStress(
        pI = measured(50e6, 1e6), pO = measured(0.0), rI = measured(0.05),
        rO = measured(0.1), r = measured(0.05),
    )
    println("with uncertainty: %.6e Pa, standard deviation %.6e Pa".format(Locale.ROOT, u.value, u.stdDev))

    // A wrong input throws a PressureException with kind, argument and reason.
    try {
        lameHoopStress(pI = 50e6, pO = 0.0, rI = 0.05, rO = 0.1, r = 0.5)
    } catch (e: PressureException) {
        println("error kind: " + e.kind())
    }
}
```

Compile it with `kotlinc -cp kotlin/out/classes:kotlin/out/java -d kotlin/out/classes kotlin/examples/Example.kt`.
Run it with `java --enable-native-access=ALL-UNNAMED -Dricemath.pressure.lib=PATH -cp CLASSPATH ExampleKt`.
The output is:

```text
hoop stress: 8.333333e+07 Pa
with uncertainty: 8.333333e+07 Pa, standard deviation 1.666667e+06 Pa
error kind: OutOfRange
```

## Errors

A wrong input throws `PressureException`. It has these fields:

- `kind()`: the kind, for example `OutOfRange`, `NotFinite`, `BadStdDev` or `BadCorrelation`.
- `argument()`: the name of the argument or of the setting.
- `reason()`: the reason in words.

## Results with a standard deviation

Call a function with `measured(value, stdDev)` in place of each number. `measured(value)` has standard
deviation 0. The result is an `Uncertain` with `value`, `stdDev` and `warning`, or a record that has an
`Uncertain` for each output. The standard deviations are independent unless you give a correlation matrix
as the argument `correlation`. The matrix is square, with one row for each measured argument. The
`warning` is `null`, or it has a `kind` (`near_limit` or `outside_calibration`) and the name of the `input`.
`hasWarning()` tells you which one it is.

## Settings

A function takes an optional argument `settings`. No function reads a setting yet, so the result does not
change. The class `Settings` is the class of the Java package; see the page for Java.

## Functions

Each function is a Kotlin function with the name in camel case. A result with several outputs is a record
with named fields. The `Measured` form shares the line of the plain form. The package has no `float` form.
A line that says "Not in this package" is a C function that this package does not call.

<!-- functions:start -->
| Call | What it does | Units (inputs and result) |
|---|---|---|
| `thinWallMembraneStresses(p, r, t, shape, ends)` | Thin-wall membrane stresses: p in Pa, r and t in m; with `Measured` arguments it gives an uncertain result | p Pa; r, t m; stresses Pa |
| `thinWallRequiredThickness(p, r, sigmaAllow, jointEfficiency, shape)` | Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa; with `Measured` arguments it gives an uncertain result | p, s Pa; r, t m |
| `lameRadialStress(pI, pO, rI, rO, r)` | Lame radial stress in Pa at radius r in m; with `Measured` arguments it gives an uncertain result | p Pa; radii m; result Pa |
| `lameHoopStress(pI, pO, rI, rO, r)` | Lame hoop stress in Pa at radius r in m; with `Measured` arguments it gives an uncertain result | p Pa; radii m; result Pa |
| `thickCylinderAxialStress(pI, pO, rI, rO, nu, ends)` | Axial stress of a thick cylinder in Pa; with `Measured` arguments it gives an uncertain result | p Pa; radii m; result Pa |
| `lameRadialDisplacement(pI, pO, rI, rO, r, eModulus, nu, ends)` | Radial movement in m at radius r; e_modulus in Pa; with `Measured` arguments it gives an uncertain result | p, E Pa; radii m; u m |
| `thickCylinderBoreCheck(pI, pO, rI, rO, nu, sy, ends)` | Stresses at the bore of a thick cylinder; sy in Pa; with `Measured` arguments it gives an uncertain result | p, Sy Pa; radii m; stresses Pa; n no unit |
| `thickSphereStresses(pI, pO, rI, rO, r)` | Stresses of a thick sphere at radius r in m; with `Measured` arguments it gives an uncertain result | p Pa; radii m; result Pa |
| `compoundCylinderInterfacePressure(delta, rI, rC, rO, eInner, nuInner, eOuter, nuOuter)` | Contact pressure in Pa of a shrink fit; delta is the radial interference in m; with `Measured` arguments it gives an uncertain result | delta, radii m; E, p Pa |
| `compoundCylinderStresses(delta, pI, pO, rI, rC, rO, eInner, nuInner, eOuter, nuOuter, r)` | Stresses of a compound cylinder at radius r in m; with `Measured` arguments it gives an uncertain result | delta, radii m; E, p, stresses Pa |
| `cylinderThicknessHoop(p, r, s, e)` | Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e; with `Measured` arguments it gives an uncertain result | p, s Pa; r, t m |
| `cylinderPressureHoop(t, r, s, e)` | Pressure in Pa of a cylinder wall t in m for the hoop stress limit; with `Measured` arguments it gives an uncertain result | t, r m; s, P Pa |
| `cylinderThicknessAxial(p, r, s, e)` | Wall thickness in m of a closed-end cylinder for the axial stress limit; with `Measured` arguments it gives an uncertain result | p, s Pa; r, t m |
| `cylinderPressureAxial(t, r, s, e)` | Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit; with `Measured` arguments it gives an uncertain result | t, r m; s, P Pa |
| `sphereThickness(p, r, s, e)` | Wall thickness in m of a sphere; with `Measured` arguments it gives an uncertain result | p, s Pa; r, t m |
| `spherePressure(t, r, s, e)` | Pressure in Pa of a sphere wall t in m; with `Measured` arguments it gives an uncertain result | t, r m; s, P Pa |
| `ellipsoidalHeadStresses(p, a, b, t)` | Membrane stresses of an ellipsoidal head; a and b in m; with `Measured` arguments it gives an uncertain result | p Pa; a, b, t m; result Pa |
| `ellipsoidalHeadThickness(p, a, b, s, e)` | Thickness in m of an ellipsoidal head; with `Measured` arguments it gives an uncertain result | p, s Pa; a, b, t m |
| `ellipsoidalHeadPressure(t, a, b, s, e)` | Pressure in Pa of an ellipsoidal head of wall t in m; with `Measured` arguments it gives an uncertain result | t, a, b m; s, P Pa |
| `conicalShellStresses(p, r, t, alpha)` | Stresses of a cone; alpha in rad; with `Measured` arguments it gives an uncertain result | p Pa; r, t m; alpha rad |
| `conicalShellThickness(p, r, s, e, alpha)` | Thickness in m of a cone; alpha in rad; with `Measured` arguments it gives an uncertain result | p, s Pa; r, t m; alpha rad |
| `conicalShellPressure(t, r, s, e, alpha)` | Pressure in Pa of a cone of wall t in m; alpha in rad; with `Measured` arguments it gives an uncertain result | t, r m; s, P Pa; alpha rad |
| `flatCircularCoverThickness(p, a, s, e, nu, edge)` | Thickness in m of a flat circular cover; with `Measured` arguments it gives an uncertain result | p, s Pa; a, t m |
| `flatCircularCoverPressure(t, a, s, e, nu, edge)` | Pressure in Pa of a flat circular cover of wall t in m; with `Measured` arguments it gives an uncertain result | t, a m; s, P Pa |
| `openingAreaBalance(d, tR, t, width, tN, tRn, height, extra)` | Area balance of an opening in m^2; with `Measured` arguments it gives an uncertain result | lengths m; areas m^2 |
| `flangeBoltLoads(g, b, p, gasketStressOperation, gasketStressSeating, boltStress)` | Flange bolt loads in N and the bolt area in m^2; with `Measured` arguments it gives an uncertain result | g, b m; stresses, p Pa; loads N; area m^2 |
| `externalCollapseLong(e, nu, t, d)` | Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m; with `Measured` arguments it gives an uncertain result | E Pa; t, D m (D to the neutral axis); result Pa |
| `externalCollapseFinite(e, nu, t, d, length)` | Finite-length collapse pressure in Pa: e in Pa, t, d and length in m; with `Measured` arguments it gives an uncertain result | E Pa; t, D, L m; result Pa |
| `externalCollapse(e, nu, t, d, length)` | The larger of the two collapse pressures in Pa, and the formula that governs; no uncertain form | E Pa; lengths m; result Pa and CollapseMode |
| `externalStrainFactor(nu, d, t, length)` | Hoop strain at elastic collapse (no unit): d, t and length in m; with `Measured` arguments it gives an uncertain result | lengths m; result has no unit |
| `largestUnsupportedLength(p, e, nu, t, d, designFactor)` | Longest unsupported length in m for the external pressure p in Pa and a design factor; no uncertain form | p, E Pa; lengths m; result m or AnyLength |
| `autofrettagePressure(rI, rO, c, sy, criterion)` | Autofrettage pressure in Pa: radii and c in m, sy in Pa; with `Measured` arguments it gives an uncertain result | radii m; Sy, p Pa |
| `autofrettageResidualStresses(rI, rO, c, sy, criterion, r)` | Residual stresses in Pa at radius r in m after autofrettage; with `Measured` arguments it gives an uncertain result | radii m; stresses Pa |
| `fullYieldPressure(rI, rO, sy, criterion)` | Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa; with `Measured` arguments it gives an uncertain result | radii m; Sy, p Pa |
| `thickCylinderThermalStress(e, alpha, nu, rI, rO, dt, r)` | Thermal stresses in Pa of a thick cylinder: dt in K, radii in m; with `Measured` arguments it gives an uncertain result | E Pa; alpha 1/K; dT K; radii m; stresses Pa |
| `pipePressureThickness(p, dO, s)` | Pipe wall in m for p and s in Pa and d_o in m; with `Measured` arguments it gives an uncertain result | p, s Pa; d_o, t m |
| `pipePressureThicknessSimple(p, dO, s)` | Pipe wall in m, p d_o / (2 s); with `Measured` arguments it gives an uncertain result | p, s Pa; d_o, t m |
| `pipePressureFromThickness(t, dO, s)` | Pressure in Pa of a pipe wall t in m; with `Measured` arguments it gives an uncertain result | p, s Pa; d_o, t m |
| `pipeThicknessWithAllowances(t, c)` | Wall plus allowances in m; with `Measured` arguments it gives an uncertain result | m |
| `pipeOrderThickness(tM, tol)` | Thickness in m to order for a mill tolerance tol (a fraction); with `Measured` arguments it gives an uncertain result | m; tol no unit |
| `pipeBendingStress(mIn, mOut, iIn, iOut, z)` | Bending stress in Pa from moments in N m and section modulus z in m^3; with `Measured` arguments it gives an uncertain result | moments N m; z m^3; stress Pa |
| `pipeTorsionStress(mT, z)` | Torsion stress in Pa: m_t in N m, z in m^3; with `Measured` arguments it gives an uncertain result | N m; m^3; Pa |
| `pipeDisplacementStress(sA, sB, sT)` | Displacement stress range in Pa; with `Measured` arguments it gives an uncertain result | Pa |
| `pipeSustainedStress(p, d, t, fAxial, mIn, mOut, mT, iIn, iOut, area, z)` | Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3; with `Measured` arguments it gives an uncertain result | p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3 |
| `pipeSustainedCheck(sL, sH)` | Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa); with `Measured` arguments it gives an uncertain result | Pa; ratio no unit |
| `saddleBendingMoments(q, l, r, h, a)` | Bending moments in N m of a vessel on two saddles: q in N, lengths in m; with `Measured` arguments it gives an uncertain result | q N; lengths m; moments N m |
| `saddleLongitudinalStress(m, r, t, k1)` | Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit; with `Measured` arguments it gives an uncertain result | N m; m; Pa |
| `saddleShearStress(v, r, t)` | Shear stress in Pa at a saddle: v in N, r and t in m; with `Measured` arguments it gives an uncertain result | N; m; Pa |
| `pipePressureThicknessBatch(p, dO, s, out)` | Batch form of {@link #pipePressureThickness}; no uncertain form | p, s Pa; d_o, t m |
| `pipePressureThicknessSimpleBatch(p, dO, s, out)` | Batch form of {@link #pipePressureThicknessSimple}; no uncertain form | p, s Pa; d_o, t m |
| `pipeBendingStressBatch(mIn, mOut, iIn, iOut, z, out)` | Batch form of {@link #pipeBendingStress}; no uncertain form | moments N m; z m^3; stress Pa |
| `pipeDisplacementStressBatch(sA, sB, sT, out)` | Batch form of {@link #pipeDisplacementStress}; no uncertain form | Pa |
| `saddleShearStressBatch(v, r, t, out)` | Batch form of {@link #saddleShearStress}; no uncertain form | N; m; Pa |
| `saddleLongitudinalStressBatch(m, r, t, k1, out)` | Batch form of {@link #saddleLongitudinalStress}; no uncertain form | N m; m; Pa |
| `cylinderThicknessHoopBatch(p, r, s, e, out)` | Batch form of {@link #cylinderThicknessHoop}; no uncertain form | p, s Pa; r, t m |
| `cylinderPressureHoopBatch(t, r, s, e, out)` | Batch form of {@link #cylinderPressureHoop}; no uncertain form | t, r m; s, P Pa |
<!-- functions:end -->

## Release notes

No release yet.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
