# Worker Notes: PRESS-BLOOD-9-USER-PAGE-AND-EXAMPLE

Plan:
1. Inspect existing blood/ workspace, blood/COMPILER-BUGS.md, blood/pressure/, tools/gate.d/ (Blood step), tools/check_pages.py, tools/gen_pages.py, tools/gate_scope.py, and another recent language README for structure.
2. Create blood/example/ workspace member with a complete tested example, and write blood/README.md with pre-alpha notice, Blood 0.0.25 note, install instructions, example + output, error handling, function list (from docs/pages/functions.md), release notes, Not in this language line, Languages line, footer, `<!-- user-page -->`.
3. Update tools/check_pages.py, tools/gen_pages.py, tools/gate_scope.py (if needed), run generators to update Languages lines across all user pages, update Blood gate step to build/run blood/example/ and verify code+output match blood/README.md and verify public src/ vs blood/pressure/ + Not in this language, and add CHANGELOG.d/ entry.
4. Verify all checks: Blood step commands, cargo test --workspace --offline -j 2 --no-fail-fast, gen_*.py --check, check_pages.py, gate_scope.py --self-test, lint checks.
- 2027-01-02T07:29:53Z launcher: no commit for 60 s; 91 s elapsed. Files changed so far: docs/worker-notes/demand-5cae154ebf4c4a9d90ebd04d9243119e.md.

- Inspected blood/ workspace, blood/policy.mjs, blood/contracts.mjs, blood/gate.test.mjs, tools/gate.d/65-blood.sh, tools/check_pages.py, tools/gen_pages.py, tools/gate_scope.py, swift/README.md, swift/gate.sh, and blood guide packages.
- Confirmed blood 0.0.25 is installed, no git tags exist, blood/COMPILER-BUGS.md has no confirmed faults, and tools/gate_scope.py already has the blood entry.
- Next: verify complete list of public functions in src/ (including macro-generated _u/_propagate) and design blood/example/ and blood/README.md.

- Created blood/example/ (package.blood, main.blood) and added "example" to blood/workspace.blood; verified blood check, blood lint, blood build example.main, and exact output.
- Wrote blood/README.md with pre-alpha/0.0.25 notice, install instructions (no invented tags), tested example + output, errors, function tables from docs/pages/functions.md, Not in this language line covering all 104 unported src/ public functions + 2 internal Not ported helpers, and release notes.
- Updated tools/check_pages.py and tools/gen_pages.py, ran gen_pages.py to update Languages line across all 22 user pages, added CHANGELOG.d/blood-user-page.md, and added example + coverage checks to blood/policy.mjs, blood/contracts.mjs, blood/gate.test.mjs, and tools/gate.d/65-blood.sh.
- Next: commit checkpoint and run all Blood step commands, cargo test, gen_*.py --check, page/coverage/lint checks.
- 2027-01-02T07:33:58Z launcher: no commit for 63 s; 336 s elapsed. Files changed so far: CHANGELOG.d/blood-user-page.md, README.md, ada/README.md, blood/README.md, blood/contracts.mjs, blood/example/main.blood, blood/example/package.blood, blood/gate.test.mjs, blood/policy.mjs, blood/workspace.blood, cobol/README.md, csharp/README.md.

- Fixed hardcoded Languages line in tools/gen_fortran.py and re-ran gen_fortran.py + gen_fortran.py --check + gen_pages.py --check + ruff.
- Ran full Blood gate step (all 16 Node tests, blood check, 131/131 blood test, blood lint, 43,245-line replay, 5/5 replay.mjs, coverage check for 172 Rust public functions, example build + output match): all passed.
- Ran cargo test --workspace --offline --locked -j 2 --no-fail-fast: all unit, integration, and doc tests passed.
- Finalizing commit and diff check.
