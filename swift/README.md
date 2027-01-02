<!-- user-page -->
# Swift

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Formulas for pressure vessels, thick cylinders and process piping, for Swift 6 on Linux. You give plain
numbers and get plain numbers. A number with a standard deviation gives a result with a standard
deviation. Units are SI (Pa, m, N); angles are in radians. This is a calculation aid, not a code check.
The package has no dependency. It calls the C library of this repository. The parts for iPhone and Mac
are not in this release.

## Install from the source folder

The package is not in a registry. Build the C library with cargo. Then use a path dependency on the
folder `swift/` in your `Package.swift`:

```sh
cargo build --release -p ricemath-pressure-capi
```

```swift
dependencies: [.package(path: "../ricemath-pressure/swift")],
```

Add the product `RiceMathPressure` to the target. When you build or test, tell the linker where the C
library is (the folder `target/release`), and use the same folder as the run path:

```sh
swift build -Xlinker -L -Xlinker target/release -Xlinker -rpath -Xlinker target/release
```

The script `swift/gate.sh` builds, tests and runs the example with these flags.

## Example

```swift
import RiceMathPressure

// A number gives a number: hoop stress at the bore of a thick cylinder, in Pa.
let hoop = try lameHoopStress(pI: 50e6, pO: 0, rI: 0.05, rO: 0.1, r: 0.05)
print("hoop stress: \(hoop) Pa")

// A Measured number gives a result with a standard deviation and an optional note.
let result = try lameHoopStress(
    pI: Measured(50e6, stdDev: 1e6), pO: .exact(0), rI: .exact(0.05), rO: .exact(0.1), r: .exact(0.05))
print("with uncertainty: \(result.value) Pa, standard deviation \(result.stdDev) Pa")
print("note: \(result.warning == nil ? "none" : "yes")")

// A wrong input throws a PressureError with the kind, the argument and the reason.
do {
    _ = try lameHoopStress(pI: 50e6, pO: 0, rI: 0.05, rO: 0.1, r: 0.5)
} catch let error as PressureError {
    print("error kind: \(error.kind)")
}
```

The program `RiceMathPressureExample` is this code. The output is:

```text
hoop stress: 83333333.33333333 Pa
with uncertainty: 83333333.33333333 Pa, standard deviation 1666666.6666666667 Pa
note: none
error kind: outOfRange
```

## Errors

A wrong input throws `PressureError`. It has these fields:

- `kind`: the kind, for example `outOfRange`, `notFinite`, `badStdDev`, `badCorrelation` or `lengthMismatch`.
- `argument`: the name of the argument.
- `reason`: the reason in words.
- `index`: for a bulk call, the number of the first row that failed (else `nil`).

Use `catch let error as PressureError` and read `error.kind`.

## Uncertain numbers

Each function that has an uncertain form accepts `Measured` arguments in place of numbers. Use
`Measured(value, stdDev: sd)` or `Measured.exact(value)`. The result is an `Uncertain`
(`value`, `stdDev` and `warning`), or a struct with an `Uncertain` for each output. The standard
deviations are independent unless you give a correlation matrix with the argument `correlation:`. The
matrix is square, with one row for each `Measured` argument. The `warning` is `nil` or a note. A note
has a `kind` (`nearLimit` or `outsideCalibration`) and the name of the `input`.

## Float and bulk calls

Each function has a `Double` form and a `Float` form. The `Float` form takes `Float` numbers and gives
`Float` results. It has less precision.

A bulk call (its name ends in `Batch`) takes one array for each input, all of the same length. It gives
an array of results. When a row is wrong, the call throws and `index` is the number of the row.

## Functions

Each function is a free function with the name in camel case. A result with several outputs is a struct
with named fields. The `Float` form and the `Measured` form have the same name and the same line. The
settings calls of the C library are not in this release.

