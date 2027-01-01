# Language coverage

Each language folder of this library should have the functions of the C header. A function that a
language does not have, and that cannot be there, has a row in the table below with the reason that
the user can read. A function that is only not written yet is in `tools/language_gaps/LANGUAGE.txt` (one file for each language), and
the list becomes shorter as the functions are written. An empty table means that no function is
left out for a technical reason.

| language | function | reason |
| --- | --- | --- |
| r | cylinder_pressure_hoop_batch | the name is cylinder_pressure_hoop (each R function takes vectors) |
| r | cylinder_thickness_hoop_batch | the name is cylinder_thickness_hoop (each R function takes vectors) |
| r | pipe_bending_stress_batch | the name is pipe_bending_stress (each R function takes vectors) |
| r | pipe_displacement_stress_batch | the name is pipe_displacement_stress (each R function takes vectors) |
| r | pipe_pressure_thickness_batch | the name is pipe_pressure_thickness (each R function takes vectors) |
| r | pipe_pressure_thickness_simple_batch | the name is pipe_pressure_thickness_simple (each R function takes vectors) |
| r | saddle_longitudinal_stress_batch | the name is saddle_longitudinal_stress (each R function takes vectors) |
| r | saddle_shear_stress_batch | the name is saddle_shear_stress (each R function takes vectors) |
| r | settings_info | the name is describe_settings |
| r | settings_info_count | the name is describe_settings (the result has one row for each entry) |
| r | settings_validate | the name is settings_apply_yaml (the C parser validates the text) |
