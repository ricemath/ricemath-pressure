# WebAssembly build

Crate `ricemath-pressure-wasm` (folder `wasm/`, `publish = false`) builds for `wasm32-unknown-unknown`.
The module has named exports and no `wasm-bindgen`, and imports nothing.

Build: `sh wasm/build.sh` writes `wasm/ricemath_pressure.wasm`. The file is not in git. The script
stops with an error when the Rust target `wasm32-unknown-unknown` is missing.

## Exports

Every export of the C library (`docs/c-api.md`) is an export of the module with the same name and the
same status codes: the plain, `_u` and `_propagate` calls, the batch calls and the settings calls.
The settings calls take config text in (`apply_yaml`, `apply_env_text`) and write config text out
(`settings_yaml`, with the `needed` size protocol). A pointer is an `i32` offset into the exported
`memory`. A `size_t` is an `i32`. A `double` is an `f64`.

## Memory of the caller

- `rm_pressure_wasm_alloc(len) -> ptr`: a zeroed block of `len` bytes, 8-byte aligned. It returns 0 when
  `len` is 0 or more than 256 MiB, or when no memory is left.
- `rm_pressure_wasm_free(ptr, len) -> status`: takes the block back. It returns 0, 103 (not a live block)
  or 104 (`len` is not the length of the block). A wrong call changes nothing and does not trap.
- `rm_pressure_wasm_live_blocks() -> count`: the number of live blocks.

Write inputs into a block, call, then read the outputs. Read the views of `memory.buffer` again after
each call: the memory can grow.

## Tests

- `cargo test -p ricemath-pressure-wasm`: host tests of the blocks and the settings text. The test
  `expected_bits` writes `target/wasm-expected.tsv`: the status and the bits of the Rust call for the rows
  of `tests/data/*.tsv`.
- `node wasm/node/replay.mjs`: replays those rows and `spec/config_cases.tsv` through the `.wasm` file and
  compares the bits and the statuses.

## JavaScript package

`wasm/js/` is the package `@ricemath/pressure` (not published). `sh wasm/build.sh` also copies the `.wasm` file and licence files there. Install with `npm install @ricemath/pressure`; then call `await load()` from the package before a calculation. The functions `wasm/js/functions.js` and `functions.d.ts` are written by `python3 -I tools/gen_js.py` from `capi/include/ricemath_pressure.h`; the gate fails when they differ. The gate checks the types with `tsc -p wasm/js` (strict mode), runs `node --test wasm/js/test/package.test.mjs` and compares the output of the example in `wasm/js/README.md` (`node wasm/js/test/readme.mjs`). The user page is `wasm/js/README.md`.

Left out: the plain calls have no `_with` form because the C library has none; the functions do not take a `Settings` object.
