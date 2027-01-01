# Settings

Each number that a paper measured, fitted or chose is a setting with a citation. You can change it in three ways.
The current settings are the constants of CODATA 2022 (set `codata2022`).

## 1. An attribute of `Settings`

```rust
use ricemath_pressure::settings::Settings;
use ricemath_pressure::uncertain::Measured;

let mut s = Settings::DEFAULT;
s.constants.speed_of_light = Measured::exact(3.0e8);
s.set("constants.gravitational_constant_sd", Measured::exact(1e-14)).unwrap();
s.validate().unwrap();
```

`get(key)` reads a number by name and `set(key, value)` writes it. The key `name_sd` is the standard deviation of `name`.
`set_named("constants", "codata2022")` selects a named set.

## 2. A `.yml` file

```yaml
pressure:
  constants: codata2022                     # a named set
  constants.gravitational_constant: 6.7e-11 # one coefficient
  constants.gravitational_constant_sd: 1e-14
  constants:                                # the same as a block
    set: codata2022
    speed_of_light: 3e8
```

Call `settings.apply_yaml(text)`. The program reads the file; the library does not. Other sections of the file are
ignored. A value without `_sd` is exact. A named set replaces the whole set; lines for single coefficients apply after it.
Use spaces for indentation, `#` for comments, single or double quotes without escapes. Lists, `{}` and `[]`,
anchors, tags and multi-line strings are not accepted.

## 3. A `.env` file or environment variables

```sh
RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=3e8
RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT_SD=1
RICEMATH_PRESSURE_CONSTANTS=codata2022
```

The name is the prefix and the key in capitals; a `.` is two underscores. Use `apply_env_text(text)` for a file and
`apply_env_var(name, value)` for one variable (it returns `false` for a name that is not for this library).
Lines of other programs are ignored.

## Fractions

An exact number can be a fraction of two integers: an optional sign, digits, `/`, digits. There is no space, no decimal point and no exponent. The denominator is 1 or more, and each part is at most 2^53 in size (9007199254740992). The value is the nearest `f64`. A `_sd` line can be a fraction too. Each other text with a `/` is `BadNumber`.

In a `.yml` file:

```yaml
pressure:
  constants.gravitational_constant: 1/3
```

In a `.env` file:

```
RICEMATH_PRESSURE_CONSTANTS__GRAVITATIONAL_CONSTANT=1/3
```

In code, `set_fraction` sets a value to a fraction, with a standard deviation of 0:

```rust
use ricemath_pressure::settings::Settings;
let mut s = Settings::DEFAULT;
s.set_fraction("constants.gravitational_constant", 1, 3).unwrap();
assert_eq!(s.get("constants.gravitational_constant").unwrap().value(), 1.0 / 3.0);
```

`settings.yaml()` writes an exact value as a fraction when its decimal text has more than 15 digits and a fraction with a denominator of at most 100000 gives the same `f64` (`1/3`, not `0.3333333333333333`). Other values are written as decimals.

## Written text and fingerprint

`settings.yaml()` writes all settings, each line with its citation key. `Settings::from_yaml` reads it back.
`settings.fingerprint()` is a 64-bit FNV-1a hash of that text. Put it in a paper to name the settings. It is not a security hash.

## Errors

Each error has the line (first line 1; 0 for `set`) and the byte range of the key or value. An `apply` call changes nothing when it fails.

| Kind | Meaning |
|---|---|
| `UnknownKey` | the key is not a setting |
| `UnknownSet` | the name is not a named set of that field |
| `BadNumber` | the value is not a finite number (`nan` and `inf` are refused) |
| `OutOfRange` | the value is outside its range (constants are above 0) |
| `NegativeStdDev` | a standard deviation is below 0 |
| `BadSyntax` | the text is not in the accepted form (a tab in the indentation, a line without `:`) |
| `TooDeep` | a block is deeper than two levels below `pressure` |
| `DuplicateKey` | a key occurs two times |
| `DuplicateSection` | the section `pressure` occurs two times |
| `NotSupported` | correct YAML outside the accepted subset |

## Module `cylinder`

The functions of `cylinder` use no setting. No key was added.

