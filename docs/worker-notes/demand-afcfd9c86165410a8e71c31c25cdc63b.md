# Worker notes: PRESS-BLOOD-10A (demand-afcfd9c86165410a8e71c31c25cdc63b)

Plan:
1. Read repository rules, blood/ workspace, Blood guides, examples/blood_table.rs, and Blood gate step.
2. Add blood/bench/ workspace member with Bencher functions (up to 40) using fixed inputs from examples/blood_table.rs.
3. Update Blood gate step to compile blood/bench/ with `blood check` (no timing, preserve isolation & missing-tool checks).
4. Run `blood bench --save before` at least twice and `blood profile --alloc` on the unchanged library, then write blood/PERFORMANCE.md.
5. Run cargo tests, importer tests, Blood gate step, and manual gate checks; verify everything passes and commit.

- [start] Starting exploration of blood/, guides, examples/blood_table.rs, and gate steps.
- 2027-01-02T12:25:28Z launcher: no commit for 60 s; 91 s elapsed. Files changed so far: docs/worker-notes/demand-afcfd9c86165410a8e71c31c25cdc63b.md.
- [explore] Inspected blood/ workspace, policy.mjs, contracts.mjs, gate.test.mjs, 65-blood.sh, Blood guides, and examples/blood_table.rs inputs. Ready to create blood/bench/ with 40 benchmarks.
- [bench] Created blood/bench/ with 40 Bencher functions (inputs from examples/blood_table.rs), updated blood/workspace.blood, policy.mjs, contracts.mjs, gate.test.mjs. blood check and blood lint both pass cleanly. Next: run baseline blood bench (2+ runs) and blood profile --alloc.
- [bench-run1] Completed blood bench --save before (40 benchmarks, 17s). Running second blood bench run and blood profile --alloc sequentially.
- 2027-01-02T12:29:30Z launcher: no commit for 60 s; 333 s elapsed. Files changed so far: blood/bench/bench.blood, blood/bench/package.blood, blood/contracts.mjs, blood/gate.test.mjs, blood/policy.mjs, blood/workspace.blood, docs/worker-notes/demand-afcfd9c86165410a8e71c31c25cdc63b.md.
- 2027-01-02T12:30:31Z launcher: no commit for 60 s; 394 s elapsed. Files changed so far: blood/bench/bench.blood, blood/bench/package.blood, blood/contracts.mjs, blood/gate.test.mjs, blood/policy.mjs, blood/workspace.blood, docs/worker-notes/demand-afcfd9c86165410a8e71c31c25cdc63b.md.
- [perf-doc] Completed second blood bench run, blood profile --alloc on check.main and example.main, wrote blood/PERFORMANCE.md and CHANGELOG.d/blood-bench.md, and added benchmark/PERFORMANCE checks to blood/gate.test.mjs. Next: run all Blood gate step lines, cargo test --workspace, and manual gate checks.
- 2027-01-02T12:32:32Z launcher: no commit for 60 s; 515 s elapsed. Files changed so far: CHANGELOG.d/blood-bench.md, blood/PERFORMANCE.md, blood/bench/bench.blood, blood/bench/package.blood, blood/contracts.mjs, blood/gate.test.mjs, blood/policy.mjs, blood/workspace.blood, docs/worker-notes/demand-afcfd9c86165410a8e71c31c25cdc63b.md.
- [done] All checks passed: full Blood gate step (17/17 node tests, blood check including bench, 131/131 blood tests, blood lint, 43245-line replay, 5/5 replay.mjs, 172-fn coverage, example match), cargo test --workspace --offline --locked -j 2 --no-fail-fast, all 19 tools/gen_*.py --check, check_basics.py, check_plain_words.py, check_language_functions.py, check_lints.py, ruff, parts.py --check. Ready to commit final state.
