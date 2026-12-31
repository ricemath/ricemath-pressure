# Numbers with an uncertainty

## Start with a plain call

Size a vessel wall from a pressure reading and an inner radius, in SI units:

```rust
use ricemath_pressure::thickness::cylinder_thickness_hoop;
fn main() {
    let wall = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap();
    println!("wall = {:.6} mm", wall * 1e3);
}
```
```text
# output
wall = 8.599083 mm
```

Use uncertainty when the pressure reading or radius measurement has a known spread.
`std_dev` means one standard deviation: a measure of that spread, in the same unit
as the value. It is not a percentage or a maximum error. For example, a pressure
standard deviation of 100000 Pa is supplied as `1e5`, not as `5` for five percent.
A `std_dev` 0 means an exact number for this calculation.

## Without uncertainty nothing changes

Keep the plain call above when you need only the nominal wall thickness. Its
arguments and return type stay the same. Adding uncertainty gives the same nominal
value, with the same bits, plus its standard deviation and an optional warning.
Rust's `_u` call takes one `Measured(value, std_dev)` for each numeric input;
`Measured::exact(value)` supplies zero standard deviation. The lower-level
`_propagate` call takes a separate array of standard deviations beside the values.

The daily example is the same vessel wall: pressure 2 MPa with standard deviation
0.1 MPa and radius 0.5 m with standard deviation 0.001 m. Treat the supplied stress
limit and joint factor as exact choices here, not as measured material properties.
Compare the plain call above with this call:

```rust
use ricemath_pressure::{Measured, UncertainError};
use ricemath_pressure::thickness::cylinder_thickness_hoop_u;
fn main() -> Result<(), UncertainError> {
    let pressure = Measured::new(2e6, 1e5)?;
    let radius = Measured::new(0.5, 1e-3)?;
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

Python (install [pyrmathpressure](../../python/README.md)) accepts `Measured`
under the same function name; a plain number is exact:

```python
import pyrmathpressure as rm
plain = rm.cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85)
wall = rm.cylinder_thickness_hoop(rm.Measured(2e6, 1e5),
    rm.Measured(0.5, 1e-3), 138e6, 0.85)
print(f"wall = {plain * 1e3:.6f} mm")
print(f"wall = {wall.value * 1e3:.6f} +/- {wall.std_dev * 1e3:.6f} mm")
```
```text
# output
wall = 8.599083 mm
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

## Warnings and unavailable results

A warning leaves the result available. In Rust, inspect `wall.warning`:
`Some(Warning { kind: WarningKind::NearLimit, input: "p" })` names an input whose
nominal value plus or minus two standard deviations leaves its range.
Its display text is `near_limit: p`. `OutsideCalibration` displays as
`outside_calibration: <input>` for functions with a calibration range.
A nominal input outside the formula range still returns an error.

An unavailable uncertainty is an error, not a zero standard deviation.
Rust uses `UncertainError::Unavailable(Unavailable { reason: ... })`, displayed as
`unavailable: <reason>`. With several outputs, a `Field` can be
`Err(Unavailable { reason: ... })` while other fields remain usable. A derivative
that is not finite, or a formula seam with too large a jump, can cause this.
For example, a stress magnitude at zero can have no single derivative.
The scalar wall example returns the whole error when its uncertainty is unavailable.

## Inputs that depend on each other

The `_u` form assumes independent inputs. Measurements from the same instrument or
quantities derived from one measurement can depend on each other. Use `_propagate`
with the values, standard deviations and a correlation matrix in input order
(`p, r, s, e` here). `None` means independent inputs. The matrix must be symmetric,
positive semidefinite and have ones on its diagonal; invalid matrices give
`BadCorrelation`. Settings are treated as independent of the inputs and each other.

Propagation is first order: the gradient at the nominal point determines the
output variance. This is a local approximation, not a full distribution or a
guaranteed interval. Large spreads and proximity to a formula boundary need care;
a warning does not make the linear approximation more accurate.

## Exact and measured settings

The current formulas use no settings. Their stress limits, elastic properties and
joint factors are caller inputs. Mark them exact only when that is appropriate
for the calculation; give a standard deviation when they represent measurements.

In the shipped `codata2022` settings, the gravitational constant is measured.
The speed of light, Planck constant, Boltzmann constant and elementary charge are
exact; the Stefan–Boltzmann constant is derived from exact constants and also has
zero standard deviation. See [settings](../pages/settings.md) and the
[record of constants](../../spec/constants.tsv). Changing a setting without a
`_sd` entry makes the replacement exact. None of these constants contributes to
the wall example.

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
