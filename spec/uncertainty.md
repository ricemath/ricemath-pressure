# Uncertainty and exact numbers

This file is the rule for every function of this library. A task does not change it; when it looks wrong, stop and
ask one question.

Goal: a novice can use the library without the uncertainty types, and a person who wants uncertainty adds it with one
small change. Each number in the library is **measured** (a value and a standard deviation) or **exact** (standard
deviation 0).

## 1. Types (module `uncertain`; the standard form of the ricemath libraries)

- `pub struct Measured<T> { value: T, std_dev: T }`: Debug, Clone, Copy, PartialEq; private fields.
  `new(value, std_dev) -> Result<Self, UncertainError>` gives `BadStdDev { input: "" }` when `std_dev` is negative,
  infinite or NaN. `const fn exact(value)` has `std_dev` 0. The read functions are `value()` and `std_dev()`.
  `new` does not check the value: the function that receives it checks the range, as the plain call does.
- `pub enum WarningKind { NearLimit, OutsideCalibration }`, non_exhaustive.
  `pub struct Warning { pub kind: WarningKind, pub input: &'static str }`.
  Display: `near_limit: {input}` or `outside_calibration: {input}`.
- `#[must_use] pub struct Uncertain<T> { pub value: T, pub std_dev: T, pub warning: Option<Warning> }`.
  Display: `{value} +/- {std_dev}`, then ` (warning: {warning})` when there is one.
- `pub struct Unavailable { pub reason: &'static str }`; Display: `unavailable: {reason}`.
  `pub type Field<T> = Result<Uncertain<T>, Unavailable>`: one output of a function with more outputs.
- `#[non_exhaustive] pub enum UncertainError { BadStdDev { input: &'static str }, BadCorrelation { reason: &'static str }, Unavailable(Unavailable), Plain(Error) }`
  with `From<Error>` for the plain error type of the library. Display: `std_dev is negative, infinite or NaN` when
  `input` is empty, else ``std_dev of input `{input}` is negative, infinite or NaN``; `correlation matrix {reason}`;
  the text of `Unavailable`; the text of the plain error.
- `pub struct Propagated<T, const N: usize> { pub output: Uncertain<T>, pub gradient: [T; N] }`: the result of a
  `_propagate` form with one output.
- `#[must_use] pub struct Budget<T> { pub value: T, pub from_inputs: T, pub from_settings: T, pub scatter: T, pub total: T, pub warning: Option<Warning> }`:
  the result of a `_budget` form (section 4). `total` is the square root of the sum of the squares of the three parts.

The library is `f64` only. Reason: products of moduli in Pa and small areas lose too many digits in `f32`.

## 2. The forms of one function

For a base function `name` the library has these forms. A task text says when one of them is left out.

| Form | What it is |
|---|---|
| `name(inputs) -> Result<f64, Error>` | plain numbers and the built-in default settings. This is the first call that the documentation shows. |
| `name_with(settings: &Settings, inputs) -> Result<f64, Error>` | the same with the settings of the caller. `name(x)` is `name_with(&Settings::DEFAULT, x)`. |
| `name_u(settings: &Settings, inputs: Measured<f64>...) -> Result<Uncertain<f64>, UncertainError>` | one `Measured` for each real input, in the order of the plain function. An integer, an enum, a flag or a calibration set stays as it is. |
| `name_propagate(settings: &Settings, values: &[f64; N], std_devs: &[f64; N], correlation: Option<&[[f64; N]; N]>) -> Result<Propagated<f64, N>, UncertainError>` | the low-level form: correlated inputs, and the gradient. |
| `name_budget(settings: &Settings, inputs: Measured<f64>...) -> Result<Budget<f64>, UncertainError>` | only for an estimate from a calibration (section 4). |

A function that uses no setting (pure geometry or pure mathematics) has no `_with` form, and its other forms take no
`settings` argument.

