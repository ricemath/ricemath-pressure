# Language coverage

Each language folder of this library should have the functions of the C header. A function that a
language does not have, and that cannot be there, has a row in the table below with the reason that
the user can read. A function that is only not written yet is in `tools/language_gaps/LANGUAGE.txt` (one file for each language), and
the list becomes shorter as the functions are written. An empty table means that no function is
left out for a technical reason.

| language | function | reason |
| --- | --- | --- |
| matlab | cylinder_pressure_hoop_batch | the name is ricemath.pressure.cylinder_pressure_hoop |
| matlab | cylinder_thickness_hoop_batch | the name is ricemath.pressure.cylinder_thickness_hoop |
| matlab | pipe_bending_stress_batch | the name is ricemath.pressure.pipe_bending_stress |
| matlab | pipe_displacement_stress_batch | the name is ricemath.pressure.pipe_displacement_stress |
| matlab | pipe_pressure_thickness_batch | the name is ricemath.pressure.pipe_pressure_thickness |
| matlab | pipe_pressure_thickness_simple_batch | the name is ricemath.pressure.pipe_pressure_thickness_simple |
| matlab | saddle_longitudinal_stress_batch | the name is ricemath.pressure.saddle_longitudinal_stress |
| matlab | saddle_shear_stress_batch | the name is ricemath.pressure.saddle_shear_stress |
