# Planner records: constants

The rules for this file are in `spec/calibrations/README.md`. A record gives what the planner read.
It is not yet a value of the library: a task reads the source again before it uses a record.

### codata2022_g
- quantity: Newtonian constant of gravitation
- form: G = constant
- constants: G=6.67430e-11 (sd 0.00015e-11); relative sd 2.2e-5; not exact
- units: m^3 kg^-1 s^-2
- scatter: none given
- valid: CODATA 2022 recommended set
- source: Mohr, Newell, Taylor, Tiesinga, 2024 (CODATA 2022 adjustment), arXiv:2409.03787
- locator: Table XXXII (abbreviated list)
- planner_read: text, but a table or figure value is not in the lines that the planner kept: 0.00015
- notes: The paper says (Section on comparison of 2022 and 2018) that the 2022 value of G is identical to the 2018 value; see codata2018_g.

### codata2022_c
- quantity: speed of light in vacuum
- form: c = constant
- constants: c=299792458 (exact)
- units: m s^-1
- scatter: none given
- valid: CODATA 2022 recommended set
- source: Mohr, Newell, Taylor, Tiesinga, 2024 (CODATA 2022 adjustment), arXiv:2409.03787
- locator: Table XXXII (abbreviated list)
- planner_read: text

### codata2022_h
- quantity: Planck constant
- form: h = constant
- constants: h=6.62607015e-34 (exact)
- units: J Hz^-1 (= J s)
- scatter: none given
- valid: CODATA 2022 recommended set
- source: Mohr, Newell, Taylor, Tiesinga, 2024 (CODATA 2022 adjustment), arXiv:2409.03787
- locator: Table XXXII (abbreviated list)
- planner_read: text
- notes: hbar = 1.054571817...e-34 J s (exact) is in the same table.

### codata2022_e
- quantity: elementary charge
- form: e = constant
- constants: e=1.602176634e-19 (exact)
- units: C
- scatter: none given
- valid: CODATA 2022 recommended set
- source: Mohr, Newell, Taylor, Tiesinga, 2024 (CODATA 2022 adjustment), arXiv:2409.03787
- locator: Table XXXII (abbreviated list)
- planner_read: text

### codata2022_k
- quantity: Boltzmann constant
- form: k = constant
- constants: k=1.380649e-23 (exact)
- units: J K^-1
- scatter: none given
- valid: CODATA 2022 recommended set
- source: Mohr, Newell, Taylor, Tiesinga, 2024 (CODATA 2022 adjustment), arXiv:2409.03787
- locator: Table XXXII (abbreviated list)
- planner_read: text

### codata2022_sigma_sb
- quantity: Stefan-Boltzmann constant
- form: sigma = (pi^2/60) * k^4 / (hbar^3 * c^2) = constant
- constants: sigma=5.670374419...e-8 (exact)
- units: W m^-2 K^-4
- scatter: none given
- valid: CODATA 2022 recommended set
- source: Mohr, Newell, Taylor, Tiesinga, 2024 (CODATA 2022 adjustment), arXiv:2409.03787
- locator: Table XXXII (abbreviated list)
- planner_read: text
- notes: Exact because it is made of exact constants; the printed decimal is truncated (...).

