start: read AGENTS/PLAN, inspect python/, plan wrapper generator
read header: C fns have no settings arg, no budget/calibration C calls. plan: tools/gen_python_functions.py -> python/pyrmathpressure/_functions.py, test via tests/python_functions.rs
- 2026-12-26T01:31:17Z launcher: no commit for 60 s; 90 s elapsed. Files changed so far: docs/worker-notes/demand-1eea433db9f74c599cde0b098b1f46b0.md.
wrote errors.CallError + _call.py; next tools/gen_python_functions.py, then check script + rust wrapper test + gate line
generator + _functions.py written; building capi, then check script
check script + rust test + gate line done; writing docs/python.md, CHANGELOG, expansion note; then gate
gate green; done. open: budget/_budget (no C call), uncertain external_collapse/largest_unsupported_length (no C call), calibrations empty