A function that takes a calibration set as an argument and uses no other setting has no `_with` form; in its other
forms a reference to the set takes the place of `settings` (`spec/settings.md` section 5). A function whose result
is not a real number (a class, a flag) has the forms `name` and `name_with` only. A function with a slice of inputs
whose length is not known at compile time has no `_propagate` form; its task text says which forms it has.

Batch forms (`name_batch`: one slice for each input, results into a slice of the caller) are written by the batch
tasks, see `PLAN.md` section "Batch calls and SIMD". Write each plain function so that a batch kernel can use it: no
hidden state, no allocation, and the same operations in the same order for each input.

A function that returns log10 of a quantity has `log_` before the word of the quantity in its name (for example
`log_cycles`), and its documentation says "log10". An input is linear unless the name of the argument starts
with `log_`.

## 3. Rules

- The value of an uncertain result has the same bits as the plain result with the same settings.
- Output variance = sum over i and j of g[i] g[j] u[i] u[j] r[i][j] (g partial derivatives, u standard deviations,
  r correlation matrix, identity when none is given), plus, for each field of the settings and each coefficient of a
  calibration set that the function uses, (partial derivative times its standard deviation) squared. The settings are
  independent of the inputs and of each other.
- `gradient` holds the full partial derivative of every input, also of an exact input. It has no entry for a setting.
- A standard deviation of 0 is an exact number. All inputs and all used settings exact gives `std_dev` 0.
- The derivatives are exact formulas, not finite differences. A result of an iteration or a root search uses the
  implicit derivative of the solved equation.
- `near_limit`: the nominal value of an input plus or minus 2 standard deviations leaves its range. Return the full
  result with a warning that names the input. A nominal value outside the range is an error, as in the plain call.
- `outside_calibration`: an input is outside the range where the calibration set was fitted (its fields `valid_min`
  and `valid_max`). Return the full result with this warning. It is never an error and never silent. The plain call
  has no place for a warning: its documentation names the `_u` form for the check.
- A place where the formula changes (a seam) within 2 standard deviations of the nominal point: when the step of the
  value across it is at most 1 % of the standard deviation, use the side with the larger standard deviation and give
  `near_limit`; when the step is larger, that output is `Unavailable` with the reason. Never give a wrong standard
  deviation.
- A point with no finite single derivative (a square root at 0): the output is `Unavailable` when an input with
  `std_dev` above 0 needs that derivative. Never return an infinite or NaN standard deviation or gradient.
- A correlation matrix that is not symmetric, has a diagonal other than 1 or is not positive semidefinite is refused.

## 4. Estimates from a calibration: the budget

An estimate from a fitted relation (a size factor, a resistance from a field test) has three
sources of uncertainty:

1. the inputs of the caller (`from_inputs`);
2. the coefficients of the calibration set and the other settings (`from_settings`);
3. the intrinsic scatter of the relation, the field `scatter` of the calibration set (`scatter`).

`name_u` and `name_propagate` give the combination of 1 and 2. `name_budget` gives the three parts and the total. A
task names the functions that have a `_budget` form.

The field `scatter` of a calibration set is in dex of the fitted quantity. For a result in log10 the scatter part of
the budget is `scatter`. For a linear result it is ln(10) times the result times `scatter` (first order). A set with
`scatter` 0 (the source gives none) has a scatter part of 0, and the documentation of the function says that the
budget then has no scatter term.

Results of relations that are fitted in log10 are returned in log10, with the standard deviation in dex. The helpers
`linear_from_log10(value_dex: Measured<f64>) -> (f64, f64, f64)` (value, lower bound, upper bound at one standard
deviation) and `log10_from_linear` change the form.

## 5. Tests

- Reference derivatives come from a generator in `tools/oracle/` (mpmath, 50 digits) that is written from the formula
  in `spec/`, not from the Rust derivative. Relative tolerance 1e-9 unless the specification of the function states
  and explains another one.
- For each task, a fixed-seed Monte Carlo test of 3 functions through the plain call, one of them with correlated
  inputs.
- One test for each warning and each `Unavailable` case.
