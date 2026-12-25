# External pressure, yield and burst (Rust): expansion note

This is a calculation aid. It does not show that a vessel meets a code.

## Signatures

`src/external.rs`:
- `external_collapse_long(e, nu, t, d)`, `external_collapse_finite(e, nu, t, d, length)`: plain, `_u`, `_propagate`.
- `external_collapse(e, nu, t, d, length) -> ExternalCollapse { pressure, governing: CollapseMode }`: plain only (the result names a formula).
- `external_strain_factor(nu, d, t, length)`: plain, `_u`, `_propagate`. The task text names `(d_o, t, length)`; the result needs `nu` (E cancels), so `nu` is the first argument. `d` is the diameter to the neutral axis, as in the formulas.

`src/limit.rs`:
- `largest_unsupported_length(p, e, nu, t, d, design_factor) -> LengthLimit { AnyLength, Length(m) }`: plain only (the result is an outcome).
- `autofrettage_pressure(r_i, r_o, c, sy, criterion)`, `full_yield_pressure(r_i, r_o, sy, criterion)`: plain, `_u`, `_propagate`. `Criterion` is `Tresca` or `VonMisesClosedEnds`.
- `autofrettage_residual_stresses(r_i, r_o, c, sy, criterion, r) -> AutofrettageResidual { radial, hoop, bore_reyields }`, with `_u` and `_propagate` for the radial and hoop stress.
- `thick_cylinder_thermal_stress(e, alpha, nu, r_i, r_o, dt, r) -> ThermalStresses { radial, hoop, axial }`, with `_u` and `_propagate`.

No function uses a setting, so there are no `_with` forms and no change to `spec/settings.tsv` or `spec/calibrations/shipped.tsv`. No batch function is written. All derivatives are exact (forward-mode derivative of the formula, not finite differences).

## Reading of the sources

Report 385, page 3 (read on the page image; the text layer is damaged): formula [9] is
`p = 2.42 E (t/D)^(5/2) / ((1 - nu^2)^(3/4) (L/D - 0.45 (t/D)^(1/2)))`; for `nu = 0.3` the report prints formula [10] with 2.60 (the same form: 2.42/0.91^0.75 = 2.60). The report says `D` is the diameter to the neutral axis. Formula [A] is the long-tube value `2 E/(1 - nu^2) (t/D)^3`; both agree with the task text. The coefficients 2.42 and 0.45 are part of the printed form of [9], so they are named constants of the function and not settings (the task text names no setting).

The values of the task text hold: formula a gives 439560.43956 Pa and formula b with `L = 1 m` gives 5439524.60811 Pa (E = 200 GPa, nu = 0.3, D = 1 m, t = 10 mm).

## Derivations (all marked derived)

- Strain factor: `eps = p D/(2 t E)` with `p` the larger of a and b; E cancels. It is not a value of any code chart.
- Inverse of b: `L = D (2.42 E (t/D)^2.5/((1 - nu^2)^0.75 q) + 0.45 sqrt(t/D))`, `q = p f`. When `a >= q` the result is `AnyLength`, because the collapse pressure is the larger of a and b.
- Autofrettage: with `Y = 2 k Sy` the plastic zone `r_i <= r <= c` has `s_t - s_r = Y` and `s_r = -p + Y ln(r/r_i)`. The elastic zone is a Lame cylinder with the interface pressure `q = Y (1 - c^2/r_o^2)/2` and yield at `r = c`, so `p = q + Y ln(c/r_i) = k Sy (1 - c^2/r_o^2 + 2 ln(c/r_i))`. For von Mises, `k = 1/sqrt(3)` is the case of a wall that does not get longer (closed ends, or plane strain without a change of volume); with open ends the first yield is at `1.0104 Sy` for `r_o/r_i = 2` (the brief called `1/sqrt(3)` the open-end case; the derivation gives the closed-end case).
- Residual stress: the stress of the elastic-plastic state minus the Lame unload with the same pressure. The residual radial stress is 0 at both faces and the force of the residual hoop stress over the wall is 0 (checked in the tests). The bore yields again in compression when `p > 2 k Sy (1 - r_i^2/r_o^2)`; the flag `bore_reyields` says so, and the result is not valid then (the plastic reversal is not modelled). The axial residual stress is not given.
- Full yield: `c = r_o` gives `2 k Sy ln(r_o/r_i)`.
- Thermal stress: the formulas of the task text for steady heat flow, a long cylinder with free ends; the tests check `s_r = 0` at both faces, `s_t + s_r = s_z` and zero axial force.

## Measured accuracy

The fixtures (`tests/data/external.tsv`, written by `tools/oracle/external.py`, 50 digits) agree with values and gradients to a relative 1e-9 or better. One fixed-seed Monte Carlo test for each module agrees with the propagated standard deviation within 3 percent (20000 samples).

## Left out (gaps)

- A burst-pressure formula for a real metal: no public source was read. `full_yield_pressure` is the ideal plastic limit and its documentation says it is not a burst pressure.
- The second finite-length form with a knockdown factor of NASA SP-8007 (lateral and hydrostatic pressure): not read with certainty in this run, so no function was written. Only the report 385 form is built.
- Two readings of the long-tube value are possible: the report defines `D` as the diameter to the neutral axis; a caller with an outer diameter gets a slightly different number. The argument is named `d` and documented as the mid-wall diameter.
- The residual-stress derivatives have a corner at `r = c` (the value is continuous). This seam is documented in the function; no `near_limit` warning is given there.
- No `_budget` form (no calibration set is used).
