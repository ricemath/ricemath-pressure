Resolve the retained third-party NOTICE review finding in the existing Blood implementation.
Read repository instructions and inspect the notice generator before changing its generated output.
Regenerate authorized notices, then run focused checks without starting the whole gate.
Preserve the task plan, implementation scope, and existing kernel checks.
Reproduced NOTICE failure, moved the Blood attribution before the generated section, and regenerated; notice check now passes. Focused Node tests exposed a namespace check rejecting whitespace left by mandatory source notices; corrected that assertion and will rerun.
NOTICE, all 12 focused Node contract/gate tests, parts, gate-scope self-test, pages, basics, lint and native policy pass. Blood check passes; running the fresh native tests next, then lint/build/replay. Whole gate remains reserved for merge tests.
All 37 native Blood tests passed uncached with zero failures/skips/refusals. Re-running NOTICE generation leaves the file byte-for-byte unchanged; remaining focused native lint/build/replay is in progress.
Finished: NOTICE attribution survives regeneration and the namespace assertion accepts source-notice whitespace. Native check, 37 native tests, zero-findings lint, fresh build, all five replay tests, all 12 Node contracts, notice/parts/pages/basics/spec/exact/lint checks pass. Whole gate, workspace-wide Rust tests, coverage and unrelated language generator checks were not run: this session permits focused checks and the review fix changes notice placement and a Node assertion only.
