# Functions and types

The formulas of the library are added by later versions. This page lists the types that all functions use.

| Type | Use |
|---|---|
| `Error` | the plain error: `OutOfRange`, `NotFinite`, `BadSetting`; each names the argument or setting |
| `Measured<f64>` | a value with a standard deviation (`new`, `exact`, `value`, `std_dev`); 0 means exact |
| `Uncertain<T>` | a result with `value`, `std_dev` and an optional `Warning` |
| `Warning`, `WarningKind` | `NearLimit` or `OutsideCalibration`, with the input name |
| `Unavailable`, `Field<T>` | an output that cannot be given, with the reason |
| `UncertainError` | the error of the calls with uncertainty |
| `Propagated<T, N>` | a result with its gradient |
| `Budget<T>` | the parts of an estimate: inputs, settings, scatter and total |
| `linear_from_log10`, `log10_from_linear` | change between a value in log10 (dex) and a linear value |
| `exact::fraction` | the `f64` nearest to a fraction of two integers; `None` for a denominator below 1 or a part above 2^53 |
| `Settings`, `Constants` | the settings and the physical constants; see `settings.md` |

```rust
use ricemath_pressure::uncertain::{linear_from_log10, Measured};
let (value, low, high) = linear_from_log10(Measured::new(2.0, 0.1).unwrap());
assert!(low < value && value < high);
```
