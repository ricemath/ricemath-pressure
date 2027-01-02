<!-- user-page -->
# Math::RiceMath::Pressure

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Pressure vessel and piping formulas for Perl: thin and thick cylinders, spheres, heads, covers, external
pressure, limits and pipes. The package calls the C library of `ricemath-pressure` with `FFI::Platypus`.
All units are SI (Pa, m, N, K). Angles are in radians.

## Install

Install the Perl package with `cpanm Math::RiceMath::Pressure` (Perl 5.20 or later).
It uses `FFI::Platypus` 2.00 or later and `FFI::CheckLib`.

Get the C library by building the source of
[ricemath-pressure](https://github.com/ricemath/ricemath-pressure):
`cargo build --locked --release -p ricemath-pressure-capi`.
Set `RICEMATH_PRESSURE_LIB` to the full path of the resulting library file:
`libricemath_pressure_capi.so` on Linux, `libricemath_pressure_capi.dylib` on macOS,
or `ricemath_pressure_capi.dll` on Windows. Alternatively install it in a system library folder.

The loader checks `RICEMATH_PRESSURE_LIB` first (also accepting the older
`RICEMATH_PRESSURE_LIB_DIR` folder), then optional `Alien::RiceMath`, system folders
through `FFI::CheckLib`, and `target/release/` and `target/debug/` in a source checkout.
`Alien::RiceMath` is optional; it is never installed as a required dependency.

To install from source, run `perl Makefile.PL`, `make`, `make test` and `make install`
in `perl/`. The CPAN archive includes generated wrappers and its own tests.
Tests of repository reference data skip with a reason in a standalone archive.

## Example

```perl
use strict;
use warnings;
use Math::RiceMath::Pressure qw(cylinder_thickness_hoop);

my $t = cylinder_thickness_hoop( 2e6, 0.5, 138e6, 0.85 );
printf "wall thickness: %.6f m\n", $t;

my $u = cylinder_thickness_hoop( 2e6, 0.5, 138e6, 0.85, { std_dev => [ 5e4, 0.001, 2e6, 0.02 ] } );
printf "with uncertainty: %.6f m, std_dev %.6f m\n", $u->{value}, $u->{std_dev};

my $failed = eval { cylinder_thickness_hoop( 2e6, -0.5, 138e6, 0.85 ); 1 } ? undef : $@;
printf "error: kind=%s argument=%s\n", $failed->kind, $failed->argument;
```

Output:

```text
wall thickness: 0.008599 m
with uncertainty: 0.008599 m, std_dev 0.000324 m
error: kind=OutOfRange argument=r
```

## How to call a function

Give the numbers in the order of the list below. A shape, end condition or other choice is a name
(`'cylinder'`, `'closed'`) or its number. Import the names you need, or use `:all`. The last argument can be a
hash of options: `std_dev`, `correlation` and `settings`.

A function with one result gives a number. A function with several results gives a hash reference with
one key for each result.

## How to read an error

A wrong call stops with an exception object of the class `Math::RiceMath::Pressure::Error`. It has the
methods `kind`, `argument` (the name of the input at fault), `reason`, `line` and `path` (for config text and
files). The object prints as one line. Common kinds: `OutOfRange` (a number is outside its range),
`NotFinite` (not a number, or infinite), `BadSetting`, `BadStdDev`, `BadCorrelation`, `BadArgument`
(wrong count of arguments or an unknown option) and, for config text, `UnknownKey`, `UnknownSet`,
`BadNumber`, `NegativeStdDev`, `BadSyntax`, `DuplicateKey`.

## How to give an uncertainty

Add the option `std_dev`: an array reference with one standard deviation for each number input, in the same
order (0 means the input is exact). The result is a hash reference with `value`, `std_dev` and `warning`
(`undef`, or a hash with `kind` and `input`). A function with several results gives one such hash for each
result. The option `correlation` is a square matrix (an array of array references) of the number inputs;
without it the inputs are independent. The rules are in `spec/uncertainty.md`. Each function below with
"With `std_dev`: yes" accepts the option.

## Settings

A function that uses a constant of a paper takes the option `settings`, a `Math::RiceMath::Pressure::Settings`
object. No function of this version reads a setting, but the object is checked and kept. The same C library
parses the text, so the cases are the same as in the other languages.

```perl
use Math::RiceMath::Pressure::Settings;
my $s = Math::RiceMath::Pressure::Settings->new;           # the defaults
$s->apply_yaml("pressure:\n  constants.speed_of_light: 3e8\n");
my $f = Math::RiceMath::Pressure::Settings->from_file('settings.yml');
my $e = Math::RiceMath::Pressure::Settings->from_env;      # variables RICEMATH_PRESSURE_*
$s->set( 'constants.speed_of_light', [ 3e8, 5 ] );         # value and standard deviation
Math::RiceMath::Pressure::set_default_settings($s);        # the default object
print $s->yaml;                                            # write as YAML
print $s->describe;                                        # value, unit, citation and source of each key
```

Other calls: `get($key)` (a hash with `value` and `std_dev`), `set($key, 'codata2022')` (a named set),
`set($key, { num => 1, den => 3 })` (an exact fraction), `apply_env_text`, `apply_file`, `copy`,
`fingerprint`, `validate`, and `describe( as_hash => 1 )`.

## Functions

<!-- functions:begin -->

### `thin_wall_membrane_stresses`

Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m.

- Inputs: p, r, t, shape (cylinder/sphere), ends (open/closed/plane_strain).
- Units: p Pa; r, t m; stresses Pa.
- Valid range: r > 0, t > 0; cylinder with plane strain is refused.
- Result: a hash with the keys hoop, axial, radial.
- With `std_dev`: yes.

### `thin_wall_required_thickness`

Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa.

- Inputs: p, r, sigma_allow, joint_efficiency, shape (cylinder/sphere).
- Units: p, s Pa; r, t m.
- Valid range: p >= 0, r > 0, s > 0, 0 < eff <= 1.
- Result: one number.
- With `std_dev`: yes.

### `lame_radial_stress`

Lame radial stress in Pa at radius `r` in m.

- Inputs: p_i, p_o, r_i, r_o, r.
- Units: p Pa; radii m; result Pa.
- Valid range: 0 < r_i < r_o, r_i <= r <= r_o.
- Result: one number.
- With `std_dev`: yes.

### `lame_hoop_stress`

Lame hoop stress in Pa at radius `r` in m.

- Inputs: p_i, p_o, r_i, r_o, r.
- Units: p Pa; radii m; result Pa.
- Valid range: 0 < r_i < r_o, r_i <= r <= r_o.
- Result: one number.
- With `std_dev`: yes.

### `thick_cylinder_axial_stress`

Axial stress of a thick cylinder in Pa.

- Inputs: p_i, p_o, r_i, r_o, nu, ends (open/closed/plane_strain).
- Units: p Pa; radii m; result Pa.
- Valid range: 0 < r_i < r_o; nu in [-1, 1/2].
- Result: one number.
- With `std_dev`: yes.

### `lame_radial_displacement`

Radial movement in m at radius `r`; `e_modulus` in Pa.

- Inputs: p_i, p_o, r_i, r_o, r, e_modulus, nu, ends (open/closed/plane_strain).
- Units: p, E Pa; radii m; u m.
- Valid range: 0 < r_i < r_o, r_i <= r <= r_o, E > 0, nu in [-1, 1/2].
- Result: one number.
- With `std_dev`: yes.

### `thick_cylinder_bore_check`

Stresses at the bore of a thick cylinder; `sy` in Pa.

- Inputs: p_i, p_o, r_i, r_o, nu, sy, ends (open/closed/plane_strain).
- Units: p, Sy Pa; radii m; stresses Pa; n no unit.
- Valid range: 0 < r_i < r_o; nu in [-1, 1/2]; Sy > 0.
- Result: a hash with the keys radial, hoop, axial, von_mises, tresca, safety_factor.
- With `std_dev`: yes.

### `thick_sphere_stresses`

Stresses of a thick sphere at radius `r` in m.

- Inputs: p_i, p_o, r_i, r_o, r.
- Units: p Pa; radii m; result Pa.
- Valid range: 0 < r_i < r_o, r_i <= r <= r_o.
- Result: a hash with the keys radial, hoop.
- With `std_dev`: yes.

### `compound_cylinder_interface_pressure`

Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m.

- Inputs: delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer.
- Units: delta, radii m; E, p Pa.
- Valid range: delta >= 0, 0 < r_i < r_c < r_o, E > 0, nu in [-1, 1/2].
- Result: one number.
- With `std_dev`: yes.

### `compound_cylinder_stresses`

Stresses of a compound cylinder at radius `r` in m.

- Inputs: delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r.
- Units: delta, radii m; E, p, stresses Pa.
- Valid range: as the interface pressure; r_i <= r <= r_o.
- Result: a hash with the keys radial, hoop.
- With `std_dev`: yes.

### `cylinder_thickness_hoop`

Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`.

- Inputs: p, r, s, e.
- Units: p, s Pa; r, t m.
- Valid range: 0 <= p < s e, r > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `cylinder_pressure_hoop`

Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit.

- Inputs: t, r, s, e.
- Units: t, r m; s, P Pa.
- Valid range: t >= 0, r > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `cylinder_thickness_axial`

Wall thickness in m of a closed-end cylinder for the axial stress limit.

- Inputs: p, r, s, e.
- Units: p, s Pa; r, t m.
- Valid range: p >= 0, r > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `cylinder_pressure_axial`

Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit.

- Inputs: t, r, s, e.
- Units: t, r m; s, P Pa.
- Valid range: t >= 0, r > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `sphere_thickness`

Wall thickness in m of a sphere.

- Inputs: p, r, s, e.
- Units: p, s Pa; r, t m.
- Valid range: 0 <= p < 2 s e, r > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `sphere_pressure`

Pressure in Pa of a sphere wall `t` in m.

- Inputs: t, r, s, e.
- Units: t, r m; s, P Pa.
- Valid range: t >= 0, r > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `ellipsoidal_head_stresses`

Membrane stresses of an ellipsoidal head; `a` and `b` in m.

- Inputs: p, a, b, t.
- Units: p Pa; a, b, t m; result Pa.
- Valid range: p >= 0, a, b, t > 0.
- Result: a hash with the keys crown, equator_meridian, equator_hoop.
- With `std_dev`: yes.

### `ellipsoidal_head_thickness`

Thickness in m of an ellipsoidal head.

- Inputs: p, a, b, s, e.
- Units: p, s Pa; a, b, t m.
- Valid range: p >= 0, a, b > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `ellipsoidal_head_pressure`

Pressure in Pa of an ellipsoidal head of wall `t` in m.

- Inputs: t, a, b, s, e.
- Units: t, a, b m; s, P Pa.
- Valid range: t >= 0, a, b > 0, s > 0, 0 < e <= 1.
- Result: one number.
- With `std_dev`: yes.

### `conical_shell_stresses`

Stresses of a cone; `alpha` in rad.

- Inputs: p, r, t, alpha.
- Units: p Pa; r, t m; alpha rad.
- Valid range: p >= 0, r, t > 0, 0 <= alpha < pi/2.
- Result: a hash with the keys hoop, meridian.
- With `std_dev`: yes.

### `conical_shell_thickness`

Thickness in m of a cone; `alpha` in rad.

- Inputs: p, r, s, e, alpha.
- Units: p, s Pa; r, t m; alpha rad.
- Valid range: p >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
- Result: one number.
- With `std_dev`: yes.

### `conical_shell_pressure`

Pressure in Pa of a cone of wall `t` in m; `alpha` in rad.

- Inputs: t, r, s, e, alpha.
- Units: t, r m; s, P Pa; alpha rad.
- Valid range: t >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
- Result: one number.
- With `std_dev`: yes.

### `flat_circular_cover_thickness`

Thickness in m of a flat circular cover.

- Inputs: p, a, s, e, nu, edge (clamped/free_turning).
- Units: p, s Pa; a, t m.
- Valid range: p > 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
- Result: one number.
- With `std_dev`: yes.

### `flat_circular_cover_pressure`

Pressure in Pa of a flat circular cover of wall `t` in m.

- Inputs: t, a, s, e, nu, edge (clamped/free_turning).
- Units: t, a m; s, P Pa.
- Valid range: t >= 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
- Result: one number.
- With `std_dev`: yes.

### `opening_area_balance`

Area balance of an opening in m^2.

- Inputs: d, t_r, t, width, t_n, t_rn, height, extra.
- Units: lengths m; areas m^2.
- Valid range: d, t > 0, width > d, other arguments >= 0.
- Result: a hash with the keys removed, shell, nozzle, extra, spare, difference.
- With `std_dev`: yes.

### `flange_bolt_loads`

Flange bolt loads in N and the bolt area in m^2.

- Inputs: g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress.
- Units: g, b m; stresses, p Pa; loads N; area m^2.
- Valid range: g, b, bolt_stress > 0, others >= 0.
- Result: a hash with the keys operating, seating, governing, bolt_area.
- With `std_dev`: yes.

### `external_collapse_long`

Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m.

- Inputs: e, nu, t, d.
- Units: E Pa; t, D m (D to the neutral axis); result Pa.
- Valid range: e>0, -1<=nu<=0.5, 0<t<d.
- Result: one number.
- With `std_dev`: yes.

### `external_collapse_finite`

Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m.

- Inputs: e, nu, t, d, length.
- Units: E Pa; t, D, L m; result Pa.
- Valid range: as the long-tube formula, L/D > 0.45 sqrt(t/D).
- Result: one number.
- With `std_dev`: yes.

### `external_collapse`

The larger of the two collapse pressures in Pa, and the formula that governs.

- Inputs: e, nu, t, d, length.
- Units: E Pa; lengths m; result Pa and CollapseMode.
- Valid range: as the finite-length formula; a short tube gives the long-tube value.
- Result: a hash with the keys pressure, governing.
- With `std_dev`: no.

### `external_strain_factor`

Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m.

- Inputs: nu, d, t, length.
- Units: lengths m; result has no unit.
- Valid range: 0<t<d, length>0.
- Result: one number.
- With `std_dev`: yes.

### `largest_unsupported_length`

Longest unsupported length in m for the external pressure `p` in Pa and a design factor.

- Inputs: p, e, nu, t, d, design_factor.
- Units: p, E Pa; lengths m; result m or AnyLength.
- Valid range: p>0, design_factor>0.
- Result: a hash with the keys kind, length.
- With `std_dev`: no.

### `autofrettage_pressure`

Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa.

- Inputs: r_i, r_o, c, sy, criterion (tresca/von_mises_closed_ends).
- Units: radii m; Sy, p Pa.
- Valid range: 0<r_i<r_o, r_i<=c<=r_o, sy>0.
- Result: one number.
- With `std_dev`: yes.

### `autofrettage_residual_stresses`

Residual stresses in Pa at radius `r` in m after autofrettage.

- Inputs: r_i, r_o, c, sy, criterion (tresca/von_mises_closed_ends), r.
- Units: radii m; stresses Pa.
- Valid range: as autofrettage_pressure, r_i<=r<=r_o.
- Result: a hash with the keys radial, hoop, bore_reyields.
- With `std_dev`: yes.

### `full_yield_pressure`

Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa.

- Inputs: r_i, r_o, sy, criterion (tresca/von_mises_closed_ends).
- Units: radii m; Sy, p Pa.
- Valid range: 0<r_i<r_o, sy>0.
- Result: one number.
- With `std_dev`: yes.

### `thick_cylinder_thermal_stress`

Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m.

- Inputs: e, alpha, nu, r_i, r_o, dt, r.
- Units: E Pa; alpha 1/K; dT K; radii m; stresses Pa.
- Valid range: 0<r_i<r_o, r_i<=r<=r_o, e>0, alpha>0, -1<=nu<=0.5.
- Result: a hash with the keys radial, hoop, axial.
- With `std_dev`: yes.

### `pipe_pressure_thickness`

Pipe wall in m for `p` and `s` in Pa and `d_o` in m.

- Inputs: p, d_o, s.
- Units: p, s Pa; d_o, t m.
- Valid range: 0 <= p < s, d_o > 0, s > 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_pressure_thickness_simple`

Pipe wall in m, `p d_o / (2 s)`.

- Inputs: p, d_o, s.
- Units: p, s Pa; d_o, t m.
- Valid range: p >= 0, d_o > 0, s > 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_pressure_from_thickness`

Pressure in Pa of a pipe wall `t` in m.

- Inputs: t, d_o, s.
- Units: p, s Pa; d_o, t m.
- Valid range: 0 <= t < d_o / 2, d_o > 0, s > 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_thickness_with_allowances`

Wall plus allowances in m.

- Inputs: t, c.
- Units: m.
- Valid range: t >= 0, c >= 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_order_thickness`

Thickness in m to order for a mill tolerance `tol` (a fraction).

- Inputs: t_m, tol.
- Units: m; tol no unit.
- Valid range: t_m >= 0, 0 <= tol < 1.
- Result: one number.
- With `std_dev`: yes.

### `pipe_bending_stress`

Bending stress in Pa from moments in N m and section modulus `z` in m^3.

- Inputs: m_in, m_out, i_in, i_out, z.
- Units: moments N m; z m^3; stress Pa.
- Valid range: moments finite, factors >= 0, z > 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_torsion_stress`

Torsion stress in Pa: `m_t` in N m, `z` in m^3.

- Inputs: m_t, z.
- Units: N m; m^3; Pa.
- Valid range: m_t finite, z > 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_displacement_stress`

Displacement stress range in Pa.

- Inputs: s_a, s_b, s_t.
- Units: Pa.
- Valid range: s_b >= 0, others finite.
- Result: one number.
- With `std_dev`: yes.

### `pipe_sustained_stress`

Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3.

- Inputs: p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z.
- Units: p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3.
- Valid range: p >= 0, d > 2 t > 0, area > 0, z > 0, factors >= 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_sustained_check`

Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa).

