# Settings: cited constants that the user can change

This file is the rule for the settings of this library. A task does not change it; when it looks wrong, stop and ask
one question. The same form is used in every ricemath library that has settings, so a user learns it once.
In this file `pressure` is the section name of this library in a config file and `PRESSURE` is the same word in capitals.

## 1. Principle

A function holds only the form of a formula. Each number that a paper measured, fitted or chose is data:

1. **Constants** of physics (record `Constants`, the field `constants` of `Settings`).
2. **Choices** that researchers have opinions about (plain fields of `Settings`).
3. **Calibration sets**: the fitted coefficients of one relation from one paper (a record with a key; a field of
   `Settings` holds the default set of each relation).

No function has a measured, fitted or chosen number in its code. Each default has a citation key, a locator and the
mark exact or a standard deviation. The data is in three files:

- `spec/constants.tsv`: the named sets of constants;
- `spec/settings.tsv`: one line for each field of `Settings` (a task that adds a field adds its line);
- `spec/calibrations/shipped.tsv`: one line for each coefficient of each calibration set that the library has.

`spec/config_cases.tsv` holds cases for the config text of section 3 (the same cases are in each library).

`spec/calibrations/README.md` gives the columns and the rule for a new calibration set. The test
`tests/settings_data.rs` reads these files: it compares each value with the value in the code and it runs each
config case. It is a test of the repository: its name is in the `include` list of `Cargo.toml` with a `!` so that
it is not in the package.

## 2. Types (module `settings`)

- `pub struct Settings`: Debug, Clone, Copy, PartialEq. Every field is public. A numeric field is a `Measured<f64>`
  (see `spec/uncertainty.md`). A field that selects a calibration set holds the record of the set, not its key.
  `Settings::DEFAULT` is a `const`; `Default` gives the same value. There is no global or static state that changes.
- `pub struct Constants`: Debug, Clone, Copy, PartialEq; public `Measured<f64>` fields in SI units, and `key` and
  `citation` as in a calibration set; named sets as `const`s (the rows of `spec/constants.tsv` give the sets, their
  keys and the field names). Each constant is finite and above 0. The field `constants` of `Settings` is a set
  field, so the rules for a calibration set field apply to it.
- Each kind of calibration set is its own record (for example the numbers of a size factor). Every field is public:
  the coefficients as `Measured<f64>`, `scatter: f64` (dex, 0 when the paper gives none), `valid_min` and `valid_max`
  of each input (`f64`, infinite when the paper gives no range), `key: &'static str` and `citation: &'static str`.
  Each named set of the data files is an associated `const`. `by_key(key) -> Option<Self>` finds a named set and
  `KEYS: &[&str]` lists them. A user makes a set of their own with a struct expression or changes a copy of a named
  set; such a set has the key that the user gives it.
- `pub struct SettingInfo { pub key: &'static str, pub unit: &'static str, pub citation: &'static str, pub locator: &'static str, pub exact: bool, pub text: &'static str }`
  and `Settings::info() -> &'static [SettingInfo]`: one entry for each numeric field and each set field, in the order
  of `spec/settings.tsv`.
- Access by name, for the config text and for the other languages:
  `Settings::get(&self, key: &str) -> Option<Measured<f64>>`,
  `Settings::set(&mut self, key: &str, value: Measured<f64>) -> Result<(), ConfigError>`,
  `Settings::set_named(&mut self, key: &str, set_key: &str) -> Result<(), ConfigError>` (select a named set).
  The key of a numeric field is its field name. The key of one coefficient of a set field is `field.coefficient`
  (for example `size_factor.zero_point`). The key of a constant is `constants.name`. The key `name_sd` reads or
  sets the standard deviation of `name` (in `get`, the returned `value` is that standard deviation). A field name
  has no two underscores in a row and does not end in `_sd`.
  `set_named` gives `UnknownSet` for a key that is not a named set of that field: an unknown key, a set of
  another kind, and a set of the same kind that belongs to another field (`spec/calibrations/README.md` rule 14).
