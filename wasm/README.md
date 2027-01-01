# WebAssembly

Build the module with `sh wasm/build.sh`. It exports the C API as
`rm_pressure_<function>` and provides caller memory through
`rm_pressure_wasm_alloc` and `rm_pressure_wasm_free`.
See [the ABI guide](../docs/wasm.md) and [the JavaScript package](js/README.md).

The JavaScript package exposes these settings functions as methods:

| C API function | JavaScript method | Result |
| --- | --- | --- |
| `settings_fingerprint` | `Settings.fingerprint()` | unsigned 64-bit `bigint` |
| `settings_set` | `Settings.set(key, value, stdDev = 0)` | the same settings object |
| `settings_set_fraction` | `Settings.setFraction(key, num, den)` | the same settings object; integer arguments accept `bigint` |
| `settings_set_named` | `Settings.setNamed(key, setKey)` | the same settings object |
| `settings_validate` | `Settings.validate()` | returns normally for valid settings; throws `PressureError` otherwise |

The setters keep the object unchanged on an error. `setFraction` sets a value
with zero standard deviation and rejects invalid fractions. The fingerprint
identifies the settings text; it is not a security hash.

The settings test in `js/test/package.test.mjs` checks these methods, replays
the generated fraction oracle, and compares the default fingerprint with
`tests/data/plain_api.tsv`. `tests/settings_coverage.rs` checks the method names
recorded in the language coverage table.
