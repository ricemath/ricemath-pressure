I will inspect the retained Ada implementation and the page generation failures.
I will preserve the existing task scope and repair generated documentation through its generator.
I will run focused Rust and Ada checks; the full gate is reserved for merge testing.
Confirmed all requested Ada names are implemented or documented aliases; the retained README puts Batch calls after Technical notes. mw-test failed before collection because it passed unsupported --collect-only to cargo; using the focused Rust command directly.
The focused Rust test reproduced the Batch calls section-order failure. Moved that section above Technical notes, regenerated page parts, and passed all four user-page tests plus page and language coverage checks. Ada build and cross-language generator checks are running.
Validation passed: all 14 Ada AUnit tests, the README example output, four user-page Rust tests, four language-parity Rust tests, all 19 generator checks, page checks and language coverage. No generator output repair was needed beyond the Ada page section move.
Finished the retained review repair. Technical notes are the final section, generated footer checks pass, and the full gate remains reserved for merge testing as instructed.
