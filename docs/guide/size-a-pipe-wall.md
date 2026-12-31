# Size a pipe wall

Use `pipe_pressure_thickness` to find the pressure-only pipe wall from its outer diameter.
The result follows the thick-cylinder hoop stress at the bore.

## Example

Rust:

```rust
use ricemath_pressure::piping::pipe_pressure_thickness;
fn main() -> Result<(), ricemath_pressure::Error> {
    // Pressure and allowable stress: Pa. Outer diameter and result: m.
    let wall = pipe_pressure_thickness(5e6, 0.2191, 138e6)?;
    println!("wall = {:.6} mm", wall * 1e3);
    Ok(())
}
```
```text
# output
wall = 3.899834 mm
```

Python (install [pyrmathpressure](../../python/README.md)):

```python
import pyrmathpressure as rm
# Pressure and stress: Pa. Outer diameter and result: m.
wall = rm.pipe_pressure_thickness(5e6, 0.2191, 138e6)
print(f"wall = {wall * 1e3:.6f} mm")
```
```text
# output
wall = 3.899834 mm
```

## Inputs

All inputs must be finite. Ranges describe the formula, not a material rating.

| Input | Unit | Range | Outside range |
|---|---|---|---|
| `p` | Pa | `0 <= p < s` | `OutOfRange` |
| `d_o` (outer diameter) | m | `d_o > 0` | `OutOfRange` |
| `s` (allowable stress) | Pa | `s > 0` | `OutOfRange` |

## Errors

`OutOfRange` names the bad input. Correct the pressure, diameter or stress.
`NotFinite` means a computed result is not finite; check the scale of the inputs.
Rust returns an error. Python raises `CallError` with `kind` and `key`.

## Pitfalls

Use outer diameter, not inner diameter or radius. Convert millimetres to metres.
Zero pressure gives zero thickness. Pressure equal to allowable stress is excluded.
Add corrosion allowance with `pipe_thickness_with_allowances`.
Use `pipe_order_thickness` for a manufacturing tolerance fraction.
Use `f64` in Rust. The library has no `f32` form.
These calculations do not establish compliance with a vessel or piping code.

## Related

[Function and range](../../spec/functions/pipe_pressure_thickness.yaml).
[All piping functions](../pages/functions.md). [Cylinder wall](size-a-cylinder-wall.md).
[Choose another task](index.md). [Settings](../pages/settings.md).
