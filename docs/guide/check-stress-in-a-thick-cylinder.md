# Check stress in a thick cylinder

Use `lame_hoop_stress` to find circumferential stress at a radius in the cylinder wall.
It includes pressure on both the inner and outer surfaces.

## Example

Rust:

```rust
use ricemath_pressure::cylinder::lame_hoop_stress;
fn main() -> Result<(), ricemath_pressure::Error> {
    // Internal/external pressures: Pa. Inner/outer/evaluation radii: m.
    let hoop = lame_hoop_stress(50e6, 0.0, 0.05, 0.1, 0.05)?;
    println!("hoop = {:.6} MPa", hoop / 1e6);
    Ok(())
}
```
```text
# output
hoop = 83.333333 MPa
```

Python (install [pyrmathpressure](../../python/README.md)):

```python
import pyrmathpressure as rm
# Internal/external pressures: Pa. All three radii: m.
hoop = rm.lame_hoop_stress(50e6, 0.0, 0.05, 0.1, 0.05)
print(f"hoop = {hoop / 1e6:.6f} MPa")
```
```text
# output
hoop = 83.333333 MPa
```

## Inputs

All inputs must be finite. Ranges describe the formula, not a material rating.

| Input | Unit | Range | Outside range |
|---|---|---|---|
| `p_i`, `p_o` | Pa | Any finite pressure | `OutOfRange` |
| `r_i` | m | `0 < r_i < r_o` | `OutOfRange` |
| `r_o` | m | `r_o > r_i` | `OutOfRange` |
| `r` | m | `r_i <= r <= r_o` | `OutOfRange` |

## Errors

`OutOfRange` names a bad pressure or radius. Put the evaluation radius inside the wall.
`NotFinite` reports overflow; check units and geometry before using that case.
Rust returns an error. Python raises `CallError` with `kind` and `key`.

## Pitfalls

Use radii, not diameters. Convert pressure to Pa.
Both wall surfaces are valid evaluation points. Equal inner and outer radii are invalid.
Hoop stress alone is not a yield check. End conditions affect the axial stress.
Use `f64` in Rust. The library has no `f32` form.
These calculations do not establish compliance with a vessel or piping code.

## Related

[Function and range](../../spec/functions/lame_hoop_stress.yaml).
[Radial stress and bore yield checks](../pages/functions.md). [Cylinder sizing](size-a-cylinder-wall.md).
[Choose another task](index.md). [Settings](../pages/settings.md).
