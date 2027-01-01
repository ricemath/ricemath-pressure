## Blood private numerical functions

Source: locked libm 0.2.16, MIT. Locators read directly: `src/math/cbrt.rs`, `src/math/cos.rs`, `src/math/exp2.rs`, `src/math/pow.rs`, `src/math/exp10.rs`, `src/math/modf.rs`. Read: direct. The private Blood modules retain the source operations, constants and applicable notices. `cbrt` follows the nearest-rounding public entry, including its FMA refinements. Floating exception flag side effects have no Blood API; they do not change return bits. `scalbn` reuses the preceding Blood kernel port.

The native checker compiles the same private numerical source in its own namespace, changing only the namespace declaration in a temporary work copy. This preserves library privacy without exporting a replay API or linking another language. Expected return bits are generated outside Blood by the locked Rust libm; input coverage is independently reproduced in Blood.