- Inputs: s_l, s_h.
- Units: Pa; ratio no unit.
- Valid range: s_l >= 0, s_h > 0.
- Result: a hash with the keys ratio, margin.
- With `std_dev`: yes.

### `saddle_bending_moments`

Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m.

- Inputs: q, l, r, h, a.
- Units: q N; lengths m; moments N m.
- Valid range: q >= 0, l > 0, r, h >= 0, 0 <= a <= l / 2.
- Result: a hash with the keys midspan, saddle.
- With `std_dev`: yes.

### `saddle_longitudinal_stress`

Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit.

- Inputs: m, r, t, k1.
- Units: N m; m; Pa.
- Valid range: m finite, r, t, k1 > 0.
- Result: one number.
- With `std_dev`: yes.

### `saddle_shear_stress`

Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m.

- Inputs: v, r, t.
- Units: N; m; Pa.
- Valid range: v finite, r, t > 0.
- Result: one number.
- With `std_dev`: yes.

### `pipe_pressure_thickness_batch`

- Inputs: p, d_o, s, each an array reference of the same length.
- Units and range: as `pipe_pressure_thickness` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `pipe_pressure_thickness_simple_batch`

- Inputs: p, d_o, s, each an array reference of the same length.
- Units and range: as `pipe_pressure_thickness_simple` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `pipe_bending_stress_batch`

