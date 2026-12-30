# Provenance

Every citation needs a source, locator and read value (`direct`, `via` or `none`).
Write `missing` for a locator that was not read. Before a task uses a source, it adds a row here
(title, address, date, sha256 of the fetched file, terms, what is used).

## Constants of the first version (`spec/constants.tsv`)

Used from each source: numbers and the names of quantities, with a citation. No text is copied.
The planner of the ricemath libraries read these documents on 2026-12-24. The first task reads them again and adds the sha256 values.

| Source | Address | What is used |
|---|---|---|
| CODATA 2022 adjustment (Mohr, Newell, Taylor, Tiesinga 2024) | https://arxiv.org/abs/2409.03787 | G, c, h, k, e, Stefan-Boltzmann constant (Table XXXII) |
<!-- parts -->

## Fetched documents (`docs/sources/`, never in the package)

| Title | Address | Date | sha256 | Terms | What is used |
|---|---|---|---|---|---|
| CODATA recommended values of the fundamental physical constants: 2022 (Mohr, Newell, Taylor, Tiesinga), arXiv:2409.03787v1 | https://arxiv.org/pdf/2409.03787 | 2026-12-25 | e28b75e78eb78978772f8bd7fb61735e62c9f7532e25d77afaf8183321c8d1a5 | arXiv e-print: arXiv non-exclusive licence or a more open one (stated in the task; the text of the PDF has no licence line). It may be read and cited; its text is not republished. | The six numbers of `spec/constants.tsv`, read directly in Table XXXII. No text or table is copied. |

Reading of Table XXXII on 2026-12-25: c, G, h, k and e agree with `spec/constants.tsv`. The table prints the Stefan-Boltzmann constant as 5.670 374 419 ... x 10^-8 (exact); the file gives 5.6703744191844294e-08 computed from 2 pi^5 k^4 / (15 h^3 c^2). The two readings agree in the digits that the table prints; the code uses the value of the file.

## Planner records (`spec/calibrations/*.md`)

The records name their sources. A record is not a value of the library until a task reads its source again,
see `spec/calibrations/README.md`.

## Module `cylinder`

No document was read. The formulas are derived from the equilibrium of a thick ring, the compatibility of the strains and Hooke's law (derivations in `docs/expansion/cylinders-under-pressure-rs.md`). No source code of another library was read.
| https://ntrs.nasa.gov/api/citations/19690013955/downloads/19690013955.pdf | 2026-12-25 | 6eb451ac9dadf2c0605d343398e6b92175c2d96fda5afaceee118583cc2a5e9c | docs/sources/ntrs-19690013955.pdf |
| https://dome.mit.edu/server/api/core/bitstreams/f84324de-95aa-47ef-bac9-e661d6ec118b/content | 2026-12-25 | 9a864368f762042a51f59017bd7ff062725d6690efa8e343a708d9e300bdb8b6 | docs/sources/dtmb-1934-0385.pdf |

### Rows for the two fetched documents

| Title | Address | Date | sha256 | Terms | What is used |
|---|---|---|---|---|---|
| Buckling of Thin-Walled Circular Cylinders, NASA SP-8007 (rev. 1968) | https://ntrs.nasa.gov/api/citations/19690013955/downloads/19690013955.pdf | 2026-12-25 | 6eb451ac9dadf2c0605d343398e6b92175c2d96fda5afaceee118583cc2a5e9c | publication of the United States government (NASA); the owner named it a public document; the file has no other licence text | nothing in code: the form with a knockdown factor for lateral and hydrostatic pressure was not read with certainty and is a named gap |
| Collapse by instability of thin cylindrical shells under external pressure, U.S. Experimental Model Basin report 385 (1934; Windenburg and Trilling) | https://dome.mit.edu/server/api/core/bitstreams/f84324de-95aa-47ef-bac9-e661d6ec118b/content | 2026-12-25 | 9a864368f762042a51f59017bd7ff062725d6690efa8e343a708d9e300bdb8b6 | report of a United States Navy laboratory; the owner named it a public document of the United States government; the file has no licence text | formula [9] (and the long-tube formula [A]) as printed on page 3 of the report, read on the page image; `D` is the diameter to the neutral axis |

## Modules `external` and `limit`

Formula [9] and [A] are from report 385 (set `windenburg_trilling_1934`). The autofrettage, full-yield and thermal formulas are derived (equilibrium, Lame solution, yield criterion); no source code of another library was read.
