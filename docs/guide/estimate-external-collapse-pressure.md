# Estimate external collapse pressure

Use `external_collapse_long` for the elastic collapse pressure of a long, perfect tube.
Use the finite-length functions when unsupported length matters.

## Example

Rust:

```rust
use ricemath_pressure::external::external_collapse_long;
fn main() -> Result<(), ricemath_pressure::Error> {
    // Elastic modulus: Pa. Poisson ratio: no unit. Wall and diameter: m.
    let pressure = external_collapse_long(200e9, 0.3, 0.01, 1.0)?;
    println!("collapse = {:.6} Pa", pressure);
    Ok(())
}
```
```text
# output
collapse = 439560.439560 Pa
```

Python (install [pyrmathpressure](../../python/README.md)):

```python
import pyrmathpressure as rm
# Elastic modulus: Pa. Poisson ratio: no unit. Wall and diameter: m.
pressure = rm.external_collapse_long(200e9, 0.3, 0.01, 1.0)
print(f"collapse = {pressure:.6f} Pa")
```
```text
# output
collapse = 439560.439560 Pa
```

## Inputs

All inputs must be finite. Ranges describe the formula, not a material rating.

| Input | Unit | Range | Outside range |
|---|---|---|---|
| `e` (elastic modulus) | Pa | `e > 0` | `OutOfRange` |
| `nu` (Poisson ratio) | 1 | `-1 <= nu <= 0.5` | `OutOfRange` |
| `t` | m | `0 < t < d` | `OutOfRange` |
| `d` (diameter to neutral axis) | m | `d > t` | `OutOfRange` |

## Errors

`OutOfRange` names a bad input. Correct it before calling again.
`NotFinite` means the result or a derivative is not finite.
At `nu = -1` the denominator vanishes; choose physically justified material data.
Rust returns an error. Python raises `CallError` with `kind` and `key`.

## Pitfalls

The diameter is to the neutral axis, not the bore. Convert GPa to Pa.
A zero wall or a wall equal to the diameter is invalid.
Dents, out-of-round walls and yield before buckling can lower the real collapse pressure.
Use `f64` in Rust. The library has no `f32` form.
These calculations do not establish compliance with a vessel or piping code.

## Related

[Function and range](../../spec/functions/external_collapse_long.yaml).
[Finite-length collapse and unsupported length](../pages/functions.md).
[Uncertain inputs](use-numbers-with-uncertainty.md).
[Choose another task](index.md). [Settings](../pages/settings.md).
