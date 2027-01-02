<!-- user-page -->
# ricemath-pressure for Go

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

This library calculates stresses in pressure vessels. It is a Go port of the Rust crate `ricemath-pressure`. It uses only the Go standard library.

This version has all functions of the modules `cylinder`, `external`, `limit`, `piping` and `thickness`.

## Install

Use the source folder of the repository. In your own module, add a `replace` line:

```
require github.com/ricemath/ricemath-pressure/go v0.0.0
replace github.com/ricemath/ricemath-pressure/go => /path/to/ricemath-pressure/go
```

## Example

```go
package main

import (
	"fmt"

	pressure "github.com/ricemath/ricemath-pressure/go"
)

func main() {
	s, err := pressure.LameHoopStress(50e6, 0, 0.05, 0.1, 0.05)
	if err != nil {
		fmt.Println("error:", err)
		return
	}
	fmt.Printf("hoop stress: %.1f Pa\n", s)
}
```

Output:

```
hoop stress: 83333333.3 Pa
```

## Errors

Each function gives a value and an error. The error is a `*pressure.Error`. Use `errors.Is(err, pressure.ErrOutOfRange)` to test the kind. Use `errors.As` to read the field `Name`, the argument that caused the error.

## Uncertainty

Each function has a form that ends in `U` and a form that ends in `Propagate`. Make a measured number with `pressure.NewMeasured(value, stdDev)`. Use `pressure.Exact(value)` for a number without uncertainty. `Propagate` takes values, standard deviations and an optional correlation matrix (`nil` for none). It gives the output, its standard deviation and the gradient.

## Settings

Start with `s := pressure.SettingsDefault()`. It returns a fresh copy of the CODATA 2022 physical constants, with their standard deviations. The vessel and piping formulas use no setting, so they take no settings argument.

- `SettingsGet(s, key)` reads a measured constant; a key ending in `_sd` reads its standard deviation.
- `SettingsSet(&s, key, value)` sets a `Measured` constant or a standard deviation.
- `SettingsSetFraction(&s, key, num, den)` sets an exact fraction of two integers.
- `SettingsSetNamed(&s, "constants", "codata2022")` restores the named constants.
- `SettingsValidate(s)` checks ranges and standard deviations.
- `SettingsApplyYAML(&s, text)` applies the supported YAML subset and returns the number of entries. An error leaves `s` unchanged. `ConfigError` gives the kind, line and byte span.
- `SettingsYAML(s)` writes the full configuration with citation keys.
- `SettingsFingerprint(s)` returns its FNV-1a fingerprint, compatible with the core. It is not a security hash.
- `SettingsInfoCount()` gives the metadata count, and `SettingsInfo(index)` reads a metadata entry starting at index zero.

Numeric keys are `constants.gravitational_constant`, `constants.speed_of_light`, `constants.planck_constant`, `constants.boltzmann_constant`, `constants.elementary_charge` and `constants.stefan_boltzmann_constant`.

## Functions

All values are in SI units: pressure in Pa, length in m. Each function has the plain call, the `U` form and the `Propagate` form, except `ExternalCollapse` and `LargestUnsupportedLength` (plain call only). `Criterion` is `Tresca` or `VonMisesClosedEnds`. The array calls (`_batch`) are not in Go: use a loop. `EndCondition` is `EndOpen`, `EndClosed` or `EndPlaneStrain`. `Shape` is `ShapeCylinder` or `ShapeSphere`. A function with several outputs gives a struct (for example `BoreCheck`); its `U` form gives a struct of `Field` values (a value with a standard deviation, or `Err` where there is no standard deviation), and its `Propagate` form gives `PropagatedSet` with one gradient row for each output, in the order of the fields.

Thin walls and thick cylinders (`cylinder`):