<!-- functions:start -->
| Function | Inputs and result, with units | Forms |
|---|---|---|
| `thinWallMembraneStresses(p, r, t, shape, ends)` | Thin-wall membrane stresses: p in Pa, r and t in m. Result unit: p Pa; r, t m; stresses Pa. | Double, Float, Measured |
| `thinWallRequiredThickness(p, r, sigmaAllow, jointEfficiency, shape)` | Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa. Result unit: p, s Pa; r, t m. | Double, Float, Measured |
| `lameRadialStress(pI, pO, rI, rO, r)` | Lame radial stress in Pa at radius r in m. Result unit: p Pa; radii m; result Pa. | Double, Float, Measured |
| `lameHoopStress(pI, pO, rI, rO, r)` | Lame hoop stress in Pa at radius r in m. Result unit: p Pa; radii m; result Pa. | Double, Float, Measured |
| `thickCylinderAxialStress(pI, pO, rI, rO, nu, ends)` | Axial stress of a thick cylinder in Pa. Result unit: p Pa; radii m; result Pa. | Double, Float, Measured |
| `lameRadialDisplacement(pI, pO, rI, rO, r, eModulus, nu, ends)` | Radial movement in m at radius r; e_modulus in Pa. Result unit: p, E Pa; radii m; u m. | Double, Float, Measured |
| `thickCylinderBoreCheck(pI, pO, rI, rO, nu, sy, ends)` | Stresses at the bore of a thick cylinder; sy in Pa. Result unit: p, Sy Pa; radii m; stresses Pa; n no unit. | Double, Float, Measured |
| `thickSphereStresses(pI, pO, rI, rO, r)` | Stresses of a thick sphere at radius r in m. Result unit: p Pa; radii m; result Pa. | Double, Float, Measured |
| `compoundCylinderInterfacePressure(delta, rI, rC, rO, eInner, nuInner, eOuter, nuOuter)` | Contact pressure in Pa of a shrink fit; delta is the radial interference in m. Result unit: delta, radii m; E, p Pa. | Double, Float, Measured |
| `compoundCylinderStresses(delta, pI, pO, rI, rC, rO, eInner, nuInner, eOuter, nuOuter, r)` | Stresses of a compound cylinder at radius r in m. Result unit: delta, radii m; E, p, stresses Pa. | Double, Float, Measured |
| `cylinderThicknessHoop(p, r, s, e)` | Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e. Result unit: p, s Pa; r, t m. | Double, Float, Measured |
| `cylinderPressureHoop(t, r, s, e)` | Pressure in Pa of a cylinder wall t in m for the hoop stress limit. Result unit: t, r m; s, P Pa. | Double, Float, Measured |
| `cylinderThicknessAxial(p, r, s, e)` | Wall thickness in m of a closed-end cylinder for the axial stress limit. Result unit: p, s Pa; r, t m. | Double, Float, Measured |
| `cylinderPressureAxial(t, r, s, e)` | Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit. Result unit: t, r m; s, P Pa. | Double, Float, Measured |
| `sphereThickness(p, r, s, e)` | Wall thickness in m of a sphere. Result unit: p, s Pa; r, t m. | Double, Float, Measured |
| `spherePressure(t, r, s, e)` | Pressure in Pa of a sphere wall t in m. Result unit: t, r m; s, P Pa. | Double, Float, Measured |
| `ellipsoidalHeadStresses(p, a, b, t)` | Membrane stresses of an ellipsoidal head; a and b in m. Result unit: p Pa; a, b, t m; result Pa. | Double, Float, Measured |
| `ellipsoidalHeadThickness(p, a, b, s, e)` | Thickness in m of an ellipsoidal head. Result unit: p, s Pa; a, b, t m. | Double, Float, Measured |
| `ellipsoidalHeadPressure(t, a, b, s, e)` | Pressure in Pa of an ellipsoidal head of wall t in m. Result unit: t, a, b m; s, P Pa. | Double, Float, Measured |
| `conicalShellStresses(p, r, t, alpha)` | Stresses of a cone; alpha in rad. Result unit: p Pa; r, t m; alpha rad. | Double, Float, Measured |
| `conicalShellThickness(p, r, s, e, alpha)` | Thickness in m of a cone; alpha in rad. Result unit: p, s Pa; r, t m; alpha rad. | Double, Float, Measured |
| `conicalShellPressure(t, r, s, e, alpha)` | Pressure in Pa of a cone of wall t in m; alpha in rad. Result unit: t, r m; s, P Pa; alpha rad. | Double, Float, Measured |
| `flatCircularCoverThickness(p, a, s, e, nu, edge)` | Thickness in m of a flat circular cover. Result unit: p, s Pa; a, t m. | Double, Float, Measured |
| `flatCircularCoverPressure(t, a, s, e, nu, edge)` | Pressure in Pa of a flat circular cover of wall t in m. Result unit: t, a m; s, P Pa. | Double, Float, Measured |
| `openingAreaBalance(d, tR, t, width, tN, tRn, height, extra)` | Area balance of an opening in m^2. Result unit: lengths m; areas m^2. | Double, Float, Measured |
| `flangeBoltLoads(g, b, p, gasketStressOperation, gasketStressSeating, boltStress)` | Flange bolt loads in N and the bolt area in m^2. Result unit: g, b m; stresses, p Pa; loads N; area m^2. | Double, Float, Measured |
| `externalCollapseLong(e, nu, t, d)` | Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m. Result unit: E Pa; t, D m (D to the neutral axis); result Pa. | Double, Float, Measured |
| `externalCollapseFinite(e, nu, t, d, length)` | Finite-length collapse pressure in Pa: e in Pa, t, d and length in m. Result unit: E Pa; t, D, L m; result Pa. | Double, Float, Measured |
| `externalCollapse(e, nu, t, d, length)` | The larger of the two collapse pressures in Pa, and the formula that governs. Result unit: E Pa; lengths m; result Pa and CollapseMode. | Double, Float |
| `externalStrainFactor(nu, d, t, length)` | Hoop strain at elastic collapse (no unit): d, t and length in m. Result unit: lengths m; result has no unit. | Double, Float, Measured |
| `largestUnsupportedLength(p, e, nu, t, d, designFactor)` | Longest unsupported length in m for the external pressure p in Pa and a design factor. Result unit: p, E Pa; lengths m; result m or AnyLength. | Double, Float |
| `autofrettagePressure(rI, rO, c, sy, criterion)` | Autofrettage pressure in Pa: radii and c in m, sy in Pa. Result unit: radii m; Sy, p Pa. | Double, Float, Measured |
| `autofrettageResidualStresses(rI, rO, c, sy, criterion, r)` | Residual stresses in Pa at radius r in m after autofrettage. Result unit: radii m; stresses Pa. | Double, Float, Measured |
| `fullYieldPressure(rI, rO, sy, criterion)` | Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa. Result unit: radii m; Sy, p Pa. | Double, Float, Measured |
| `thickCylinderThermalStress(e, alpha, nu, rI, rO, dt, r)` | Thermal stresses in Pa of a thick cylinder: dt in K, radii in m. Result unit: E Pa; alpha 1/K; dT K; radii m; stresses Pa. | Double, Float, Measured |
| `pipePressureThickness(p, dO, s)` | Pipe wall in m for p and s in Pa and d_o in m. Result unit: p, s Pa; d_o, t m. | Double, Float, Measured |
| `pipePressureThicknessSimple(p, dO, s)` | Pipe wall in m, p d_o / (2 s). Result unit: p, s Pa; d_o, t m. | Double, Float, Measured |
| `pipePressureFromThickness(t, dO, s)` | Pressure in Pa of a pipe wall t in m. Result unit: p, s Pa; d_o, t m. | Double, Float, Measured |
| `pipeThicknessWithAllowances(t, c)` | Wall plus allowances in m. Result unit: m. | Double, Float, Measured |
| `pipeOrderThickness(tM, tol)` | Thickness in m to order for a mill tolerance tol (a fraction). Result unit: m; tol no unit. | Double, Float, Measured |
| `pipeBendingStress(mIn, mOut, iIn, iOut, z)` | Bending stress in Pa from moments in N m and section modulus z in m^3. Result unit: moments N m; z m^3; stress Pa. | Double, Float, Measured |
| `pipeTorsionStress(mT, z)` | Torsion stress in Pa: m_t in N m, z in m^3. Result unit: N m; m^3; Pa. | Double, Float, Measured |
| `pipeDisplacementStress(sA, sB, sT)` | Displacement stress range in Pa. Result unit: Pa. | Double, Float, Measured |
| `pipeSustainedStress(p, d, t, fAxial, mIn, mOut, mT, iIn, iOut, area, z)` | Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3. Result unit: p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3. | Double, Float, Measured |
| `pipeSustainedCheck(sL, sH)` | Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa). Result unit: Pa; ratio no unit. | Double, Float, Measured |
| `saddleBendingMoments(q, l, r, h, a)` | Bending moments in N m of a vessel on two saddles: q in N, lengths in m. Result unit: q N; lengths m; moments N m. | Double, Float, Measured |
| `saddleLongitudinalStress(m, r, t, k1)` | Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit. Result unit: N m; m; Pa. | Double, Float, Measured |
| `saddleShearStress(v, r, t)` | Shear stress in Pa at a saddle: v in N, r and t in m. Result unit: N; m; Pa. | Double, Float, Measured |
| `pipePressureThicknessBatch(p, dO, s)` | Batch pipe_pressure_thickness: inputs in Pa, m, Pa; results in m. | Double, Float; bulk |
| `pipePressureThicknessSimpleBatch(p, dO, s)` | Batch pipe_pressure_thickness_simple: inputs in Pa, m, Pa; results in m. | Double, Float; bulk |
| `pipeBendingStressBatch(mIn, mOut, iIn, iOut, z)` | Batch pipe_bending_stress: inputs in N m, N m, factors, factors, m^3; results in Pa. | Double, Float; bulk |
| `pipeDisplacementStressBatch(sA, sB, sT)` | Batch pipe_displacement_stress: inputs in Pa; results in Pa. | Double, Float; bulk |
| `saddleShearStressBatch(v, r, t)` | Batch saddle_shear_stress: inputs in N, m, m; results in Pa. | Double, Float; bulk |
| `saddleLongitudinalStressBatch(m, r, t, k1)` | Batch saddle_longitudinal_stress: inputs in N m, m, m, factor; results in Pa. | Double, Float; bulk |
| `cylinderThicknessHoopBatch(p, r, s, e)` | Batch cylinder_thickness_hoop: inputs in Pa, m, Pa, joint factor; results in m. | Double, Float; bulk |
| `cylinderPressureHoopBatch(t, r, s, e)` | Batch cylinder_pressure_hoop: inputs in m, m, Pa, joint factor; results in Pa. | Double, Float; bulk |
<!-- functions:end -->

## Release notes

- 0.1.0: first version, for Swift 6 on Linux. All functions of the C header, the `Float` forms, the
  uncertain forms and the bulk calls. The settings calls and the parts for iPhone and Mac are not in
  this release.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
