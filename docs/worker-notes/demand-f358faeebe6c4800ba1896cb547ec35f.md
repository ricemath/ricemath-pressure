I will inspect the MATLAB generator and existing replay tests for the nine named gaps.
I will add bindings through the generator and test them against existing generated data.
I will update only MATLAB gap records and task documentation, keeping Rust and C APIs unchanged.
I will run focused checks; the whole gate is reserved for merge tests.
The eight batch calls already map to array-enabled plain MATLAB functions; I will document these names and add array replay coverage. The fraction setter needs an integer-preserving MEX binding. mw-test does not recognize MATLAB files and fails with a cargo collect-only option; focused commands will be used directly.
Added a Rust repository coverage regression before implementation; it checks that the nine task names leave the MATLAB gap file and skips in packaged crates. Existing generated exact-number fixtures cover fraction rounding and the 2^53 limits without new fixture values.
The initial Rust regression failed on the first missing batch name as expected. Added eight documented MATLAB name mappings and generated the fraction setter, preserving int64 values at the MEX boundary. Added array replay and fraction bit replay with malformed-input and atomicity checks; building the focused test dependencies now.
Focused MATLAB replay ran: all existing rows and new fraction cases passed, while 57 array error assertions failed. I am inspecting the existing error identifier/index before adjusting those checks; generator freshness, parity, and generator lint already pass.
