# Exact numbers stay exact (Rust)

Rule: `spec/exact.md`. All eight items of the work list are done.

## New signatures

- `exact::fraction(num: i64, den: i64) -> Option<f64>` (public, `const`): the `f64` nearest to `num/den`; `None` for `den` below 1 or a part above 2^53 in size. `fraction(i64::MIN, 1)` is `None`.
- `exact::ratio(num: i64, den: i64) -> f64` (`pub(crate)`, `const`): the same value; a refused fraction is a panic at build time. It has no user yet (the first function of the library will use it).
- `Settings::set_fraction(&mut self, key: &str, num: i64, den: i64) -> Result<(), ConfigError>`.
- Config text: the form `p/q` for a value and for a `_sd` line in the `.yml` and `.env` forms. One private function, `parse_number`, reads the number text for both forms.
- `Settings::yaml()` writes an exact non-integer value as `p/q` when it has more than 15 significant digits and a fraction with `q` of at most 100000 gives the same bits.

## The check

`tools/check_exact_numbers.py` (run with `python3 -I`; `--self-test` runs its own cases; `--src DIR` checks another folder). `tools/gate.sh` runs the self-test and then the check before the cargo steps.

## Changed literals

None. Each decimal literal of `src/` is a number of `spec/constants.tsv` or is exact in binary, so no result changed in any bit.

## Reference values

`tools/oracle/exact_numbers.py` writes `tests/fixtures/exact_numbers.tsv` (14 fractions and `stefan_boltzmann_constant` from mpmath with 60 digits). The default of `stefan_boltzmann_constant` in `spec/constants.tsv` has the bits of the generator.

## Left out

Nothing in the work list. A YAML parser outside the core reads `1/3` as text and passes it on (rule 4.1).
