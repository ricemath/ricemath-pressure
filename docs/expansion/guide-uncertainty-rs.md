# Numbers with an uncertainty guide

No library signatures changed. The canonical page is
`docs/guide/numbers-with-an-uncertainty.md`; its index and incoming links use that name.

The vessel-wall example uses adjacent plain and uncertain calls in Rust and every
current language package with that call. `tests/doc_examples.rs` executes the
snippets from the page. The reference outputs come from
`tools/oracle/guide_uncertainty.py`, using the defining hoop-stress equation and
its derivatives at 50 decimal digits. Agreement is checked at the displayed
six decimal places in mm (nine decimal places in m for spreadsheet cells).
Fortran omits the leading zero of a fractional result in its chosen format.

The guide explains the standard deviation, exact inputs, first-order propagation,
correlation, warning and unavailable-result forms, and exact versus measured settings.
It adds no formula, calibration or source values. It leaves out distribution
sampling and code compliance checks. Existing Rust and Python guide execution
remains covered, including deliberate output-mismatch rejection.

Repository-only tests read documents at run time using CARGO_MANIFEST_DIR and skip
when docs/ is absent from an unpacked crate, before any external tool is started.