The modules `external` and `limit` use no setting.

The module `piping` uses no setting.

## Python

The package `pyrmathpressure` has the same three ways. The file and the environment are read by Python; the C library parses the text.

```python
import pyrmathpressure as rm

s = rm.Settings.from_file("ricemath.yml")           # also Settings(), Settings.from_env(), rm.load_env_file(".env")
s.constants__speed_of_light = (3e8, 1.0)            # value and standard deviation; `.` of a key is `__`
s.set("constants.gravitational_constant", "codata2022")   # a named set
print(s.describe())                                 # or s.describe(as_dict=True)
```

`describe()` gives, for each key, the value, the standard deviation, the unit, the citation and where the value came from: `default`, `file <path> line <n>`, `environment variable <name>` or `program`. A value that a program or a file sets for one key has no citation. Use it to say in a paper which numbers were used. One call can take `settings=`; see `python/README.md`.

## Fortran

The type `settings_t` of the Fortran module gives the same calls: `settings_default`, `settings_get`, `settings_set`, `settings_apply_yaml`, `settings_apply_file`, `settings_apply_env`, `settings_to_yaml` and `settings_describe`. See `fortran/README.md`.

## Java

The class `com.ricemath.pressure.Settings` has the same three ways: `Settings.fromFile(path)`, `Settings.fromEnv()` and `Settings.setDefault(settings)`. It also has `yaml()` and `describe()`. Java reads the file and the environment; the C library parses the text. See `java/README.md`.

## C#

`Settings` in `csharp/` has the same calls: defaults, `FromFile`, `FromEnv`, `SetDefault`, `Yaml` and `Describe` (see `csharp/README.md`). The parser is the one of the C library.

## MATLAB and GNU Octave

`ricemath.pressure.settings_set_fraction(s, key, num, den)` sets an exact fraction with
zero standard deviation. Pass scalar `int64` integers; the denominator must be positive and
each integer must have magnitude at most 2^53.

The MATLAB and GNU Octave package has the same settings calls (`settings_from_file`, `settings_from_env`, `settings_set_default`, `settings_yaml`, `settings_describe`); see `matlab/README.md`.

In COBOL the settings are the calls `rm_pressure_settings_*` of the C library; see `cobol/README.md`.

## Ada

The Ada library in `ada/` has the settings with the same text forms (the package `Ricemath_Pressure.Settings`): `.yml` text and file, `.env` text, the variables `RICEMATH_PRESSURE_*`, a default, `Yaml`, `Describe`, `Set_Fraction`, `Validate` and `Fingerprint`. The generated `Settings_Data.Info_Count` and `Info_Key`, `Info_Unit`, `Info_Citation`, `Info_Locator`, `Info_Exact` and `Info_Text` expose metadata with one-based indices. The functions of `cylinder`, `external`, `thickness`, `limit` and `piping` use no setting. See `ada/README.md`.

## Perl

The package `Math::RiceMath::Pressure` in `perl/` has the same three ways: `Settings->from_file`, `Settings->from_env` and `apply_yaml`, with `set`, `yaml`, `describe` and `set_default_settings`. Perl reads files and the environment; the C library parses the text. The tests replay `spec/config_cases.tsv`.

`settings_info_count()` gives the number of metadata entries. `settings_info($index, $field)` returns a field as text, with a zero based index and a field of `key`, `unit`, `citation`, `locator` or `text`. Both calls are exported by `Math::RiceMath::Pressure`.

## Excel

Excel keeps one set of default settings. `SETTINGS_RESET`, `SETTINGS_FROM_YAML(text)`, `SETTINGS_FROM_ENV(text)`, `SETTINGS_SET(key, value, std_dev)`, `SETTINGS_GET(key)`, `SETTINGS_YAML()` and `SETTINGS_DESCRIBE()` use the config parser of the C library. Excel cannot read a file, so the text of the file is given in a cell. See `excel/README.md`.

The Excel add-in `excel-xll/` gives the settings calls `PRESSURE_SETTINGS_*` (default, set, get, YAML text, file, variables `RICEMATH_PRESSURE_*`, describe); see `excel-xll/README.md`.
