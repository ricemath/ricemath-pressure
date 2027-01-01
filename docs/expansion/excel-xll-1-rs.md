# Excel XLL pressure coverage

The add-in adds the eight C-header batch signatures as `PRESSURE_<FUNCTION>_BATCH`,
with the same argument order as each scalar form. Inputs are equal-shaped numeric
ranges and outputs keep their shape. Scalars are single-cell ranges, without broadcasting.

New settings signatures are `PRESSURE_SETTINGS_SET_FRACTION(key, num, den)`,
`PRESSURE_SETTINGS_SET_NAMED(key, set_key)`, `PRESSURE_SETTINGS_VALIDATE()` and
`PRESSURE_SETTINGS_FINGERPRINT()`. The fingerprint is 16 hexadecimal characters,
preserving every bit of the C library's 64-bit result.

The existing C replay suite checks each batch against the generated oracle rows in
`tests/data/thickness.tsv` and `tests/data/piping.tsv` at the suite's relative tolerance
of 1e-9, and requires bit equality with the scalar call. The measured maximum
relative error across the eight batch functions was 2.18523e-16; all scalar bits matched. Exact settings fractions
are checked against the generated `tests/fixtures/exact_numbers.tsv` reference bits;
fingerprints are compared in full with the core result. Range errors, cell errors,
nonfinite numbers, invalid fractions and named-set errors are exercised there too.

Correlation-matrix forms remain outside this change. No core formula or C-header
signature changes. Excel operation is tested through the host XLOPER12 replay;
a Windows Excel application is not used by that test.
