# MATLAB pressure language gaps

The eight C batch operations use existing array-enabled MATLAB calls under the plain names:
`cylinder_pressure_hoop`, `cylinder_thickness_hoop`, `pipe_bending_stress`,
`pipe_displacement_stress`, `pipe_pressure_thickness`, `pipe_pressure_thickness_simple`,
`saddle_longitudinal_stress` and `saddle_shear_stress`. Each takes the same arguments as
its scalar form and returns an array with the input shape; scalar inputs broadcast.
`docs/language-coverage.md` records these names.

The new signature is `s = ricemath.pressure.settings_set_fraction(s, key, num, den)`.
Both integers are scalar `int64`; the C library validates their range and the setting.
The returned settings have the rounded fraction value and zero standard deviation.
The original settings are unchanged.

`matlab/tests/run_tests.m` replays existing generated pressure data for row, column,
matrix and empty arrays, both with scalar broadcasts and with all inputs arrays.
Array values must equal scalar values exactly and agree with the oracle to relative
error at most 1e-12. Fraction values must match the generated hexadecimal binary64 bits.
The focused Octave run passed with zero failures in 4 seconds, including the 324 existing
reference rows. Tests also cover mismatched array shapes, invalid elements, rejected fractions,
unknown keys, integer types and settings preservation on errors.

No Rust result or C API changes are included. The other MATLAB uncertainty gaps are outside this task.
