Implement the supplied Java jar and Maven workflow packet without changing its plan.
Inspect binding generators and gate parts; start with failing Rust contract tests.
Add bundled native extraction, platform replay, POM version guard and package documentation.
Run focused checks only; full gate belongs to merge review.
Inspected binding: loader searches local build trees; Maven POM and workflow are absent. Empty CodeGraph index requires file reads. Next: failing Rust packaging contracts, then jar loader and standalone gate part.
Wrote failing Rust packaging contracts; implementing default jar extraction and version guard. Existing Java source layout is preserved in Maven compiler configuration.
- 2026-12-31T09:25:13Z launcher: no commit for 60 s; 243 s elapsed. Files changed so far: docs/worker-notes/demand-ceaac98e301e4c1e9b0b4a47bbd3cb1b.md, java/pom.xml, java/src/com/ricemath/pressure/Native.java, java/test/com/ricemath/pressure/NativeLoaderTest.java, java/test/com/ricemath/pressure/ReplayTest.java, tests/ci_workflows.rs, tests/java_maven.rs, tools/check_java_version.sh, tools/gate.d/45-java-maven.sh, tools/gate.sh.
Workflow now preserves the supplied five runners and publish conditions; replay uses the existing oracle TSV generators outputs because this repository has no fixture_results example. Running the offline jar step next.