- `pub fn named_set_value(set_key: &str, coefficient: &str) -> Option<Measured<f64>>`: one coefficient of a named
  set of any kind (constants and calibration sets). The data test and the other languages use it.
- Build the settings as one generic part and one table. The generic part parses text and knows nothing about the
  fields. The table has one entry for each key (the functions that read and write the field, its range). A task
  that adds a field adds the field, one entry of the table and one line of `spec/settings.tsv`; it does not change
  the parser.
- `Settings::validate(&self) -> Result<(), ConfigError>`: each value is finite and in the range that
  `spec/settings.tsv` gives. `set` and the parsers do the same check for the value that they change. A function that
  receives a `Settings` with an invalid value (a user can write any number into a public field) returns its plain
  error for a bad setting; it never panics.

## 3. Config text

The core has no file access and does not read the environment. It parses text that the caller gives it. The
packages of the other languages read the file and the environment and call these functions, so that all languages
accept the same text. All of these functions work without memory allocation.

- `Settings::apply_yaml(&mut self, text: &str) -> Result<usize, ConfigError>`: the number of `key: value` lines
  that it applied.
- `Settings::apply_env_text(&mut self, text: &str) -> Result<usize, ConfigError>`: the text of a `.env` file; the
  number of lines that it applied.
- `Settings::apply_env_var(&mut self, name: &str, value: &str) -> Result<bool, ConfigError>`: one environment
  variable; `false` when the name is not for this library.
- `Settings::from_yaml(text: &str) -> Result<Self, ConfigError>`: the defaults, then `apply_yaml`.
- `Settings::yaml(&self) -> impl core::fmt::Display`: the full settings as config text (section 3.3).
- `Settings::fingerprint(&self) -> u64`: FNV-1a (64 bit) of the bytes of that text. It identifies a set of settings in
  a paper or a log. It is not a security hash.

An `apply` function changes nothing when it returns an error.

### 3.1 The `.yml` form

The accepted text is a small subset of YAML 1.2. A file that this parser accepts has the same meaning for a full
YAML parser.

The keys of this example show the forms. The keys of this library are the lines of `spec/settings.tsv`.

```yaml
# ricemath.yml: one file can hold the sections of more than one library
pressure:
  radiative_efficiency: 0.1          # a number
  radiative_efficiency_sd: 0.02      # its standard deviation; without this line the value is exact
  size_factor: nasa_rp1123   # a named calibration set
  size_factor.zero_point: 6.91      # one coefficient of the selected set
  surface_factor:                        # the same with a nested block
    set: ground
    zero_point: 6.66
    zero_point_sd: 0.01
  constants: codata2022      # a named set of constants
  constants.gravitational_constant: 6.6743e-11
cosmo:
  parameters: planck18               # a section of another library: ignored here
```

Rules:

1. Lines end with LF or CR LF. A `#` at the start of a line or after a space starts a comment. Empty lines are
   ignored. Indentation is spaces only; a tab in the indentation is an error. A document start line `---` is allowed
   once at the top.
2. A top-level key is a section. This library reads the section `pressure` and ignores every other section with all of
   its lines. A file without the section `pressure` sets nothing and is not an error. A file where the section appears
   two times is an error.
3. In the section, a line is `key: value` or `key:` followed by a block that is indented more. A block has only
   `key: value` lines: at most two levels below the section name. A deeper level is an error; the error names
   the first line of the deeper block. In a block of a set field, the line `set: name` selects a named set.
4. A value is a number in decimal or scientific notation (the text that Rust `str::parse::<f64>` accepts, but not
   `inf`, `infinity` or `nan`), or a word of letters, digits, `_`, `.`, `+` and `-`. A value can be in single or
   double quotes; a quoted value has no escape characters. Lists (`- item`, `[a, b]`), flow mappings (`{a: 1}`),
   anchors, aliases, tags, multi-line strings and a key that occurs two times are errors.
5. `key_sd` sets the standard deviation of `key`. When a text sets `key` and not `key_sd`, the standard deviation
   becomes 0: a user who replaces a measured default with their own number gets an exact number until they give its
   standard deviation.
6. Selecting a named set replaces the whole set. Lines that change one coefficient of the same field are applied
   after it, in any order of the lines in the text.
