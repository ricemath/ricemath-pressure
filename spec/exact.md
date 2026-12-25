# Exact numbers stay exact
This file is a rule for every function of this library, together with `spec/settings.md` and `spec/uncertainty.md`. Where it adds to one of them, this file goes first. A task does not change it; when it looks wrong, stop and ask one question.
An exact number has no measurement in it: an integer, a fraction of two integers that a formula contains (1/2, 4/405, 743/336), a number that a standard defines (the speed of light, the standard gravity), and a mathematical constant (pi, ln 10). An exact number has a standard deviation of 0. It is never written as rounded decimal text, and it is rounded to `f64` one time only.
## 1. In the code
1. A fraction is two integers: `const NAME: f64 = exact::ratio(4, 405);`. The value is the `f64` nearest to the fraction. Do not write `0.009876543209876543`.
2. Combine exact factors before the rounding: `(2/3) * (9/4)` is the one constant `ratio(3, 2)`. Do not multiply two rounded constants.
3. Apply a fraction with the fewest roundings. For 1/q divide by the integer (`x / 3.0`). For p/1 multiply by the integer. For another p/q multiply by the one constant `ratio(p, q)`.
4. An integer exponent is a product or `powi`. The exponent 1/2 is `sqrt` and 1/3 is `cbrt`; 3/2 is `x * sqrt(x)` and 2/3 is the square of `cbrt(x)`. Another fixed exponent p/q is `pow(x, ratio(p, q))`. An exponent that a paper fitted is a setting, not a fraction.
5. A mathematical constant comes from `core::f64::consts`, or it is one constant that a generator in `tools/oracle/` made (correctly rounded, 17 significant digits); its comment gives the exact formula. A number that a standard defines is written with all digits of the definition.
6. A count, an index and an order are integer types in a signature, not `f64`.
7. A number of a source (a line of `spec/constants.tsv`, `spec/settings.tsv` or `spec/calibrations/shipped.tsv`) is written as the source prints it. A fraction that a source prints (2/3) is written as that fraction.
8. A power of ten with an exponent of 0 or more is written `1eN` (`1e7`, `1e44`). Do not write a negative power of ten: divide by the positive power (`x / 1e7`, not `x * 1e-7`). Where the formula is a logarithm, subtract the exponent (`log10(x) - 44.0`).
## 2. The check
`tools/check_exact_numbers.py` is a step of `tools/gate.sh`. It reads the code of each file in `src/` (not comments, not strings), up to a line that is `#[cfg(test)]`: unit tests at the end of a file are not read. A decimal literal passes when one of these is true:
- its decimal text is exact in binary (`2.0`, `0.5`, `1.5`, `0.125`, `1e3`);
- it is a power of ten of rule 8 (`1e44`);
- its value is equal to a number in a cell of `spec/constants.tsv`, `spec/settings.tsv` or `spec/calibrations/shipped.tsv` (a number of a source);
- its line ends with the mark `// exact-ok: <reason>`; this mark is only for a tolerance or a limit of an algorithm, never for a number of a formula or of a paper;
- it is between the lines `// exact-ok-begin: <reason>` and `// exact-ok-end`; this is only for a table of rule 5, and the reason names the generator.
Each other decimal literal stops the gate. The message names the file, the line and the literal.
## 3. Module `exact`
- `pub const fn fraction(num: i64, den: i64) -> Option<f64>`: the `f64` nearest to `num/den`. `None` when `den` is below 1, or when `num` or `den` is above 2^53 in size. With these limits the two conversions are exact and the one division is correctly rounded.
- `pub(crate) const fn ratio(num: i64, den: i64) -> f64`: the same value for a `const` item of the library. A fraction that `fraction` refuses stops the build. Use it only in `const` items.
## 4. Settings and config text (this adds to `spec/settings.md`)
1. A number in config text (section 3.1 rule 4, and the `.env` form) is also a fraction `p/q`: an optional sign, digits, `/`, digits. No space, no decimal point and no exponent. `q` is 1 or more; `p` and `q` are at most 2^53 in size. The value is `fraction(p, q)`. For a numeric key, each other text with a `/` is `BadNumber`. A full YAML parser reads `1/3` as text; a language package passes that text to the core.
2. A `key_sd` line can be a fraction. Rule 5 of section 3.1 stays: a value without its `_sd` line is exact.
3. `Settings::set_fraction(&mut self, key: &str, num: i64, den: i64) -> Result<(), ConfigError>` sets the value of `key` to the fraction, with a standard deviation of 0. A fraction that `fraction` refuses is `BadNumber`.
4. `spec/settings.tsv` writes a default that is a fraction as `p/q`. The code makes it with `ratio(p, q)`.
5. Written text (section 3.3): `yaml()` writes an exact value as `p/q` when the value is not an integer, its shortest decimal text has more than 15 significant digits, and a fraction with `q` of at most 100000 gives the same `f64`. It uses the smallest such `q`. Each other value is written as before. The text gives the same settings back, bit for bit.
## 5. Specifications and reference values
- `spec/functions/<name>.yaml`: the key `formula` writes each exact coefficient as a fraction or an integer.
- A generator in `tools/oracle/` uses the same fractions (`fractions.Fraction`, or `mpmath.mpf(p) / q`), never a decimal for an exact number.
- A point where the formula has a known exact value (a spin of 0, an index of 1, a redshift of 0) has a test. The specification of the function says if the result has the exact bits, or how many units in the last place it can differ.
- A batch call and a SIMD kernel use the same constants as the plain function: the same bits.
