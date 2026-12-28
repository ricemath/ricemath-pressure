I will read the required specification and inspect crate metadata and crate-level docs.
I will identify the documented dependency version and any user-selectable features.
I will update the README and generated lib.rs text at its source, then run the tool.
I will try the requested target build and finish with the project gate.
Inspected Cargo.toml: version 0.1.0, std controls std::error::Error, simd enables batch kernels.
Updated README.md and crate-level docs with matching no_std dependency and feature descriptions.
Next I will build a minimal path-dependent crate for thumbv7em if the target is installed, then run the gate.
Built the temporary no_std path-dependent crate for thumbv7em-none-eabihf successfully (offline, locked).
Recorded only that completed build command in the Unreleased changelog; next I will run tools/gate.sh.
