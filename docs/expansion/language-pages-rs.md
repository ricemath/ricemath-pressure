# Language page wording

The Ada, C and JavaScript pages put build and test details in a final
Technical notes section. The example output heading on the JavaScript page
now describes the output alone.

There are no new signatures or numerical changes. Accuracy is unchanged.
A comparison with the task's base commit preserves all code blocks, table
rows, inline names, language links, release notes and footers in these pages.

The Rust test `language_pages_keep_build_work_in_final_technical_notes` in
`tests/user_pages.rs` checks the expected wording and section order. Its
first run failed on the Ada test instructions; it passes after the page edits.
The page checker also passes for all 17 pages.

Other language pages and numerical behavior are outside this change.
