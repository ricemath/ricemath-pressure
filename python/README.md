<!-- user-page -->
# pyrmathpressure

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Pressure vessel and piping formulas for Python: thin and thick cylinders, spheres, heads, external pressure,
autofrettage, pipe stress and vessels on two saddles. Each number that a paper chose has a citation, and
each result can carry a standard deviation. The code is the library `ricemath-pressure` (Rust) behind a C
interface; this package has no Python dependency and needs Python 3.10 or later. All units are SI (Pa, m, N, K).

## Install

```sh
pip install pyrmathpressure
```

The wheel holds one compiled library (`pyrmathpressure/_lib/`). From a source checkout, build the library with
`cargo build --release -p ricemath-pressure-capi`; the package then finds it in `target/release/`.

## A first call

```python
import pyrmathpressure as rm

# Wall thickness of a pipe: p 1 MPa, outer diameter 0.1 m, allowable stress 100 MPa.
print(rm.pipe_pressure_thickness(1e6, 0.1, 1e8))
```

```text
# output
0.00049752481435953
```

## The same call with an uncertainty

A `Measured(value, standard_deviation)` in an argument gives an `Uncertain` result under the same function name.

```python
t = rm.pipe_pressure_thickness(rm.Measured(1e6, 2e4), 0.1, 1e8)
print(t.value, t.std_dev, t.warning)
```

```text
# output
0.00049752481435953 9.90148518564666e-06 None
```

## Arrays

Each `_batch` function takes lists, `array.array` or any object with the buffer protocol (a NumPy array works;
NumPy is not a dependency) and gives an `array.array`. The lists have one length.

```python
print(rm.pipe_pressure_thickness_batch([1e6, 2e6], [0.1, 0.1], [1e8, 1e8]))
```

```text
# output
array('d', [0.00049752481435953, 0.000990197059019657])
```

## The settings file

A settings file is `.yml` text in the section `pressure`. The program reads the file; the library parses the text.
Environment variables `RICEMATH_PRESSURE_*` and a `.env` file work too (`Settings.from_env()`, `load_env_file`).
At import the package reads the file that `RICEMATH_CONFIG` names, then the variables. Order: defaults, file,
environment, values that the program sets, the argument `settings=` of one call.

```python
from pathlib import Path

Path("ricemath.yml").write_text("pressure:\n  constants.speed_of_light: 3e8\n  constants.speed_of_light_sd: 1\n")
s = rm.Settings.from_file("ricemath.yml")
print(s.constants__speed_of_light)
```

```text
# output
Measured(value=300000000.0, std_dev=1.0)
```

To say in a paper which numbers were used, call `describe()`: for each key the value, the standard deviation,
the unit, the citation and where the value came from (default, file with its line, environment variable,
program). `describe(as_dict=True)` gives a dictionary.

```python
print(s.describe(as_dict=True)["constants.speed_of_light"]["source"])
print(s.describe().splitlines()[3])
```

```text
# output
file ricemath.yml line 2
constants.speed_of_light = 300000000.0 (standard deviation 1.0) m s^-1
```

## How to read an error

Each error is a `RicemathError` and a `ValueError`. A wrong argument is a `CallError`; a wrong settings file is a
`ConfigError`. The field `kind` names the kind, `key` the argument or key, `reason` says why, and a `ConfigError`
has `line` and `path`. In `_batch` calls the field `index` is the first bad item.

```python
try:
    rm.pipe_pressure_thickness(-1.0, 0.1, 1e8)
except rm.CallError as error:
    print(error.kind, error.key, "|", error)
```

```text
# output
OutOfRange p | OutOfRange (p): argument `p` is outside its range
```

## Functions and units

Pass a `Settings` with `settings=` to one call. An enum argument is a member (`Shape.CYLINDER`) or its lower-case name.