- `ThinWallMembraneStresses(p, r, t, shape, ends)`: hoop, axial and mean radial stress of a thin wall in Pa. Inputs: pressure (Pa), radius (m), thickness (m).
- `ThinWallRequiredThickness(p, r, sigmaAllow, jointEfficiency, shape)`: required thickness in m, `p r / (eff s)` or `p r / (2 eff s)`. `sigmaAllow` in Pa, `jointEfficiency` in (0, 1].
- `LameRadialStress(pI, pO, rI, rO, r)`: radial stress in Pa at radius `r` of a thick cylinder. Inputs: inner and outer pressure (Pa), inner and outer radius (m), radius (m). It needs `0 < rI < rO` and `rI <= r <= rO`.
- `LameHoopStress(pI, pO, rI, rO, r)`: hoop stress in Pa. Same inputs.
- `ThickCylinderAxialStress(pI, pO, rI, rO, nu, ends)`: axial stress in Pa for each end condition. `nu` is Poisson's ratio in [-1, 0.5].
- `LameRadialDisplacement(pI, pO, rI, rO, r, eModulus, nu, ends)`: radial movement `u` in m. `eModulus` in Pa.
- `ThickCylinderBoreCheck(pI, pO, rI, rO, nu, sy, ends)`: radial, hoop and axial stress at the bore (Pa), von Mises and Tresca stress (Pa), and the safety factor `Sy / von Mises`. `sy` is the yield stress in Pa.
- `ThickSphereStresses(pI, pO, rI, rO, r)`: radial and hoop stress in Pa of a thick sphere. Same inputs as `LameRadialStress`.
- `CompoundCylinderInterfacePressure(delta, rI, rC, rO, eInner, nuInner, eOuter, nuOuter)`: contact pressure in Pa of a shrink fit with open ends. `delta` is the interference in m.
- `CompoundCylinderStresses(delta, pI, pO, rI, rC, rO, eInner, nuInner, eOuter, nuOuter, r)`: radial and hoop stress in Pa of a shrink fit plus the stress of `pI` and `pO`; use one material when a pressure is not 0.

External pressure (`external`):

- `ExternalCollapseLong(e, nu, t, d)`: collapse pressure in Pa of a long tube, `2 E/(1 - nu^2) (t/D)^3`. `e` in Pa, `t` and `d` in m (`d` is the diameter to the neutral axis).
- `ExternalCollapseFinite(e, nu, t, d, length)`: collapse pressure in Pa of a tube of finite `length` (m), formula [9] of report 385.
- `ExternalCollapse(e, nu, t, d, length)`: the larger of the two, with `Governing` (`LongTube` or `FiniteLength`).
- `ExternalStrainFactor(nu, d, t, length)`: `p_cr D/(2 t E)`, derived; it is not a value of a code chart.

Limits (`limit`):

- `LargestUnsupportedLength(p, e, nu, t, d, designFactor)`: `LengthLimit` with `AnyLength` or the largest unsupported `Length` in m for the pressure `p` (Pa) times `designFactor`. `e` in Pa, `t` and `d` in m.
- `AutofrettagePressure(rI, rO, c, sy, criterion)`: pressure in Pa that brings the plastic zone to radius `c` (m). Radii in m, `sy` in Pa.
- `FullYieldPressure(rI, rO, sy, criterion)`: `2 k Sy ln(rO/rI)` in Pa; it is not a burst pressure.
- `AutofrettageResidualStresses(rI, rO, c, sy, criterion, r)`: residual radial and hoop stress in Pa at radius `r` (m), and the flag `BoreReyields`. The `U` form gives `RadialHoopU`.
- `ThickCylinderThermalStress(e, alpha, nu, rI, rO, dt, r)`: radial, hoop and axial thermal stress in Pa (`ThermalStresses`). `e` in Pa, `alpha` in 1/K, `dt` in K, radii in m.

Piping (`piping`):

- `PipePressureThickness(p, dO, s)`: wall thickness in m from the Lame hoop stress at the bore. `p` and `s` in Pa, `dO` in m.
- `PipePressureThicknessSimple(p, dO, s)`: `p dO / (2 s)` in m.
- `PipePressureFromThickness(t, dO, s)`: pressure in Pa of a wall of thickness `t` (m).
- `PipeThicknessWithAllowances(t, c)`: `t + c` in m.
- `PipeOrderThickness(tM, tol)`: `tM / (1 - tol)` in m; `tol` is in [0, 1).
- `PipeBendingStress(mIn, mOut, iIn, iOut, z)`: combined bending stress in Pa. Moments in N m, `z` (section modulus) in m^3.
- `PipeTorsionStress(mT, z)`: `mT / (2 z)` in Pa.
- `PipeDisplacementStress(sA, sB, sT)`: `sqrt((abs(sA) + sB)^2 + 4 sT^2)` in Pa.
- `PipeSustainedStress(p, d, t, fAxial, mIn, mOut, mT, iIn, iOut, area, z)`: sustained stress in Pa (axial stress with the pressure force, then the same combination).
- `PipeSustainedCheck(sL, sH)`: `SustainedCheck` with `Ratio` (`sL/sH`) and `Margin` (`sH - sL`, Pa).
- `SaddleBendingMoments(q, l, r, h, a)`: `SaddleMoments` with `Midspan` and `Saddle` in N m.
- `SaddleLongitudinalStress(m, r, t, k1)`: `m / (k1 pi r^2 t)` in Pa; `k1` is an argument.
- `SaddleShearStress(v, r, t)`: `v / (pi r t)` in Pa.

