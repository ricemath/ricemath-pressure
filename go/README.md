<!-- user-page -->
# ricemath-pressure for Go

This library calculates stresses in pressure vessels. It is a Go port of the Rust crate `ricemath-pressure`. It uses only the Go standard library.

This version has all functions of the modules `cylinder`, `external`, `limit` and `piping`. The functions of the module for wall thickness are not yet in the Go library.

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

The functions in this version use no constant of a paper, so they take no settings (no `_with` forms).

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

Not in Go: use a loop. All `_batch` calls.

## Release notes

- The modules `cylinder`, `external`, `limit` and `piping` are complete.
