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

## Planner records (`spec/calibrations/*.md`)

The records name their sources. A record is not a value of the library until a task reads its source again,
see `spec/calibrations/README.md`.
| https://arxiv.org/pdf/2409.03787 | 2026-12-25 | e28b75e78eb78978772f8bd7fb61735e62c9f7532e25d77afaf8183321c8d1a5 | docs/sources/arxiv-2409.03787.pdf |
