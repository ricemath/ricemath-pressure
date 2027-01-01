# Language coverage

Each language folder of this library should have the functions of the C header. A function that a
language does not have, and that cannot be there, has a row in the table below with the reason that
the user can read. A function that is only not written yet is in `tools/language_gaps/LANGUAGE.txt` (one file for each language), and
the list becomes shorter as the functions are written. An empty table means that no function is
left out for a technical reason.

| language | function | reason |
| --- | --- | --- |
| excel | cylinder_pressure_hoop_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | cylinder_thickness_hoop_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | pipe_bending_stress_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | pipe_displacement_stress_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | pipe_pressure_thickness_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | pipe_pressure_thickness_simple_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | saddle_longitudinal_stress_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | saddle_shear_stress_batch | an Excel function takes a range for each number input and gives an array, so the function has no separate batch form |
| excel | settings_apply_yaml | the name is SETTINGS_FROM_YAML |
| excel | settings_default | the name is SETTINGS_RESET |
| excel | settings_fingerprint | the name is SETTINGS_RESET (it gives the fingerprint; SETTINGS_SET also gives it) |
| excel | settings_info_count | the name is SETTINGS_DESCRIBE (one row for each setting) |
| excel | settings_set_fraction | the name is SETTINGS_SET (a fraction is a number) |
| excel | settings_set_named | the name is SETTINGS_SET |