<!-- functions:start -->
| Function | Units |
|---|---|
| `thin_wall_membrane_stresses(p, r, t, shape, ends)` | p Pa; r, t m; stresses Pa |
| `thin_wall_required_thickness(p, r, sigma_allow, joint_efficiency, shape)` | p, s Pa; r, t m |
| `lame_radial_stress(p_i, p_o, r_i, r_o, r)` | p Pa; radii m; result Pa |
| `lame_hoop_stress(p_i, p_o, r_i, r_o, r)` | p Pa; radii m; result Pa |
| `thick_cylinder_axial_stress(p_i, p_o, r_i, r_o, nu, ends)` | p Pa; radii m; result Pa |
| `lame_radial_displacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends)` | p, E Pa; radii m; u m |
| `thick_cylinder_bore_check(p_i, p_o, r_i, r_o, nu, sy, ends)` | p, Sy Pa; radii m; stresses Pa; n no unit |
| `thick_sphere_stresses(p_i, p_o, r_i, r_o, r)` | p Pa; radii m; result Pa |
| `compound_cylinder_interface_pressure(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer)` | delta, radii m; E, p Pa |
| `compound_cylinder_stresses(delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r)` | delta, radii m; E, p, stresses Pa |
| `cylinder_thickness_hoop(p, r, s, e)` | p, s Pa; r, t m |
| `cylinder_pressure_hoop(t, r, s, e)` | t, r m; s, P Pa |
| `cylinder_thickness_axial(p, r, s, e)` | p, s Pa; r, t m |
| `cylinder_pressure_axial(t, r, s, e)` | t, r m; s, P Pa |
| `sphere_thickness(p, r, s, e)` | p, s Pa; r, t m |
| `sphere_pressure(t, r, s, e)` | t, r m; s, P Pa |
| `ellipsoidal_head_stresses(p, a, b, t)` | p Pa; a, b, t m; result Pa |
| `ellipsoidal_head_thickness(p, a, b, s, e)` | p, s Pa; a, b, t m |
| `ellipsoidal_head_pressure(t, a, b, s, e)` | t, a, b m; s, P Pa |
| `conical_shell_stresses(p, r, t, alpha)` | p Pa; r, t m; alpha rad |
| `conical_shell_thickness(p, r, s, e, alpha)` | p, s Pa; r, t m; alpha rad |
| `conical_shell_pressure(t, r, s, e, alpha)` | t, r m; s, P Pa; alpha rad |
| `flat_circular_cover_thickness(p, a, s, e, nu, edge)` | p, s Pa; a, t m |
| `flat_circular_cover_pressure(t, a, s, e, nu, edge)` | t, a m; s, P Pa |
| `opening_area_balance(d, t_r, t, width, t_n, t_rn, height, extra)` | lengths m; areas m^2 |
| `flange_bolt_loads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress)` | g, b m; stresses, p Pa; loads N; area m^2 |
| `external_collapse_long(e, nu, t, d)` | E Pa; t, D m (D to the neutral axis); result Pa |
| `external_collapse_finite(e, nu, t, d, length)` | E Pa; t, D, L m; result Pa |
| `external_collapse(e, nu, t, d, length)` | E Pa; lengths m; result Pa and CollapseMode |
| `external_strain_factor(nu, d, t, length)` | lengths m; result has no unit |
| `largest_unsupported_length(p, e, nu, t, d, design_factor)` | p, E Pa; lengths m; result m or AnyLength |
| `autofrettage_pressure(r_i, r_o, c, sy, criterion)` | radii m; Sy, p Pa |
| `autofrettage_residual_stresses(r_i, r_o, c, sy, criterion, r)` | radii m; stresses Pa |
| `full_yield_pressure(r_i, r_o, sy, criterion)` | radii m; Sy, p Pa |
| `thick_cylinder_thermal_stress(e, alpha, nu, r_i, r_o, dt, r)` | E Pa; alpha 1/K; dT K; radii m; stresses Pa |
| `pipe_pressure_thickness(p, d_o, s)` | p, s Pa; d_o, t m |
| `pipe_pressure_thickness_simple(p, d_o, s)` | p, s Pa; d_o, t m |
| `pipe_pressure_from_thickness(t, d_o, s)` | p, s Pa; d_o, t m |
| `pipe_thickness_with_allowances(t, c)` | m |
| `pipe_order_thickness(t_m, tol)` | m; tol no unit |
| `pipe_bending_stress(m_in, m_out, i_in, i_out, z)` | moments N m; z m^3; stress Pa |
| `pipe_torsion_stress(m_t, z)` | N m; m^3; Pa |
| `pipe_displacement_stress(s_a, s_b, s_t)` | Pa |
| `pipe_sustained_stress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)` | p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3 |
| `pipe_sustained_check(s_l, s_h)` | Pa; ratio no unit |
| `saddle_bending_moments(q, l, r, h, a)` | q N; lengths m; moments N m |
| `saddle_longitudinal_stress(m, r, t, k1)` | N m; m; Pa |
| `saddle_shear_stress(v, r, t)` | N; m; Pa |
| `calibrations()` | no unit; a dictionary of text (keys and citations) |
| `as_doubles(values, name)` | values keep the unit of the caller; the result is floats with no unit |
| `pipe_pressure_thickness_batch(p, d_o, s)` | p Pa, d_o m, s Pa -> m |
| `pipe_pressure_thickness_simple_batch(p, d_o, s)` | p Pa, d_o m, s Pa -> m |
| `pipe_bending_stress_batch(m_in, m_out, i_in, i_out, z)` | m_in N m, m_out N m, i_in factor, i_out factor, z m^3 -> Pa |
| `pipe_displacement_stress_batch(s_a, s_b, s_t)` | s_a Pa, s_b Pa, s_t Pa -> Pa |
| `saddle_shear_stress_batch(v, r, t)` | v N, r m, t m -> Pa |
| `saddle_longitudinal_stress_batch(m, r, t, k1)` | m N m, r m, t m, k1 factor -> Pa |
| `cylinder_thickness_hoop_batch(p, r, s, e)` | p Pa, r m, s Pa, e joint factor -> m |
| `cylinder_pressure_hoop_batch(t, r, s, e)` | t m, r m, s Pa, e joint factor -> Pa |
<!-- functions:end -->

The same library is available for Fortran in `fortran/` (see `fortran/README.md`), for Java (`java/README.md`), for Perl in `perl/` (see `perl/README.md`) and for JavaScript in `wasm/js/`.

The same functions are in other languages: C (`docs/c-api.md`), JavaScript (`wasm/js/`) and Excel (`excel/`, `RICEMATH.PRESSURE.<NAME>`).

The same library is also available for Ada (`ada/README.md`), C# (`csharp/README.md`), COBOL (`cobol/README.md`), JavaScript (`wasm/js/README.md`), MATLAB and GNU Octave (`matlab/README.md`) and Perl (`perl/README.md`), with the same function names, settings and errors.

## Excel add-in

The same functions are in Excel as the add-in `excel-xll/` (names `PRESSURE_<FUNCTION>`, with the ending `_U` for an uncertain number); see `excel-xll/README.md`.

## Release notes

- 0.1.0: first version. All functions of the C library, the forms with an uncertainty, the array calls and the settings. No release on PyPI yet.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
