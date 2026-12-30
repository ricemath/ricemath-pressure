Plan: pin libm, add plain_api/edge_inputs/properties/api_names tests, fix faults found. Start by reading AGENTS.md.
libm pinned; next generate tests via /tmp script
plain_api done+committed; next edge_inputs
api_names, gaps, gate.d step, changelog written; running gate
- 2026-12-30T19:24:16Z launcher: no commit for 60 s; 389 s elapsed. Files changed so far: CHANGELOG.d/80-exact-libm-edge-property-pins.md, Cargo.toml, docs/validation-gaps.tsv, docs/worker-notes/demand-a71bacdfc1bd44bf9c0dc5a0ad517a7d.md, tests/api_names.rs, tests/data/plain_api.tsv, tests/edge_inputs.rs, tests/plain_api.rs, tests/properties.rs, tools/gate.d/40-exact-libm.sh.
plain_api path made relative (package test stale env! path); rerun gate
clippy/lint fixed; running full gate
- 2026-12-30T19:29:00Z launcher: no commit for 62 s; 673 s elapsed. Files changed so far: CHANGELOG.d/80-exact-libm-edge-property-pins.md, Cargo.toml, docs/validation-gaps.tsv, docs/worker-notes/demand-a71bacdfc1bd44bf9c0dc5a0ad517a7d.md, tests/api_names.rs, tests/data/plain_api.tsv, tests/edge_inputs.rs, tests/plain_api.rs, tests/properties.rs, tools/gate.d/40-exact-libm.sh, tools/lint/baseline.d/80-exact-libm.txt.
- 2026-12-30T19:30:15Z launcher: no commit for 67 s; 747 s elapsed. Files changed so far: CHANGELOG.d/80-exact-libm-edge-property-pins.md, Cargo.toml, docs/validation-gaps.tsv, docs/worker-notes/demand-a71bacdfc1bd44bf9c0dc5a0ad517a7d.md, tests/api_names.rs, tests/data/plain_api.tsv, tests/edge_inputs.rs, tests/plain_api.rs, tests/properties.rs, tools/gate.d/40-exact-libm.sh, tools/lint/baseline.d/80-exact-libm.txt.
