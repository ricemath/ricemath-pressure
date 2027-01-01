
## Blood modules `math_k_cos`, `math_k_sin`, `math_k_tan`, `math_rem_pio2`, `math_rem_pio2_large`

Source read directly: the files of the same names in `src/math/` of libm 0.2.16 (the version of Cargo.lock; MIT; the FreeBSD files carry the Sun Microsystems notice, which each Blood file keeps at its head). The Blood files keep the operations, their order, the thresholds and the decimal constants of those sources; `scalbn` follows `src/math/generic/scalbn.rs`. The table of `rem_pio2_large` is read from the source by `blood/oracle/kernels.py`. The tests and the oracle table (`examples/blood_kernel_table.rs`, with `examples/blood_kernels/libm_private.rs`, a machine extract of the same five Rust files) come from the Rust results.
