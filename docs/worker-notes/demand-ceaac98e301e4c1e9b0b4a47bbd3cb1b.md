Implement the supplied Java jar and Maven workflow packet without changing its plan.
Inspect binding generators and gate parts; start with failing Rust contract tests.
Add bundled native extraction, platform replay, POM version guard and package documentation.
Run focused checks only; full gate belongs to merge review.
Inspected binding: loader searches local build trees; Maven POM and workflow are absent. Empty CodeGraph index requires file reads. Next: failing Rust packaging contracts, then jar loader and standalone gate part.
Wrote failing Rust packaging contracts; implementing default jar extraction and version guard. Existing Java source layout is preserved in Maven compiler configuration.
- 2026-12-31T09:25:13Z launcher: no commit for 60 s; 243 s elapsed. Files changed so far: docs/worker-notes/demand-ceaac98e301e4c1e9b0b4a47bbd3cb1b.md, java/pom.xml, java/src/com/ricemath/pressure/Native.java, java/test/com/ricemath/pressure/NativeLoaderTest.java, java/test/com/ricemath/pressure/ReplayTest.java, tests/ci_workflows.rs, tests/java_maven.rs, tools/check_java_version.sh, tools/gate.d/45-java-maven.sh, tools/gate.sh.
Workflow now preserves the supplied five runners and publish conditions; replay uses the existing oracle TSV generators outputs because this repository has no fixture_results example. Running the offline jar step next.
Added Maven/Gradle usage, five-platform documentation, changelog part and expansion note. Focused Rust contracts now run alongside the workflow action-pin and gate-scope tests.
Offline jar step passed: 324 replay checks, platform diagnostics, path override precedence, private directory permissions and shutdown cleanup. Now checking existing Java suites, generated files, javadoc and lint.
Focused Rust tests passed (8 total); gate-scope self-test passed. Attempting Maven only offline to check local packaging plugins; no downloads permitted.
Existing Java suites all passed: replay 324, coverage 48, errors 140, settings 41, threads 8000 and example 3 checks. javac, javadoc doclint, generated Java check and lint checks passed.
Clippy workspace/all-targets and fmt passed; basics, pages and generated-page checks passed. Maven cannot use its default cache in this sandbox; checking offline with a temporary cache and running Kotlin consumer tests next.
Kotlin consumer tests passed, including 324 replay rows. Offline Maven parses the POM but cannot resolve uncached plugins; no network attempted. Added missing-resource-on-supported-host and invalid-property precedence checks.
Final review: jar replay and loader edge cases pass; Kotlin consumer passes; missing-language-folder package tests skip correctly. Maven requires uncached plugins and full gate stays with merge review. All task code and tests are written; no publication performed.
