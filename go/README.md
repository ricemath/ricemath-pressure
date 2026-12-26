<!-- user-page -->
# ricemath-pressure for Go

This library calculates stresses in pressure vessels. It is a Go port of the Rust crate `ricemath-pressure`. It uses only the Go standard library.

This version has the thick-wall functions `LameRadialStress`, `LameHoopStress` and `ThickSphereStresses`. Other functions are not yet in the Go library.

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

The functions in this version use no constant of a paper, so they take no settings.

## Functions

All values are in SI units: pressure in Pa, length in m.

- `LameRadialStress(pI, pO, rI, rO, r)`: radial stress in Pa at radius `r` of a thick cylinder. Inputs: inner and outer pressure (Pa), inner and outer radius (m), radius (m). It needs `0 < rI < rO` and `rI <= r <= rO`.
- `LameHoopStress(pI, pO, rI, rO, r)`: hoop stress in Pa. Same inputs.
- `ThickSphereStresses(pI, pO, rI, rO, r)`: radial and hoop stress in Pa of a thick sphere. Same inputs.

## Release notes

- First version: the three functions above, with the `U` and `Propagate` forms.
