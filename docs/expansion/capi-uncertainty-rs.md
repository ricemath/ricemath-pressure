# C library: calls with uncertainty

## New signatures

`capi/src/calls_u.rs` has one table. Each row writes two exports; `tools/gen_capi.py` writes the header
from the same rows. 46 functions have rows.

* `int32_t rm_pressure_<f>_u(rm_pressure_measured in..., int32_t enum..., out, detail)`.
  A single output goes to `rm_pressure_uncertain *out`. Several outputs go to an array of
  `rm_pressure_field` (the fields in the order of the Rust struct). An enum is at the place it has in the Rust call
  (`autofrettage_residual_stresses_u` has `criterion` before `r`).
* `int32_t rm_pressure_<f>_propagate(values, std_devs, correlation, enum..., out, gradient, detail)`.
  `correlation` is N x N doubles row by row, or NULL. `gradient` has N doubles for a single output, or one
  row of N doubles for each output.

## Rules

* A warning is a field (`warning_kind`, `warning_input`) and never an error.
* An output that is not available has the field status `RM_PRESSURE_ERR_UNAVAILABLE` (value and standard
  deviation 0). The return value stays 0; the detail struct has `kind` 12, the name of the first such field in
  `argument` and the reason in `reason`. A single-output call that is not available returns 12.
* After an error the outputs are unchanged.

## Tests

`capi/tests/replay_u.rs`: the inputs of tests/data/*.tsv with standard deviation 0 and 1e-3 of the
value, with and without a correlation matrix, give the bits of the Rust `_propagate` call; the warning, the
unavailable output, the error statuses and the exact input are one test each; the table is compared with
the `_propagate` functions found in src/.

## Left out

The crate has no `_budget` function (only the `Budget` type), so no export exists. The table test fails when one
is added. No function of these modules gives `OutsideCalibration` (no calibration set is used), so only the
near-limit warning is tested.
