# Expansion note: settings and config text

Status: all items of the work list are done.

## Source reading

`docs/sources/arxiv-2409.03787.pdf` (sha256 in PROVENANCE.md), Table XXXII, read directly on 2026-12-25:
c, G (6.674 30(15) x 10^-11), h, k and e agree with `spec/constants.tsv`. For the Stefan-Boltzmann constant the table
prints 5.670 374 419 ... x 10^-8 (exact); the file has 5.6703744191844294e-08 from 2 pi^5 k^4 / (15 h^3 c^2). The two
readings agree in the printed digits. The code uses the value of the file. `Constants.citation` holds the locator and `read: direct`.

## Public signatures

Module `error`: `#[non_exhaustive] enum Error { OutOfRange { argument }, NotFinite { argument }, BadSetting { setting } }`
(Display; `std::error::Error` with feature `std`).

Module `uncertain`:
- `struct Measured<T>`; `Measured<f64>::new(value, std_dev) -> Result<Self, UncertainError>`, `const fn exact(value) -> Self`, `const fn value(&self) -> f64`, `const fn std_dev(&self) -> f64`
- `enum WarningKind { NearLimit, OutsideCalibration }`; `struct Warning { kind, input }`
- `struct Uncertain<T> { value, std_dev, warning }`; `struct Unavailable { reason }`; `type Field<T>`
- `enum UncertainError { BadStdDev { input }, BadCorrelation { reason }, Unavailable(Unavailable), Plain(Error) }`
- `struct Propagated<T, const N: usize> { output, gradient }`; `struct Budget<T> { value, from_inputs, from_settings, scatter, total, warning }`
- `fn linear_from_log10(value_dex: Measured<f64>) -> (f64, f64, f64)`
- `fn log10_from_linear(value: f64, std_dev: f64) -> Result<Measured<f64>, Error>`
- crate-private: `root_sum_squares`, `scatter_part`, `budget_from_parts`, `Measured::from_parts`

Module `settings`:
- `struct Constants` (six `Measured<f64>` fields, `key`, `citation`); `Constants::CODATA2022`, `KEYS`, `by_key(&str) -> Option<Self>`
- `struct Settings { constants }`; `Settings::DEFAULT`; `Default`
- `struct SettingInfo { key, unit, citation, locator, exact, text }`; `Settings::info() -> &'static [SettingInfo]`
- `Settings::get(&self, &str) -> Option<Measured<f64>>`; `set(&mut self, &str, Measured<f64>) -> Result<(), ConfigError>`; `set_named(&mut self, &str, &str) -> Result<(), ConfigError>`; `validate(&self) -> Result<(), ConfigError>`
- `fn named_set_value(set_key: &str, coefficient: &str) -> Option<Measured<f64>>`
- Table: `NUM_TABLE` (one entry per numeric key: get, put, range) and `SET_TABLE` (one entry per set field). A new setting adds entries here and a line in `spec/settings.tsv`.

Module `config`:
- `struct ConfigError { kind, line, start, end }`; `#[non_exhaustive] enum ConfigErrorKind` (ten kinds of spec/settings.md 3.4)
- `Settings::apply_yaml(&mut self, &str) -> Result<usize, ConfigError>`; `apply_env_text(&mut self, &str) -> Result<usize, ConfigError>`; `apply_env_var(&mut self, &str, &str) -> Result<bool, ConfigError>`
- `Settings::from_yaml(&str) -> Result<Self, ConfigError>`; `yaml(&self) -> impl Display`; `fingerprint(&self) -> u64`

## Design

One generic parser per form yields items (key, value, line, byte ranges); both forms feed one `classify` and one apply that
runs four passes (check, select sets, set values, set standard deviations) on a copy, so an error changes nothing and the
order of lines does not matter. Keys are held in a 96-byte array on the stack: no allocation.

## Measured accuracy

Not applicable: no formula yet. The constants equal the data files bit for bit (tests/settings_data.rs).

## Left out and notes

- A set whose key the user made up is written by `yaml()` with that key; `from_yaml` refuses it (`UnknownSet`).
- Key longer than 96 bytes gives `UnknownKey`.
- `ricemath.yml` is not in the repository (new files go into folders); the example reads the path of its first argument, default `ricemath.yml`.
