# Pressure lint exceptions, second group

Removed 54 exceptions from the base count of 107; 53 remain. All exceptions were
removed from these ten files:

- `capi/tests/batch.rs`
- `capi/tests/capi.rs`
- `capi/tests/replay.rs`
- `capi/tests/replay_other.rs`
- `capi/tests/replay_u.rs`
- `examples/thickness_hoop.rs`
- `tests/cylinder.rs`
- `tests/external.rs`
- `tests/piping.rs`
- `tests/thickness.rs`

No public function or signature was added or changed. The formula implementations
and generated reference data are unchanged. Existing tests compare C and Rust
values, gradients and standard deviations bit for bit, with and without input
correlation. The four Rust fixture suites retain their oracle comparisons and
Monte Carlo checks. The plain API pins check the existing recorded result bits.
RNG conversion now combines two exactly converted u32 limbs into the original
53-bit integer before applying the original rounding operations.

Replay helpers return errors for missing inputs, malformed rows and unknown
function names. Dispatch groups and output comparison helpers replace long
functions and repeated branches. Each unsafe operation has its own block and
safety comment. The example propagates failures and writes through the standard
output writer. No exception remains in the ten changed code files.

Validation: workspace clippy for all targets; formatting; the four Rust fixture
suites; the five C boundary and replay suites; lint-standard tests; plain API pins;
edge inputs; and execution of the thickness example. The full gate is reserved
for merge checks by the work packet.

The fixed-size task leaves the following existing exception groups outside this
change:

| File | Exceptions |
| --- | ---: |
| `capi/src/calls.rs` | 2 |
| `capi/src/calls_batch.rs` | 3 |
| `capi/src/calls_other.rs` | 2 |
| `capi/src/calls_u.rs` | 3 |
| `capi/src/lib.rs` | 3 |
| `capi/tests/emulated_cross.rs` | 2 |
| `capi/tests/package_workflow.rs` | 2 |
| `examples/read_config.rs` | 2 |
| `src/config.rs` | 5 |
| `src/cylinder.rs` | 9 |
| `src/exact.rs` | 3 |
| `src/external.rs` | 2 |
| `src/limit.rs` | 2 |
| `src/piping.rs` | 2 |
| `src/thickness.rs` | 3 |
| `src/uncertain.rs` | 3 |
| `tests/edge_inputs.rs` | 1 |
| `tests/plain_api.rs` | 1 |
| `wasm/tests/host.rs` | 3 |
