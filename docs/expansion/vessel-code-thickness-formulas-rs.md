# Thickness formulas (Rust): expansion note

The module is `thickness` (the older name `vessel_code` in PLAN.md is corrected). This is a calculation aid. It does not show that a vessel meets a code.

## Signatures

All functions are in `src/thickness.rs`. Each has the plain call, `name_u` and `name_propagate`; no setting is used, so there is no `_with` form. No batch function is written. `s` and `e` are arguments with no default.

- `cylinder_thickness_hoop(p, r, s, e)`, `cylinder_pressure_hoop(t, r, s, e)`
- `cylinder_thickness_axial(p, r, s, e)`, `cylinder_pressure_axial(t, r, s, e)`
- `sphere_thickness(p, r, s, e)`, `sphere_pressure(t, r, s, e)`
- `ellipsoidal_head_stresses(p, a, b, t) -> EllipsoidalHeadStresses`, `ellipsoidal_head_thickness(p, a, b, s, e)`, `ellipsoidal_head_pressure(t, a, b, s, e)`
- `conical_shell_stresses(p, r, t, alpha) -> ConicalShellStresses`, `conical_shell_thickness(p, r, s, e, alpha)`, `conical_shell_pressure(t, r, s, e, alpha)`
- `flat_circular_cover_thickness(p, a, s, e, nu, edge)`, `flat_circular_cover_pressure(t, a, s, e, nu, edge)`, type `CoverEdge`
- `opening_area_balance(d, t_r, t, width, t_n, t_rn, height, extra) -> OpeningBalance`
- `flange_bolt_loads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress) -> FlangeBoltLoads` (the bolt area for a stress is the field `bolt_area`, so no separate function)

## Derivations (no source document; all marked (derived))

- Hoop: Lame hoop stress at the bore of a cylinder with inner pressure `P` is `P (b^2 + a^2) / (b^2 - a^2)`; setting it to `S E` gives `b^2 = a^2 (S E + P) / (S E - P)`. The digits-safe form is `sqrt(u) - 1 = (u - 1) / (sqrt(u) + 1)`.
- Axial: closed-end axial stress `P a^2 / (b^2 - a^2) = S E` gives `b^2 = a^2 (1 + P / (S E))`.
- Sphere: bore hoop stress `P (b^3 + 2 a^3) / (2 (b^3 - a^3)) = S E` gives `(b/a)^3 = 2 (S E + P) / (2 S E - P)`; the same for a hemispherical head.
- Ellipsoidal head, cone: membrane theory. The thickness is for a limit `S E` on the largest stress in size; stresses are proportional to `P / t`.
- Flat cover: thin plate theory with the maximum stresses `3 P a^2 / (4 t^2)` (clamped edge) and `3 (3 + nu) P a^2 / (8 t^2)` (free-turning edge). The library `ricemath-plates-shells` has these formulas; no dependency is added.
- Opening and bolts: balance of areas and of forces as in the task text. A negative spare thickness counts as 0 spare area.
- Printed forms: no document was read, so no printed form is compared.

## Accuracy

Values and gradients of every function agree with `tools/oracle/thickness.py` (mpmath, 50 digits) to a relative 1e-9 (`tests/thickness.rs`); each solved size is checked against its stress equation inside the generator. The planner numbers (8.59908266373 mm, 4.24455831973 mm, 4.26278026775 mm) are reproduced. Monte Carlo checks with a fixed seed agree with the propagated standard deviation within 3 %.

## Left out

- Torispherical head: needs a knuckle factor with no public source here. Open; no function.
- `calibrations`, `settings`: none are needed, so `spec/settings.tsv`, `spec/calibrations/shipped.tsv` and `docs/pages/settings.md` are unchanged.
- Bending near the joint of heads and cones, and nozzle loads: not in the module.
- Flat cover with `p = 0` is an error (the derivative of the thickness is not finite).
- Ties: where two stresses or the two bolt loads are equal, a `_u` call with a standard deviation gives `Unavailable`.
