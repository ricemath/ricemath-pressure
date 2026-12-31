# Use numbers with uncertainty

Use a measured value and its standard deviation to carry input uncertainty into wall thickness.
Rust uses the `_u` function. Python accepts `Measured` under the plain function name.

## Example

Rust:

```rust
use ricemath_pressure::{Measured, UncertainError};
use ricemath_pressure::thickness::cylinder_thickness_hoop_u;
fn main() -> Result<(), UncertainError> {
    let pressure = Measured::new(2e6, 1e5)?; // Pa, standard deviation Pa
    let radius = Measured::new(0.5, 1e-3)?; // m, standard deviation m
    let wall = cylinder_thickness_hoop_u(pressure, radius,
        Measured::exact(138e6), Measured::exact(0.85))?;
    println!("wall = {:.6} +/- {:.6} mm", wall.value * 1e3, wall.std_dev * 1e3);
    Ok(())
}
```
```text
# output
wall = 8.599083 +/- 0.434055 mm
```

Python (install [pyrmathpressure](../../python/README.md)):

```python
import pyrmathpressure as rm
wall = rm.cylinder_thickness_hoop(rm.Measured(2e6, 1e5),
    rm.Measured(0.5, 1e-3), 138e6, 0.85)
print(f"wall = {wall.value * 1e3:.6f} +/- {wall.std_dev * 1e3:.6f} mm")
```
```text
# output
wall = 8.599083 +/- 0.434055 mm
```

## Inputs

All inputs must be finite. Ranges describe the formula, not a material rating.

| Input | Unit | Range | Outside range |
|---|---|---|---|
| `p` | Pa | `0 <= p < s * e` | Plain range error |
| `r` | m | `r > 0` | Plain range error |
| `s` | Pa | `s > 0` | Plain range error |
| `e` | 1 | `0 < e <= 1` | Plain range error |
| Each standard deviation | Same as its value | Finite, nonnegative | `BadStdDev` |

## Errors

`BadStdDev` requires a finite, nonnegative standard deviation.
`Plain` wraps the ordinary Rust range or finite-result error; correct the named input.
`Unavailable` means a required derivative cannot give a finite uncertainty.
Python exposes these through `CallError.kind`. Inspect the reason before using the result.
Rust returns an error. Python raises `CallError` with `kind` and `key`.

## Pitfalls

Use standard deviations, not percentage values. Exact inputs have zero standard deviation.
Read `wall.warning`: `NearLimit` means a two-standard-deviation interval leaves the range.
A nominal value outside the range is still an error.
The `_u` form assumes independent inputs; use `_propagate` for input correlation.
Use `f64` in Rust. The library has no `f32` form.
These calculations do not establish compliance with a vessel or piping code.

## Related

[Uncertainty rules and correlated calls](../../spec/uncertainty.md).
[Plain wall sizing and range](size-a-cylinder-wall.md).
[Choose another task](index.md). [Settings](../pages/settings.md).
