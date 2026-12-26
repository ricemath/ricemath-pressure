Start: read AGENTS.md, inspect capi/, plan _u/_propagate/_budget exports from table.
Plan: capi/src/calls_u.rs with macros single/multi + table; _budget: none exist in crate. Next: write code, tests.
- 2026-12-26T00:43:29Z launcher: no commit for 60 s; 121 s elapsed. Files changed so far: docs/worker-notes/demand-be49465c8a7b446fa575dcf9341effc8.md.
wrote capi/src/calls_u.rs with macros + 47 rows; next: wire lib.rs, pub(crate) helpers, gen_capi.py, tests
header generator done; clippy clean; next capi/tests/replay_u.rs (table test, replay, warnings, unavailable, exact==plain)
- 2026-12-26T00:46:00Z launcher: no commit for 60 s; 272 s elapsed. Files changed so far: capi/include/ricemath_pressure.h, capi/src/calls.rs, capi/src/calls_other.rs, capi/src/calls_u.rs, capi/src/lib.rs, docs/worker-notes/demand-be49465c8a7b446fa575dcf9341effc8.md, tools/gen_capi.py.
wrote capi/tests/replay_u.rs; running
tests pass; doing docs/changelog/smoke + gate
gate green; committing; final.
