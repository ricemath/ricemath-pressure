Implement the eight Java pressure batch functions through the existing generator.
Read the repository rules and language replay conventions before changing code.
Add focused failing coverage, generate wrappers, and validate with focused tests.
Regenerate only the Java language gap list and leave Rust and C behavior unchanged.
Confirmed the Java generator and coverage test skip all batch declarations. The mw-test wrapper does not support this Java path, so use javac and the existing Java test entry points directly; add batch replay to ReplayTest so packaged jar checks cover it too.
CoverageTest failed with exactly eight missing batch methods before implementation. Added generated signatures, FFM batch marshalling, indexed errors, replay and boundary cases; the C library build is underway.
The C library built successfully. Strict Java compilation passed; doclint found one missing private-field comment, now corrected. Running replay, header coverage, generator consistency, and the language gap check.
Header coverage passes (56 checks) and all eight gap entries were removed with no additions. Replay showed the C boundary classifies these NaN errors as OutOfRange; changed the test to compare complete scalar error details rather than assume an error kind. Added finite-domain errors too.
The finite-domain edge case needed the section-modulus argument for pipe bending; corrected it using the existing batch-test argument convention. The existing ErrorsTest reflects over all plain calls and now encounters array methods, so restrict that scalar-only loop while batch errors remain covered in ReplayTest.
Replay now passes 1895 checks. Extended ErrorsTest argument generation to cover batch arrays too, preserving all its existing coverage. Added the expansion note with signatures and accuracy bounds; running all Java entry points and focused Rust parity tests before the jar-only replay.
