# Repository rules

Read README.md and PLAN.md first. CLAUDE.md points here.
Keep the crate `no_std`. Licence: MIT OR Apache-2.0.
Copyright (c) 2026 Kevin J. Rice. Do not change the licence text.
Read only sources recorded in PROVENANCE.md; record each new source before using it.
Do not read, download, run or copy Numerical Recipes, GSL or other GPL/LGPL code.
Write Rust code from the mathematics; never port upstream code.
Never type fixture values: generate them with tools/oracle/ generators.
A citation has a source, locator and read value (direct, via or none).
Write `missing` for any locator that was not read.
A row names its files and starts with a failing Rust test; keep changes scoped.
New files belong in folders. Use Rust tests; this crate has no pytest tests.
Generated reports go in docs/ (for example docs/validation-report.json), never the root.
Code and comments contain no private paths, hosts, secrets or development branches.
Do not publish or push. Keep tools/gate.sh green; its final line is GATE GREEN.
Run builds with nice -n 10 and cargo -j 2, --offline and --locked.
Run no other project's tests. Pin every CI action by its full commit hash.

## Lint

The crate has lint standard v1 (tools/lint/: clippy.toml, ruff.toml, check_lints.py, baseline.txt).
New code in src/ has no `[i]` index, no `unwrap`, no `panic` and no `#[allow]`.
An exception is an `expect` with a `reason`, and its line in tools/lint/baseline.txt (`python3 -I tools/lint/check_lints.py --write` makes it).
A new Python file has no ruff finding (`ruff check --config tools/lint/ruff-baseline.toml tools tests`).

## Rules of this library

These rules go before the rules above when the two differ.

Read spec/settings.md, spec/uncertainty.md and spec/exact.md before the first change. Do not change these three files.
An exact number is a fraction of two integers (`exact::ratio`) and never rounded decimal text; `tools/check_exact_numbers.py` stops the gate on each other decimal literal in src/.
`f64` only. All transcendental mathematics goes through `libm`. No other dependency.
No memory allocation: the caller gives the work memory. No file, network, clock or environment access.
The line `#![forbid(unsafe_code)]` of src/lib.rs stays; only a SIMD task changes it, as its text says.
`unsafe` code is allowed only in the workspace member capi/ (the C boundary), each time with a `// SAFETY:` comment. capi/include/ricemath_pressure.h is written by tools/gen_capi.py; the gate fails when it differs.
A function holds the form of a formula. A number that a paper measured, fitted or chose is never in the
code of a function: it is a field of `Settings` or a coefficient of a calibration set, with its citation.
Units: SI everywhere (m, kg, s, N, Pa, rad, K). Another unit is in the name of the argument. Angles are in radians.
`log_` before a quantity in a name means log10 of it.
Each function has the forms of spec/uncertainty.md section 2. A doc comment shows the plain call first.
Calibration sets: follow spec/calibrations/README.md. Ship a set only when your reading of its source is
equal to the planner record. Never write a constant of a paper from memory.
Write neutral words about sources. Never write that a paper has an error; write the two readings.
Each field of `Settings` has a line in spec/settings.tsv. Each coefficient of a shipped calibration set has
a line in spec/calibrations/shipped.tsv. tests/settings_data.rs compares these files with the code.
A function specification is spec/functions/<name>.yaml with the keys name, signature, formula, units, range,
errors, settings, derivatives and citation. Other data files in spec/ end in .tsv or .md, never in .yaml.
A fetched document goes to docs/sources/ and is never in the package. Copy no sentence and no whole table.
User documentation: docs/pages/functions.md, docs/pages/settings.md and docs/pages/calibrations.md.
A task writes docs/expansion/<topic>-rs.md: its new signatures, the measured accuracy, what it left out.
README.md is for users of the library: plain words, examples that run, nothing about the development work.

## Sources

Owner decision of 2026-12-25. Use only public academic papers, government publications, and open source works whose licence fits MIT OR Apache-2.0. Do not read or use a paid standard or code (ISO, IEC, ASTM, ASME, AGMA and others), a draft or a copy of one, or code with a licence that conflicts with MIT or Apache-2.0. Trace each formula and number to a source that was read; a number from memory is not a source. A free paper gives us the formula, not the right to copy its text, tables or figures.

`matlab/` is the MATLAB package. `tools/gen_matlab.py` writes `matlab/generated/`, `matlab/+ricemath/+pressure/*.m` and the function table of `matlab/README.md`; the gate fails when a committed file differs. Octave and mkoctfile are required tools.

`kotlin/`, `php/`, `swift/` and `vb/` each have a package, its tests, its page and its own `gate.sh`. A task of one language changes only its folder and its generator in tools/.

## One file for each writer

Many tasks run side by side, and two tasks never write the same file. The folder NAME.d/ makes the file NAME.EXT:
`python3 -I tools/parts.py --write` joins `_frame.EXT` and the parts. Run it before you read a joined file or run a tool alone.
Never commit a joined file and never change a `_frame` file: write your own part. WRITER is the name of your module or language;
a later task for the same module uses the last part of its own task name. A part that says the same key as the frame replaces it.

| For | Your file |
|---|---|
| a source that was read | `PROVENANCE.d/WRITER.KEY.md` (one table row) and `docs/bibliography/works.d/WRITER.KEY.toml` |
| a remark on the sources | `PROVENANCE.d/WRITER.md` |
| the change log | `CHANGELOG.d/WRITER.md` (lines that start with `- `) |
| the register of the functions | `docs/bibliography/functions.d/WRITER.toml` |
| a function with no source | `docs/missing-citations.d/WRITER.txt` (`name<TAB>reason`; `-name` removes a line of another file) |
| lint exceptions | `tools/lint/baseline.d/WRITER.txt` (`PATH COUNT`; `-PATH` removes a line) |
| a gate step | `tools/gate.d/NN-WRITER.sh` |
| the rules of a language folder | `AGENTS.md` in that folder |
| the functions your language does not have yet | `tools/language_gaps/LANGUAGE.txt`: change only the file of your language, with `python3 -I tools/check_language_functions.py --write` |

A function cites only works of its own WRITER, of `seed` or of the frame. When another module has the source already, write your
own file with the same KEY; the join keeps one. src/lib.rs, Cargo.toml, Cargo.lock, README.md, the pages in docs/ and this file have no part: only a
task whose text names the file changes it, and two such tasks never run at the same time. A task for a new module needs a task
before it that adds the empty module to src/lib.rs.
After a merge of the base that stops in a joined file or in a `_frame` file: take the side of the base (a joined file is not in
git), and put the lines that your branch added into your own part. In src/MODULE.rs of your module take the side of your branch.
After a merge conflict in tools/language_gaps.txt or in tools/language_gaps/: take the version of the base (when the base does not have the file, `git rm` it), then run `python3 -I tools/check_language_functions.py --write`. Never join both sides: this brings back lines of finished functions.
`cargo test --offline` must also pass in a fresh clone where `tools/parts.py --write` never ran. A Rust test that reads a joined file
gets the text at run time from `python3 -I tools/parts.py --show NAME` (std::process::Command, current_dir CARGO_MANIFEST_DIR); no
`include_str!` and no read_to_string of a joined file. A test that reads files outside of the package gets a line `"!/tests/NAME.rs"`
in `include` of Cargo.toml when it cannot pass in the package.
