# Piping and saddle supports (module `piping`)

No setting, no calibration set and no source document is used. Each formula is derived from mechanics
(Lame solution, stress state, statics of a beam, thin tube theory). No code of another library was read.
Each function has the plain, `_u` and `_propagate` forms and no `_with` form (it uses no setting).

## Signatures (SI units)

| Function | Gives |
|---|---|
| `pipe_pressure_thickness(p, d_o, s)` | `d_o/2 (1 - sqrt((s-p)/(s+p)))` |
| `pipe_pressure_thickness_simple(p, d_o, s)` | `p d_o / (2 s)`; relative error about `p/(2 s)` |
| `pipe_pressure_from_thickness(t, d_o, s)` | the inverse |
| `pipe_thickness_with_allowances(t, c)` | `t + c` |
| `pipe_order_thickness(t_m, tol)` | `t_m / (1 - tol)` |
| `pipe_bending_stress(m_in, m_out, i_in, i_out, z)` | `sqrt((i_in m_in)^2 + (i_out m_out)^2) / z` |
| `pipe_torsion_stress(m_t, z)` | `M_t / (2 Z)` |
| `pipe_displacement_stress(s_a, s_b, s_t)` | `sqrt((abs(s_a) + s_b)^2 + 4 s_t^2)` |
| `pipe_sustained_stress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)` | axial stress `(F_a + P pi d_i^2/4)/A`, `d_i = d - 2 t`, then the form of `pipe_displacement_stress` |
| `pipe_sustained_check(s_l, s_h)` | `SustainedCheck { ratio, margin }` |
| `saddle_bending_moments(q, l, r, h, a)` | `SaddleMoments { midspan, saddle }` |
| `saddle_longitudinal_stress(m, r, t, k1)` | `M / (K1 pi R^2 t)` |
| `saddle_shear_stress(v, r, t)` | `V / (pi R t)` |

## Readings and choices

- The saddle moment at the saddle is written as `Q (-A + (A - A^2/L + (R^2-H^2)/(2L)) / D)` with `D = 1 + 4H/(3L)`.
  It equals the form of the task text `-Q A (1 - (1 - A/L + (R^2-H^2)/(2 A L)) / D)` for `A > 0` and is also
  defined at `A = 0`. Both printed forms were compared by the oracle at the planner point
  (`M2 = 137890.625 N m`, `M1 = -12109.375 N m`).
- "The form of b" in the sustained stress is read as the combination of `pipe_displacement_stress`
  (axial, bending and torsion stress together). Another reading (a sum of the axial and bending stress without
  torsion) is not built.
- `pipe_displacement_stress` and `pipe_sustained_stress` have no finite single derivative at `s_a = 0` (absolute
  value) or at a zero square root: their `_u` form is `Unavailable` there when an input has a standard deviation.
- `saddle_bending_moments` needs `0 <= a <= l/2`. The `near_limit` check uses the static range of each input
  (for example `p >= 0`); the physical upper limit `p < s` is checked by the plain call only.

## Derivation status

- Wall thickness: the oracle solves the Lame hoop stress at the bore (`p (b^2+a^2)/(b^2-a^2) = s`) and checks it.
- Moments: the oracle checks the beam with two overhangs (`H = 0`, `R = 0`; even load `2Q/L`) by statics.
  The head terms (`4H/(3L)` for the loaded length and `(R^2-H^2)` for the weight and the liquid pressure on the heads)
  are taken from the equations of the task text; the oracle shares no code with the crate, but a full independent
  derivation of the head terms is **not** done here. It stays open.

## Measured accuracy

All values and all derivatives agree with the oracle (mpmath, 50 digits) to a relative 1e-9
(`tests/piping.rs`, fixtures `tests/data/piping.tsv`). One Monte Carlo test (fixed seed, 40 000 draws) for the pipe
wall, the saddle moments and the sustained stress (with correlated moments) agrees with the propagated standard
deviation within 3 %.

## Left out (gaps, no function)

- The factors of the known two-saddle method for a shell without stiffeners and the stress at the saddle horn:
  no public source was read.
- The equation of the paid piping code with its Y factor, and tables of stress intensification factors.
- A flexibility analysis of a piping system.
