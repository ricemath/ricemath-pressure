# Changelog

## Unreleased

- The rules of the library: settings with cited constants (`spec/settings.md`), uncertainty and exact numbers (`spec/uncertainty.md`), the first set of constants and the planner records of the calibrations.
- The modules `error`, `uncertain`, `settings` and `config`: the types of the uncertainty rules, `Settings` with the CODATA 2022 constants, and the `.yml` and `.env` config text.
- The module `exact` (`fraction`), fractions `p/q` in config text, `Settings::set_fraction`, and the gate check `tools/check_exact_numbers.py` (`spec/exact.md`).
