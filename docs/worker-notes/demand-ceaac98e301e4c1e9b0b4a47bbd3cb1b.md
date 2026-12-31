Implement the supplied Java jar and Maven workflow packet without changing its plan.
Inspect binding generators and gate parts; start with failing Rust contract tests.
Add bundled native extraction, platform replay, POM version guard and package documentation.
Run focused checks only; full gate belongs to merge review.
Inspected binding: loader searches local build trees; Maven POM and workflow are absent. Empty CodeGraph index requires file reads. Next: failing Rust packaging contracts, then jar loader and standalone gate part.
Wrote failing Rust packaging contracts; implementing default jar extraction and version guard. Existing Java source layout is preserved in Maven compiler configuration.
