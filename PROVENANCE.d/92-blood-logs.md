
## Blood private logarithm functions

Source: locked libm 0.2.16, MIT. Locators read directly: `src/math/log.rs`, `src/math/log10.rs` (FreeBSD `e_log.c` and `e_log10.c`; the Sun Microsystems notice stays at the head of each Blood file). Read: direct. The Blood modules `math_log` and `math_log10` keep the operations, their order, the thresholds and the decimal constants of those sources. Expected return bits are generated outside Blood by the locked Rust libm (`examples/blood_table.rs`); the native checker replays every row bit for bit. Both functions matched on every row, so none has a `Not ported` marker.
