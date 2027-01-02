<!-- user-page -->
# PHP

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Formulas for pressure vessels, thick cylinders and process piping, for PHP 8.2 or later. You give plain
numbers and get plain numbers. A number with a standard deviation gives a result with a standard
deviation. Units are SI (Pa, m, N); angles are in radians. This is a calculation aid, not a code check.
The package needs the PHP extension `ffi` and no other package. It calls the C library of this
repository. The C library has no single precision (`float`) form, so each call uses `float` PHP
numbers, which are double precision.

## Install from the source folder

The package is not in a registry. Copy the folder `php/` to your project, build the C library with
cargo, and use a Composer path repository:

```sh
cargo build --release -p ricemath-pressure-capi
```

```json
{
    "repositories": [{"type": "path", "url": "php"}],
    "require": {"ricemath/pressure": "*@dev"}
}
```

Without Composer, use `require 'php/src/autoload.php';`.

The package looks for the C library in this order: the variable `RICEMATH_PRESSURE_LIB` (the path of the
file), the folder `php/lib/`, then the search of your system. When it finds none, the exception names
each place that it tried.

### The ffi setting and a web server

The command line allows `ffi` when you start PHP with `-d ffi.enable=1`. A web server runs PHP with
`ffi.enable=preload` by default, and then `FFI::cdef` is not allowed in a request. Choose one of these:

- Set `ffi.enable=1` in the `php.ini` of the web server. This is the simple way.
- Keep `ffi.enable=preload`. Write a preload script (the setting `opcache.preload`) that calls
  `FFI::load` on a header file with `FFI_LIB` set to the C library, and use the preloaded library
  in your own code.

Use `ffi.enable=1` for the command line and for the tests of this package.

## Example

Run it from the folder that holds `php/`, with the variable `RICEMATH_PRESSURE_LIB` set:

```php
<?php

declare(strict_types=1);

require 'php/src/autoload.php';

use RiceMath\Pressure\Measured;
use RiceMath\Pressure\Pressure;
use RiceMath\Pressure\PressureException;

// A number gives a number: hoop stress at the bore of a thick cylinder, in Pa.
$hoop = Pressure::lameHoopStress(50e6, 0.0, 0.05, 0.1, 0.05);
printf("hoop stress: %.6e Pa\n", $hoop);

// A Measured argument gives an uncertain result.
$u = Pressure::lameHoopStressUncertain(
    new Measured(50e6, 1e6),
    Measured::exact(0.0),
    Measured::exact(0.05),
    Measured::exact(0.1),
    Measured::exact(0.05),
);
printf("with uncertainty: %.6e Pa, standard deviation %.6e Pa\n", $u->value, $u->stdDev);

// A wrong input throws a PressureException with kind, argument and reason.
try {
    Pressure::lameHoopStress(50e6, 0.0, 0.05, 0.1, 0.5);
} catch (PressureException $e) {
    echo 'error kind: ', $e->kind->name, "\n";
}
```

Run it with `php -d ffi.enable=1 example.php`. The output is:

Output:

```text
hoop stress: 8.333333e+7 Pa
with uncertainty: 8.333333e+7 Pa, standard deviation 1.666667e+6 Pa
error kind: OutOfRange
```

## Errors

A wrong input throws `RiceMath\Pressure\PressureException`. It has these fields:

- `kind`: the kind, an `ErrorKind` value, for example `OutOfRange`, `BadStdDev` or `BadCorrelation`.
- `argument`: the name of the argument.
- `reason`: the reason in words.
- `configLine`, `start` and `end`: the place in a config text (the C fields `line`, `start`, `end`).
- `badIndex`: for a `bulk` call, the index of the first bad row, or `null`.

## Uncertain numbers

