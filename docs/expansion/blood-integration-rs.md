# Blood math integration

The ten private signatures remain `k_cos(f64, f64) -> f64`,
`k_sin(f64, f64, i32) -> f64`, `k_tan(f64, f64, i32) -> f64`,
`rem_pio2(f64) -> (i32, f64, f64)`,
`rem_pio2_large([f64], mut [f64], i32, i32) -> i32`,
`math_cbrt(f64) -> f64`, `math_cos(f64) -> f64`,
`math_exp2(f64) -> f64`, `math_pow(f64, f64) -> f64` and
`math_exp10(f64) -> f64`. Public APIs do not change.

The native Blood 0.0.25 checker replays 33,649 Rust-generated rows against
locked libm 0.2.16 with zero differing bits. The kernel oracle uses the locked
private implementations. Each routine has at least 2,000 distinct inputs;
the reduction routines now include 2,000 additional finite large arguments.
The original special-value and threshold cases remain. Private helpers use
their source input domains: large reduction receives finite 24-bit pieces,
not arbitrary NaNs or infinities. Repeated Rust generation is byte-identical.

Native policy negatives cover every forbidden standard-library math call,
extern declarations, ffi entries and C/Rust source or library files, including
checker files. A PATH without Blood fails with its missing-tool message.
All 42 native tests pass with fresh compiler stores; Blood lint has no findings.
Replay corruption checks reject missing, duplicate and modified results.
All new or enhanced Node checks finish in less than one minute each.
The Go and JavaScript NOTICE copies match the root notice.

No requested function is omitted. No compiler or tooling fault section was
added. Floating-point exception flags and other rounding modes remain outside
the Blood API, as in the numerical-port expansion note.

The full gate and coverage runs are reserved for the merge runner. The exact
unfiltered workspace command is replaced here by named workspace integration,
library and documentation targets to obey the focused-test-only instruction.
The test launcher cannot select Rust files on this machine: it passes
`--collect-only` to Cargo; named Cargo targets provide the Rust checks instead.
