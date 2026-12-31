# Pressure calculation guides

Choose a task. Each guide gives a complete Rust example and the same call in Python.

- [Size a cylinder wall](size-a-cylinder-wall.md) from pressure and inner radius.
- [Size a pipe wall](size-a-pipe-wall.md) from pressure and outer diameter.
- [Check stress in a thick cylinder](check-stress-in-a-thick-cylinder.md) at a radius in the wall.
- [Estimate external collapse pressure](estimate-external-collapse-pressure.md) for a long tube.
- [Use numbers with uncertainty](use-numbers-with-uncertainty.md) to carry standard deviations into a result.

## Which function do I need?

| Question or other name | Guide |
|---|---|
| How thick must a cylindrical vessel wall be? Hoop limit? | [Cylinder wall](size-a-cylinder-wall.md) |
| What pressure-only pipe wall do I need? Pipe schedule starting point? | [Pipe wall](size-a-pipe-wall.md) |
| What is the circumferential stress? Lamé hoop stress? Bore stress? | [Thick cylinder stress](check-stress-in-a-thick-cylinder.md) |
| Can external pressure buckle a long tube? Vacuum collapse? | [External collapse](estimate-external-collapse-pressure.md) |
| How do measurement errors affect thickness? Standard deviation? | [Numbers with uncertainty](use-numbers-with-uncertainty.md) |

See [all functions](../pages/functions.md) for spheres, heads, shrink fits, thermal stress and saddle supports.
See [settings](../pages/settings.md) and [calibrations](../pages/calibrations.md) for caller data.