Each function that has an uncertain form has a second method with the name that ends in `Uncertain`. It
takes `Measured` arguments in place of numbers: `new Measured($value, $stdDev)` or
`Measured::exact($value)`. The last argument is a correlation matrix, or `null` for independent
numbers. The matrix is square, with one row for each `Measured` argument. The result is an `Uncertain`
with `value`, `stdDev`, `warning` and `warningInput`, or an object with one `Uncertain` for each output.
The note is `$u->note()`: an empty text when there is no warning, else `NearLimit` or
`OutsideCalibration` and the name of the input.

## Functions

Each function is a static method of `RiceMath\Pressure\Pressure` in camel case. A result with several
outputs is an object with named fields. The choices are enums (`Shape`, `Ends`, `CoverEdge`, `Criterion`).
A `bulk` call (the name ends in `Batch`) takes one list of numbers for each input and gives a list of
results. There is no `float` form: the table has the plain, uncertain and bulk forms on one line.

<!-- functions:start -->
| Call | What it does | Units | Other forms |
| --- | --- | --- | --- |
| `Pressure::thinWallMembraneStresses(p, r, t, shape, ends)` | Thin-wall membrane stresses: p in Pa, r and t in m. | p Pa; r, t m; stresses Pa | `thinWallMembraneStressesUncertain` |
| `Pressure::thinWallRequiredThickness(p, r, sigmaAllow, jointEfficiency, shape)` | Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa. | p, s Pa; r, t m | `thinWallRequiredThicknessUncertain` |
| `Pressure::lameRadialStress(pI, pO, rI, rO, r)` | Lame radial stress in Pa at radius r in m. | p Pa; radii m; result Pa | `lameRadialStressUncertain` |
| `Pressure::lameHoopStress(pI, pO, rI, rO, r)` | Lame hoop stress in Pa at radius r in m. | p Pa; radii m; result Pa | `lameHoopStressUncertain` |
| `Pressure::thickCylinderAxialStress(pI, pO, rI, rO, nu, ends)` | Axial stress of a thick cylinder in Pa. | p Pa; radii m; result Pa | `thickCylinderAxialStressUncertain` |
| `Pressure::lameRadialDisplacement(pI, pO, rI, rO, r, eModulus, nu, ends)` | Radial movement in m at radius r; e_modulus in Pa. | p, E Pa; radii m; u m | `lameRadialDisplacementUncertain` |
| `Pressure::thickCylinderBoreCheck(pI, pO, rI, rO, nu, sy, ends)` | Stresses at the bore of a thick cylinder; sy in Pa. | p, Sy Pa; radii m; stresses Pa; n no unit | `thickCylinderBoreCheckUncertain` |
| `Pressure::thickSphereStresses(pI, pO, rI, rO, r)` | Stresses of a thick sphere at radius r in m. | p Pa; radii m; result Pa | `thickSphereStressesUncertain` |
| `Pressure::compoundCylinderInterfacePressure(delta, rI, rC, rO, eInner, nuInner, eOuter, nuOuter)` | Contact pressure in Pa of a shrink fit; delta is the radial interference in m. | delta, radii m; E, p Pa | `compoundCylinderInterfacePressureUncertain` |
| `Pressure::compoundCylinderStresses(delta, pI, pO, rI, rC, rO, eInner, nuInner, eOuter, nuOuter, r)` | Stresses of a compound cylinder at radius r in m. | delta, radii m; E, p, stresses Pa | `compoundCylinderStressesUncertain` |
| `Pressure::cylinderThicknessHoop(p, r, s, e)` | Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e. | p, s Pa; r, t m | `cylinderThicknessHoopUncertain`, `cylinderThicknessHoopBatch` |
| `Pressure::cylinderPressureHoop(t, r, s, e)` | Pressure in Pa of a cylinder wall t in m for the hoop stress limit. | t, r m; s, P Pa | `cylinderPressureHoopUncertain`, `cylinderPressureHoopBatch` |
| `Pressure::cylinderThicknessAxial(p, r, s, e)` | Wall thickness in m of a closed-end cylinder for the axial stress limit. | p, s Pa; r, t m | `cylinderThicknessAxialUncertain` |
| `Pressure::cylinderPressureAxial(t, r, s, e)` | Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit. | t, r m; s, P Pa | `cylinderPressureAxialUncertain` |
| `Pressure::sphereThickness(p, r, s, e)` | Wall thickness in m of a sphere. | p, s Pa; r, t m | `sphereThicknessUncertain` |
| `Pressure::spherePressure(t, r, s, e)` | Pressure in Pa of a sphere wall t in m. | t, r m; s, P Pa | `spherePressureUncertain` |
| `Pressure::ellipsoidalHeadStresses(p, a, b, t)` | Membrane stresses of an ellipsoidal head; a and b in m. | p Pa; a, b, t m; result Pa | `ellipsoidalHeadStressesUncertain` |
| `Pressure::ellipsoidalHeadThickness(p, a, b, s, e)` | Thickness in m of an ellipsoidal head. | p, s Pa; a, b, t m | `ellipsoidalHeadThicknessUncertain` |
| `Pressure::ellipsoidalHeadPressure(t, a, b, s, e)` | Pressure in Pa of an ellipsoidal head of wall t in m. | t, a, b m; s, P Pa | `ellipsoidalHeadPressureUncertain` |
| `Pressure::conicalShellStresses(p, r, t, alpha)` | Stresses of a cone; alpha in rad. | p Pa; r, t m; alpha rad | `conicalShellStressesUncertain` |
| `Pressure::conicalShellThickness(p, r, s, e, alpha)` | Thickness in m of a cone; alpha in rad. | p, s Pa; r, t m; alpha rad | `conicalShellThicknessUncertain` |
| `Pressure::conicalShellPressure(t, r, s, e, alpha)` | Pressure in Pa of a cone of wall t in m; alpha in rad. | t, r m; s, P Pa; alpha rad | `conicalShellPressureUncertain` |
| `Pressure::flatCircularCoverThickness(p, a, s, e, nu, edge)` | Thickness in m of a flat circular cover. | p, s Pa; a, t m | `flatCircularCoverThicknessUncertain` |
| `Pressure::flatCircularCoverPressure(t, a, s, e, nu, edge)` | Pressure in Pa of a flat circular cover of wall t in m. | t, a m; s, P Pa | `flatCircularCoverPressureUncertain` |
| `Pressure::openingAreaBalance(d, tR, t, width, tN, tRn, height, extra)` | Area balance of an opening in m^2. | lengths m; areas m^2 | `openingAreaBalanceUncertain` |
| `Pressure::flangeBoltLoads(g, b, p, gasketStressOperation, gasketStressSeating, boltStress)` | Flange bolt loads in N and the bolt area in m^2. | g, b m; stresses, p Pa; loads N; area m^2 | `flangeBoltLoadsUncertain` |
| `Pressure::externalCollapseLong(e, nu, t, d)` | Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m. | E Pa; t, D m (D to the neutral axis); result Pa | `externalCollapseLongUncertain` |
| `Pressure::externalCollapseFinite(e, nu, t, d, length)` | Finite-length collapse pressure in Pa: e in Pa, t, d and length in m. | E Pa; t, D, L m; result Pa | `externalCollapseFiniteUncertain` |
| `Pressure::externalCollapse(e, nu, t, d, length)` | The larger of the two collapse pressures in Pa, and the formula that governs. | E Pa; lengths m; result Pa and CollapseMode | - |
| `Pressure::externalStrainFactor(nu, d, t, length)` | Hoop strain at elastic collapse (no unit): d, t and length in m. | lengths m; result has no unit | `externalStrainFactorUncertain` |
| `Pressure::largestUnsupportedLength(p, e, nu, t, d, designFactor)` | Longest unsupported length in m for the external pressure p in Pa and a design factor. | p, E Pa; lengths m; result m or AnyLength | - |
| `Pressure::autofrettagePressure(rI, rO, c, sy, criterion)` | Autofrettage pressure in Pa: radii and c in m, sy in Pa. | radii m; Sy, p Pa | `autofrettagePressureUncertain` |
| `Pressure::autofrettageResidualStresses(rI, rO, c, sy, criterion, r)` | Residual stresses in Pa at radius r in m after autofrettage. | radii m; stresses Pa | `autofrettageResidualStressesUncertain` |
| `Pressure::fullYieldPressure(rI, rO, sy, criterion)` | Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa. | radii m; Sy, p Pa | `fullYieldPressureUncertain` |
| `Pressure::thickCylinderThermalStress(e, alpha, nu, rI, rO, dt, r)` | Thermal stresses in Pa of a thick cylinder: dt in K, radii in m. | E Pa; alpha 1/K; dT K; radii m; stresses Pa | `thickCylinderThermalStressUncertain` |
| `Pressure::pipePressureThickness(p, dO, s)` | Pipe wall in m for p and s in Pa and d_o in m. | p, s Pa; d_o, t m | `pipePressureThicknessUncertain`, `pipePressureThicknessBatch` |
| `Pressure::pipePressureThicknessSimple(p, dO, s)` | Pipe wall in m, p d_o / (2 s). | p, s Pa; d_o, t m | `pipePressureThicknessSimpleUncertain`, `pipePressureThicknessSimpleBatch` |
| `Pressure::pipePressureFromThickness(t, dO, s)` | Pressure in Pa of a pipe wall t in m. | p, s Pa; d_o, t m | `pipePressureFromThicknessUncertain` |
| `Pressure::pipeThicknessWithAllowances(t, c)` | Wall plus allowances in m. | m | `pipeThicknessWithAllowancesUncertain` |
| `Pressure::pipeOrderThickness(tM, tol)` | Thickness in m to order for a mill tolerance tol (a fraction). | m; tol no unit | `pipeOrderThicknessUncertain` |
| `Pressure::pipeBendingStress(mIn, mOut, iIn, iOut, z)` | Bending stress in Pa from moments in N m and section modulus z in m^3. | moments N m; z m^3; stress Pa | `pipeBendingStressUncertain`, `pipeBendingStressBatch` |
| `Pressure::pipeTorsionStress(mT, z)` | Torsion stress in Pa: m_t in N m, z in m^3. | N m; m^3; Pa | `pipeTorsionStressUncertain` |
| `Pressure::pipeDisplacementStress(sA, sB, sT)` | Displacement stress range in Pa. | Pa | `pipeDisplacementStressUncertain`, `pipeDisplacementStressBatch` |
| `Pressure::pipeSustainedStress(p, d, t, fAxial, mIn, mOut, mT, iIn, iOut, area, z)` | Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3. | p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3 | `pipeSustainedStressUncertain` |
| `Pressure::pipeSustainedCheck(sL, sH)` | Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa). | Pa; ratio no unit | `pipeSustainedCheckUncertain` |
| `Pressure::saddleBendingMoments(q, l, r, h, a)` | Bending moments in N m of a vessel on two saddles: q in N, lengths in m. | q N; lengths m; moments N m | `saddleBendingMomentsUncertain` |
| `Pressure::saddleLongitudinalStress(m, r, t, k1)` | Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit. | N m; m; Pa | `saddleLongitudinalStressUncertain`, `saddleLongitudinalStressBatch` |
| `Pressure::saddleShearStress(v, r, t)` | Shear stress in Pa at a saddle: v in N, r and t in m. | N; m; Pa | `saddleShearStressUncertain`, `saddleShearStressBatch` |
<!-- functions:end -->

## Release notes

- 0.1.0: first version. The formulas of the C header, the uncertain forms, the bulk calls and the
  errors. The settings block of the C library is not in this version.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
