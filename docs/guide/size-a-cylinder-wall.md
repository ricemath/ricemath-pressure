# Size a cylinder wall

Use `cylinder_thickness_hoop` to find wall thickness from internal pressure and the inner radius.
It limits circumferential stress at the bore to allowable stress times joint efficiency.

## Example

Rust:

```rust
use ricemath_pressure::thickness::cylinder_thickness_hoop;
fn main() -> Result<(), ricemath_pressure::Error> {
    // Pressure and allowable stress: Pa. Inner radius and result: m.
    let wall = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85)?;
    println!("wall = {:.6} mm", wall * 1e3);
    Ok(())
}
```
```text
# output
wall = 8.599083 mm
```

Python (install [pyrmathpressure](../../python/README.md)):

```python
import pyrmathpressure as rm
# Pressure and stress: Pa. Inner radius and result: m.
wall = rm.cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85)
print(f"wall = {wall * 1e3:.6f} mm")
```
```text
# output
wall = 8.599083 mm
```

## Inputs

All inputs must be finite. Ranges describe the formula, not a material rating.

| Input | Unit | Range | Outside range |
|---|---|---|---|
| `p` | Pa | `0 <= p < s * e` | `OutOfRange` |
| `r` (inner radius) | m | `r > 0` | `OutOfRange` |
| `s` (allowable stress) | Pa | `s > 0` | `OutOfRange` |
| `e` (joint efficiency) | 1 | `0 < e <= 1` | `OutOfRange` |

## Errors

`OutOfRange` names the bad input. Correct it before calling again.
For a non-finite computed result, `NotFinite` means the calculation cannot represent that case.
Rust returns an error. Python raises `CallError` with `kind` and `key`.

## Pitfalls

Pass radius, not diameter. Convert MPa to Pa before the call.
Zero pressure gives zero thickness. The limit `p = s * e` is excluded.
This hoop check does not include axial stress, corrosion or fabrication allowances.
Use `f64` in Rust. The library has no `f32` form.
These calculations do not establish compliance with a vessel or piping code.

## Related

[Function and range](../../spec/functions/cylinder_thickness_hoop.yaml).
[Pipe wall](size-a-pipe-wall.md). [Uncertain inputs](use-numbers-with-uncertainty.md).
[Choose another task](index.md). [Settings](../pages/settings.md).