Wall thickness, heads, covers, openings and bolts (`thickness`). `s` is the largest permitted stress in Pa and `e` a weld efficiency above 0 and at most 1. The corrosion allowance is not added. `CoverEdge` is `CoverClamped` or `CoverFreeTurning`. These functions use no setting, so they have no `With` forms. Results with several outputs are the structs `EllipsoidalHeadResult`, `ConicalShellResult`, `OpeningBalance` and `FlangeBoltResult`.

- `CylinderThicknessHoop(p, r, s, e)`: wall thickness in m of a cylinder with the Lame hoop stress at the bore equal to `s e`. `p` in Pa (0 up to below `s e`), `r` in m.
- `CylinderPressureHoop(t, r, s, e)`: the inverse, pressure in Pa for the thickness `t` in m.
- `CylinderThicknessAxial(p, r, s, e)`: thickness in m of a cylinder with closed ends, axial stress at the bore equal to `s e`.
- `CylinderPressureAxial(t, r, s, e)`: the inverse, pressure in Pa.
- `SphereThickness(p, r, s, e)`: thickness in m of a sphere (Lame). `p` in Pa below `2 s e`.
- `SpherePressure(t, r, s, e)`: the inverse, pressure in Pa.
- `EllipsoidalHeadStresses(p, a, b, t)`: crown, equator meridian and equator hoop stress in Pa (membrane theory). `a` and `b` are the semi-axes in m, `t` the thickness in m.
- `EllipsoidalHeadThickness(p, a, b, s, e)`: thickness in m for a limit `s e` on the largest of these stresses.
- `EllipsoidalHeadPressure(t, a, b, s, e)`: the inverse, pressure in Pa.
- `ConicalShellStresses(p, r, t, alpha)`: hoop and meridian stress in Pa of a cone. `alpha` is the half angle in rad (0 up to below pi/2).
- `ConicalShellThickness(p, r, s, e, alpha)`: thickness in m.
- `ConicalShellPressure(t, r, s, e, alpha)`: pressure in Pa.
- `FlatCircularCoverThickness(p, a, s, e, nu, edge)`: thickness in m of a thin flat plate cover of radius `a` (m). `nu` is Poisson's ratio in [-1, 0.5].
- `FlatCircularCoverPressure(t, a, s, e, nu, edge)`: the inverse, pressure in Pa.
- `OpeningAreaBalance(d, tR, t, width, tN, tRN, height, extra)`: removed, shell, nozzle, extra and spare areas in m^2 and the difference (spare minus removed; 0 or more means balanced). All inputs in m, `extra` in m^2.
- `FlangeBoltLoads(g, b, p, gasketStressOperation, gasketStressSeating, boltStress)`: operating, seating and governing load in N and the bolt area in m^2. `g` and `b` in m, `p` and the stresses in Pa.

Batch calls take one `[]float64` per input, followed by a caller-owned output slice. They return `(*ElementError, error)`. Unequal lengths return `*BatchError` and write nothing. An invalid element becomes NaN; the other elements run, and the first invalid index and scalar error are returned as `ElementError`. Empty slices succeed. Output may share storage with an input when both slices start at the same element; offset overlap is not supported.

- `CylinderPressureHoopBatch(t, r, s, e, out)` and `CylinderThicknessHoopBatch(p, r, s, e, out)`.
- `PipeBendingStressBatch(mIn, mOut, iIn, iOut, z, out)`.
- `PipeDisplacementStressBatch(sA, sB, sT, out)`.
- `PipePressureThicknessBatch(p, dO, s, out)` and `PipePressureThicknessSimpleBatch(p, dO, s, out)`.
- `SaddleLongitudinalStressBatch(m, r, t, k1, out)`.
- `SaddleShearStressBatch(shear, r, t, out)`.

Each batch result has the same bits as its scalar call and uses the same SI units.

## Release notes

- The modules `cylinder`, `external`, `limit`, `piping` and `thickness` are complete.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
