# Blood private numerical routines

Private signatures in `ricemath_pressure.math_kernels`:
`math_cbrt(f64) -> f64`, `math_cos(f64) -> f64`, `math_exp2(f64) -> f64`,
`math_pow(f64, f64) -> f64`, and `math_exp10(f64) -> f64`.
No public library signatures changed.

The locked libm 0.2.16 is the Rust oracle. Each function has 2048 fixed-sequence
range cases plus signed zeros, subnormals, largest finite values, infinities,
NaNs and source threshold neighbors. Pow also crosses boundary bases with
zero, integral, fractional, infinite, NaN and huge exponents in both orders.
Repeated Rust generation produced identical bytes. The combined table replays
29649 rows, including preceding kernels and foundation cases: zero differing bits.

No requested function was omitted. Cbrt implements the nearest-rounding public
libm entry; directed-rounding variants and floating exception flag side effects
have no Blood API and are left out. Private checker copies change only the
namespace, preserving source operations without exporting test entry points.
No compiler or tooling fault was found; no compiler-bug section was added.