- Inputs: m_in, m_out, i_in, i_out, z, each an array reference of the same length.
- Units and range: as `pipe_bending_stress` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `pipe_displacement_stress_batch`

- Inputs: s_a, s_b, s_t, each an array reference of the same length.
- Units and range: as `pipe_displacement_stress` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `saddle_shear_stress_batch`

- Inputs: v, r, t, each an array reference of the same length.
- Units and range: as `saddle_shear_stress` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `saddle_longitudinal_stress_batch`

- Inputs: m, r, t, k1, each an array reference of the same length.
- Units and range: as `saddle_longitudinal_stress` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `cylinder_thickness_hoop_batch`

- Inputs: p, r, s, e, each an array reference of the same length.
- Units and range: as `cylinder_thickness_hoop` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `cylinder_pressure_hoop_batch`

- Inputs: t, r, s, e, each an array reference of the same length.
- Units and range: as `cylinder_pressure_hoop` above.
- Result: an array reference of numbers, in input order; empty arrays give an empty array.
- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.
- Options: none; inputs are plain numbers.

### `settings_info_count`

`settings_info_count()` gives the number of metadata entries in the C library.

### `settings_info`

`settings_info($index, $field)` gives one metadata field as text. The index is zero based.
The field is `key`, `unit`, `citation`, `locator` or `text`, or its C integer value.
An invalid index or field raises a Pressure::Error. These entries describe settings fields, not individual constants.
<!-- functions:end -->

## Release notes

- 0.1.0: first version. All formulas of the C library, uncertain forms with `std_dev` and `correlation`,
  settings (file, environment, YAML, describe) and exception objects.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
