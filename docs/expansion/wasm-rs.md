# WebAssembly build (wasm/)

New signatures (all `extern "C"`, exported by name):

- `rm_pressure_wasm_alloc(len: usize) -> *mut u8`
- `rm_pressure_wasm_free(ptr: *mut u8, len: usize) -> i32` (0, 103 bad pointer, 104 bad length)
- `rm_pressure_wasm_live_blocks() -> usize`

All other exports are the exports of `capi/` (see docs/wasm.md). The module has 167 exports and no imports.

Accuracy: the Node replay compares the bits of 126 reference rows (tests/data/*.tsv) with the bits of the
native Rust call, and 41 cases of spec/config_cases.tsv with their stated results. 0 differences.

Left out:
- The reference rows with an enum option (`open`, `closed`, `tresca`, ...) are not replayed in Node: only the
  rows with option `-`.
- The crate `capi/` has no `_budget` call yet, so the module has none.
- No `_with` calls exist in the C library (no function takes a settings block), so the module has none.
