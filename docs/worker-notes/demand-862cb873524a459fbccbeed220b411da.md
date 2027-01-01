This attempt addresses the two reported FURB109 findings in the Java generator.
Read the repository rules and the Java generator context before changing code.
Replace list membership literals with tuples, preserving generated behavior.
Run focused lint and generator checks; the full gate is reserved for merge tests.
Replaced both reported list literals with tuples; Ruff passed. The mw-test wrapper routes commands to Cargo, so Python/lint commands need direct checks and Rust parity uses mw-test.
Generator --check passed and the language checker reported 159 functions across 13 languages. Refurb does not support --select here; rerunning its default check. Focused Rust parity tests are running through mw-test.
Finished: Refurb and Ruff pass, gen_java.py --check passes, and language checking passes (159 functions, 13 languages). The base diff removes exactly the eight requested Java gaps. Focused Rust execution was blocked by mw-test injecting unsupported --collect-only into Cargo; full gate deferred to merge tests as instructed.
