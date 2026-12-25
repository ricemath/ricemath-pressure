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
