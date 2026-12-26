# ricemath-pressure plan

## Purpose

This library holds the short formulas for vessels and pipes under pressure: thin and thick cylinders, shrink fits, code-type thickness formulas, external pressure, autofrettage, burst, thermal stress, pipe stress and saddle supports.

Users: vessel and piping engineers who check one equation, plant engineers, and students.

## The rule of the design

A function holds only the form of a formula. Each number that a paper measured, fitted or chose is data: a physical constant, a choice, or a calibration set (the fitted coefficients of one relation from one paper, with a key). The user sets a number in one of three ways: an attribute of the `Settings` record, a section `pressure:` of a `.yml` file, or a `RICEMATH_PRESSURE_*` line of a `.env` file or the environment. `spec/settings.md` is the full rule.

Each number is measured (a value and a standard deviation) or exact. Each function has a plain call for a novice and calls that give the standard deviation of the result. An estimate from a calibration gives its uncertainty in three parts: from the inputs, from the coefficients, and the intrinsic scatter of the relation. `spec/uncertainty.md` is the full rule.

Where two papers give different forms or numbers for one quantity, both are named sets. The documentation says which paper each set follows. The library does not say which one is right.

## Units

SI everywhere: m, kg, s, N, Pa, rad, K. Another unit is in the name of the argument.

## Modules

| Module | Contents |
|---|---|
| `error, uncertain, settings, config` | the error type, the types of `spec/uncertainty.md`, `Settings`, `Constants` and the config text of `spec/settings.md` |
| `cylinder` | thin and thick cylinders, spheres and shrink-fitted cylinders |
| `thickness` | thickness formulas for shells, heads, covers, openings and bolts, derived from mechanics |
| `external, limit` | collapse under external pressure, autofrettage, burst and thermal stress |
| `piping` | pipe wall thickness, pipe stresses and vessels on two saddles |

## Tasks (a chain, in this order)

| Task | Work |
|---|---|
| `PRESS-SETTINGS-AND-CONFIG-TEXT-RS` (done) | settings, cited constants and the config text forms |
| `PRESS-EXACT-NUMBERS-STAY-EXACT-RS` | exact numbers: fractions in code and config text, and the gate check |
| `PRESS-CYLINDERS-UNDER-PRESSURE-RS` (done) | thin and thick cylinders, spheres and shrink-fitted cylinders |
| `PRESS-VESSEL-CODE-THICKNESS-FORMULAS-RS` (done) | thickness formulas for shells, heads, covers, openings and bolts, derived from mechanics |
| `PRESS-EXTERNAL-PRESSURE-YIELD-AND-BURST-RS` (done) | collapse under external pressure, autofrettage, burst and thermal stress |
| `PRESS-PIPING-AND-SADDLE-SUPPORTS-RS` (done) | pipe wall thickness, pipe stresses and vessels on two saddles |

After the chain: the batch calls, then the other languages (C, Python, R and JavaScript first; R is in `r/`) and the user pages with worked examples.

## Batch calls and SIMD

A batch call takes one slice for each input and writes the results into a slice of the caller. Its results have the same bits as the plain function. The batch task writes these calls after the chain above. Candidates:

- each function that a user calls for a table of loads or sizes, or for a Monte Carlo sample.

A SIMD kernel (feature `simd`, off by default) is written only where a measurement shows a gain. A formula that is one or two `libm` calls for each element gives no gain; the benchmark page states the measured numbers in both cases.

## Not in this library

- Plate and shell bending: ricemath-plates-shells. Column buckling: ricemath-stability.
- Allowable stresses, material charts and tables of a code: the caller gives the value.
- A flexibility analysis of a piping system, and finite element analysis.
- Any formula that could not be read with certainty in its source. The expansion note of each task names them.

## Later

- Fitted coefficients that a task left out, when a source that can be read has them.
- The Python settings loader and recipe pages.
