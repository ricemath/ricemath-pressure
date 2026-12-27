I will check the three language pages against the existing page rules.
I will keep examples and commands intact and move build-work text into technical notes.
I will add a focused Rust regression check before changing the pages.
I will run the page check, focused Rust tests, and the project gate.
The focused regression test now checks the expected page wording and final technical-notes section; its first run is compiling.
The new Rust test failed on the original Ada test instructions. After moving build and test text, all three page tests pass in 0.07 s; the page and generator checks also pass.
The full gate has passed package isolation and lint checks and is compiling workspace tests. The first base-content comparison hit shortened command output; I will compare against base text written directly to temporary files.
The base comparison now passes for all three pages: examples, tables, inline names, language links, release notes and footers are preserved. Workspace Rust tests and doctests pass; the gate has reached language package checks.
The gate passed R, C smoke and example checks, SIMD batch tests, and microcontroller builds. It is now building WebAssembly; no gate failure has occurred.
WebAssembly host tests, reference replay, JavaScript tests and the unchanged README output all pass. The gate is checking C# next.
C# passed 1116 checks; MATLAB and Octave passed all reference rows. The gate is continuing through Excel and the remaining language bindings.
Excel, COBOL, Fortran and Perl checks pass. Java and the final language checks remain; all page edits and preservation checks are complete.
Java and Excel XLL passed, including registration, reference replay and README checks. The gate has reached Go; no changes beyond page wording, its Rust regression test and required notes were needed.
Go passed with zero lint issues and passing race tests. The final Ada build and tests are running; the full diff has no whitespace faults.
Finished: the full project gate exited 0 with final line GATE GREEN. The page regression tests pass, the base-content comparison preserves examples and reference text, and no further changes are needed.
