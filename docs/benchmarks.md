# Batch calls and vector kernels (part 1: the batch calls)

Part 1 writes the batch calls with scalar kernels (`src/batch.rs`, `src/batch/kernel.rs`). A kernel loops
over a chunk of at most 64 elements and calls the plain function, so each result has the bits of the plain
function. `batch_kernel()` returns `"scalar"`. No vector kernel and no measurement exist yet: parts 2 to 4
write them. This page does not state a measured gain.

## Candidates of PLAN.md and the chosen functions

PLAN.md names one candidate class: each function that a user calls for a table of loads or sizes, or for a
Monte Carlo sample. Only the plain functions of the form `name` (f64) were taken. No function of the
library uses a setting, so no batch call has a `&Settings` argument and no `_with` form is batched.

| Candidate (module) | Chosen | Left out, and why |
|---|---|---|
| Thin-wall and Lame stresses, shrink fits (`cylinder`) | none | The Lame and shrink-fit forms take an exponent through `libm::pow`, and the results are structs of several fields or need an integer count; a batch of them is not a slice-in, slice-out call. |
| Thickness and pressure (`thickness`) | `cylinder_thickness_hoop`, `cylinder_pressure_hoop` | `cylinder_*_axial`, `sphere_*`: one multiply and one divide each, and the user loop is as short as the batch call, so they were not needed for 4 to 10 functions. `ellipsoidal_head_*`, `flat_circular_cover_*`, `opening_area_balance`, `flange_bolt_loads`: more inputs or a flag argument and few rows in a table. `conical_shell_*`: `cos` and `tan` (see below). |
| External pressure (`external`) | none | `external_collapse*` and `external_strain_factor` use `libm::log` or a branch on the regime; the plain function is a few `libm` calls. |
| Length limit, autofrettage, full yield, thermal stress (`limit`) | none | `autofrettage_*`, `full_yield_pressure` and `thick_cylinder_thermal_stress` return a struct or use `libm::log`-type chains and a root find; not a fixed sequence of simple operations. |
| Pipe wall (`piping`) | `pipe_pressure_thickness`, `pipe_pressure_thickness_simple` | `pipe_pressure_from_thickness` (the inverse, same cost), `pipe_thickness_with_allowances` (one add) and `pipe_order_thickness` (one divide) are too short to need a batch call. |
| Pipe stresses (`piping`) | `pipe_bending_stress`, `pipe_displacement_stress` | `pipe_torsion_stress` (one divide); `pipe_sustained_stress` (eleven inputs, long call); `pipe_sustained_check` (returns a struct). |
| Saddle supports (`piping`) | `saddle_shear_stress`, `saddle_longitudinal_stress` | `saddle_bending_moments` returns a struct of several moments. |

Chosen: 8 functions. Each is a plain `f64` function that returns `Result<f64, Error>`.

## SIMD candidates (for parts 2 and 3)

A chosen function is a candidate when its main work is a fixed sequence of add, subtract, multiply, divide
and square root, or a sum over an array. The scalar function is the definition: a vector kernel keeps the
order of the operations, uses no fused multiply-add, and gives the same bits.

| Function | Main work | SIMD candidate |
|---|---|---|
| `pipe_pressure_thickness` | add, subtract, multiply, divide, one `sqrt` | yes |
| `pipe_pressure_thickness_simple` | multiply, divide | yes |
| `pipe_bending_stress` | multiply, add, one `sqrt`, divide | yes |
| `pipe_displacement_stress` | absolute value, add, multiply, one `sqrt` | yes |
| `saddle_shear_stress` | multiply, divide | yes |
| `saddle_longitudinal_stress` | multiply, divide | yes |
| `cylinder_thickness_hoop` | add, subtract, multiply, divide, one `sqrt` | yes |
| `cylinder_pressure_hoop` | multiply, add, divide | yes |

No chosen function has its main time in `exp`, `log`, `pow`, `sin` or `cos`, so none is excluded. The
functions that call these (`conical_shell_*` with `cos` and `tan`; `external_collapse*` with `log`; the
Lame and shrink-fit forms with `pow`) are not candidates and were not chosen.

The input checks of the plain function (finite, range, error for an invalid element) are branches. A vector
kernel must give the same error index and NaN for an invalid element; parts 2 and 3 can run the check
scalar and the arithmetic in vectors. Whether a vector kernel gives a gain for a function of two to five
operations is open until part 4 measures it; a short formula can be limited by memory reads.