7. An unknown key in the section `pressure`, an unknown set name, a value outside its range and a negative standard
   deviation are errors. A spelling mistake never changes a result silently.

### 3.2 The `.env` form and environment variables

One line for each value. The name is `RICEMATH_PRESSURE_` and the key in capitals; a `.` of a key is written as two
underscores.

```sh
RICEMATH_PRESSURE_RADIATIVE_EFFICIENCY=0.1
RICEMATH_PRESSURE_RADIATIVE_EFFICIENCY_SD=0.02
RICEMATH_PRESSURE_SIZE_FACTOR=nasa_rp1123
RICEMATH_PRESSURE_SIZE_FACTOR__ZERO_POINT=6.91
```

Rules for `.env` text: one `NAME=value` on a line; empty lines and lines that start with `#` are ignored; `export `
before the name is allowed; the value can be in single or double quotes; spaces around the value are removed; no
variable expansion and no escape characters. A line whose name does not start with `RICEMATH_PRESSURE_` is ignored (the
file can hold the values of other programs). A name with this start and an unknown key is an error. Rules 5 to 7 of
section 3.1 apply.

### 3.3 Written text

`Settings::yaml()` writes the section `pressure` with every numeric field (and its `_sd` line when it is not 0) and every
set field as a nested block with `set:` (the key of the set) and all coefficients, in the order of
`spec/settings.tsv`. Each line ends with a comment that holds the citation key. Numbers are written with the shortest
text that gives the same `f64` back (the Rust `Display` of `f64`). `Settings::from_yaml` of the written text gives a
`Settings` that is equal to the first one; a test proves it for the defaults and for changed values.

### 3.4 Errors

`pub struct ConfigError { pub kind: ConfigErrorKind, pub line: u32, pub start: u32, pub end: u32 }`: the line number
(first line 1; 0 for a call of `set`) and the byte range in the text of the key or value that is wrong, so a caller
can show it. `#[non_exhaustive] pub enum ConfigErrorKind { UnknownKey, UnknownSet, BadNumber, OutOfRange,
NegativeStdDev, BadSyntax, TooDeep, DuplicateKey, DuplicateSection, NotSupported }`; `NotSupported` is for YAML
that is correct but outside the subset (a list, an anchor). Display: `line {line}: {text of the kind}`.

## 4. Order of sources

The core applies what it is given, in the order of the calls; a later call replaces an earlier value. The language
packages use this order: built-in defaults, then the file, then the environment, then values that the program sets,
then an explicit argument of one call. The Python package reads the variables `RICEMATH_PRESSURE_*` and the file that the
variable `RICEMATH_CONFIG` names when it is imported; it never searches a directory for a file.

## 5. Use in functions

A function that needs a constant, a choice or a calibration reads it from its `settings` argument (the `_with` form
and the forms with uncertainty, see `spec/uncertainty.md`). The plain function of the same name uses
`Settings::DEFAULT`. A function that can use more than one calibration set of the same kind takes
the set as an argument when the choice is part of the question (for example the line that was measured); the
settings field gives the default for the simple call.

A function that takes a calibration set as an argument has the set as its first argument, as a reference. When it
uses no other setting, it has no `_with` form, and in its forms `_u`, `_propagate` and `_budget` the reference to
the set takes the place of `settings`: the coefficients of the set are then the settings part of the uncertainty.
When it also uses a constant or a choice, it keeps the `_with` form and the `settings` argument, and the set comes
after `settings`. The documentation shows the call with a named set and the call with the field of a `Settings`
value (for example `&settings.size_factor`).

## 6. Tests of a settings task

- Each default in the code is equal to its row of the data files (the test reads the files).
- Each accepted and each refused form of sections 3.1 and 3.2 has a test; each kind of error has a test that checks
  the line and the byte range.
- A changed setting changes the result of a function that uses it, and does not change a function that does not.
- Written text gives the same settings back; the fingerprint changes when a value changes and is the same for
  equal settings.
- An example in `examples/` reads `ricemath.yml` with the standard library and calls `apply_yaml`.
