# Language coverage

Each language folder of this library should have the functions of the C header. A function that a
language does not have, and that cannot be there, has a row in the table below with the reason that
the user can read. A function that is only not written yet is in `tools/language_gaps/LANGUAGE.txt` (one file for each language), and
the list becomes shorter as the functions are written. An empty table means that no function is
left out for a technical reason.

| language | function | reason |
| --- | --- | --- |
<<<<<<< HEAD
| ada | settings_apply_yaml | the name is Settings.Apply_Yaml |
| ada | settings_default | the name is Settings.Defaults |
| ada | settings_fingerprint | the name is Settings.Fingerprint |
| ada | settings_get | the name is Settings.Get |
| ada | settings_info | the name is Settings_Data.Info_Key, Info_Unit, Info_Citation, Info_Locator, Info_Exact and Info_Text (one-based index) |
| ada | settings_info_count | the name is Settings_Data.Info_Count |
| ada | settings_set | the name is Settings.Set |
| ada | settings_set_fraction | the name is Settings.Set_Fraction |
| ada | settings_set_named | the name is Settings.Set_Named |
| ada | settings_validate | the name is Settings.Validate |
| ada | settings_yaml | the name is Settings.Yaml |
=======
| matlab | cylinder_pressure_hoop_batch | the name is ricemath.pressure.cylinder_pressure_hoop |
| matlab | cylinder_thickness_hoop_batch | the name is ricemath.pressure.cylinder_thickness_hoop |
| matlab | pipe_bending_stress_batch | the name is ricemath.pressure.pipe_bending_stress |
| matlab | pipe_displacement_stress_batch | the name is ricemath.pressure.pipe_displacement_stress |
| matlab | pipe_pressure_thickness_batch | the name is ricemath.pressure.pipe_pressure_thickness |
| matlab | pipe_pressure_thickness_simple_batch | the name is ricemath.pressure.pipe_pressure_thickness_simple |
| matlab | saddle_longitudinal_stress_batch | the name is ricemath.pressure.saddle_longitudinal_stress |
| matlab | saddle_shear_stress_batch | the name is ricemath.pressure.saddle_shear_stress |
| wasm | settings_fingerprint | the name is Settings.fingerprint |
| wasm | settings_set | the name is Settings.set |
| wasm | settings_set_fraction | the name is Settings.setFraction |
| wasm | settings_set_named | the name is Settings.setNamed |
| wasm | settings_validate | the name is Settings.validate |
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
>>>>>>> 693c2ed31605011786c62edf7a0087186d989103
