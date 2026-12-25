# Cylinders under pressure (Rust): expansion note

## Signatures

All functions are in `src/cylinder.rs`. Each has the plain call, `name_u` (inputs `Measured<f64>`) and
`name_propagate(values, std_devs, correlation, ...)`. No setting is used, so there is no `_with` form
(`spec/uncertainty.md` section 2). No batch function is written.

- `thin_wall_membrane_stresses(p, r, t, shape, ends) -> Membrane<f64>` (hoop, axial, radial)
- `thin_wall_required_thickness(p, r, sigma_allow, joint_efficiency, shape) -> f64`
- `lame_radial_stress(p_i, p_o, r_i, r_o, r)`, `lame_hoop_stress(p_i, p_o, r_i, r_o, r) -> f64`
- `thick_cylinder_axial_stress(p_i, p_o, r_i, r_o, nu, ends) -> f64`
- `lame_radial_displacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends) -> f64`
- `thick_cylinder_bore_check(p_i, p_o, r_i, r_o, nu, sy, ends) -> BoreCheck<f64>`
- `thick_sphere_stresses(p_i, p_o, r_i, r_o, r) -> ThickSphere<f64>`
- `compound_cylinder_interface_pressure(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer) -> f64`
- `compound_cylinder_stresses(delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r) -> CompoundStresses<f64>`
- Types: `Shape`, `EndCondition`, `PropagatedSet<S, N, M>` (outputs and one gradient row for each output).

## Derivations (no source document; all marked (derived))

- Lame: with `s_r = A - B/r^2`, equilibrium `d s_r/dr + (s_r - s_t)/r = 0` gives `s_t = A + B/r^2`; the boundary
  conditions `s_r(r_i) = -p_i`, `s_r(r_o) = -p_o` fix `A` and `B`. Sphere: `s_r = A - B/r^3`, equilibrium
  `d s_r/dr + 2 (s_r - s_t)/r = 0`, so `s_t = A + B/(2 r^3)`.
- Axial stress: axial force balance for closed ends; 0 for open ends; `e_z = 0` for plane strain gives
  `s_z = nu (s_r + s_t)`, and `s_r + s_t = 2A` at every radius.
- Displacement: `u = r e_t` with `e_t = (s_t - nu (s_r + s_z)) / E`.
- Shrink fit: the inner part has the external pressure `p_c`, the outer part the internal pressure `p_c`; with
  open ends `delta = u_outer(r_c) - u_inner(r_c)` is linear in `p_c`. The fit stresses are the Lame stresses
  of the two parts; for one material the stress of `p_i` and `p_o` is that of the whole cylinder, and the two add.
- Membrane: force balance of a thin ring (`p r / t`), of the end cap (`p r / (2 t)`) and of a sphere half.

Printed forms that differ: none were read.

## Measured accuracy

- All values and all derivatives agree with the 50-digit oracle (`tools/oracle/cylinder.py`, 168 outputs in
  `tests/data/cylinder.tsv`) to a relative 1e-9 (a value or a derivative that is 0 in the equations is allowed
  rounding noise of the other terms). In the tests the plain value and the `_propagate` value have equal bits.
- Bore of `r_i` 50 mm, `r_o` 100 mm, `p_i` 50 MPa, closed ends: radial -50 MPa, hoop 83.3333 MPa, axial
  16.6667 MPa, von Mises 115.470 MPa.
- A wall `r_o - r_i = 1e-9 m` on `r = 1 m` keeps 12 digits.
- Thin against thick: thick/thin hoop at the mean radius is `1 - e - e^2/2 + e^4/2`, `e = t / (2 r)` (tested to 1e-12).
  For `t/r = 0.001` the two agree to 0.05 percent.
- Monte Carlo (fixed seed, 40000 samples): standard deviation of the hoop stress with correlated pressures, of the
  interface pressure and of the bore von Mises stress agree with the propagated value to 3 percent.

## Left out, with the reason

- `optimum_interface`: not asked.
- `thin_wall_membrane_stresses` for a cylinder with plane strain: refused (the membrane formula has no `nu`).
- Compound cylinders with closed ends or with two materials under `p_i` or `p_o`: the task text asks for one material
  with a pressure; the function refuses two materials with a pressure.
- `compound_cylinder_stresses` does not check that the contact is kept under load (total contact pressure above 0).
- Thick sphere: no displacement or bore-check form (not asked).
- No calibration set and no setting: none are needed for these formulas.
