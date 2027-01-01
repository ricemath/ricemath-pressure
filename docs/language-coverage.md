# Language coverage

Each language folder of this library should have the functions of the C header. A function that a
language does not have, and that cannot be there, has a row in the table below with the reason that
the user can read. A function that is only not written yet is in `tools/language_gaps/LANGUAGE.txt` (one file for each language), and
the list becomes shorter as the functions are written. An empty table means that no function is
left out for a technical reason.

| language | function | reason |
| --- | --- | --- |
| wasm | settings_fingerprint | the name is Settings.fingerprint |
| wasm | settings_set | the name is Settings.set |
| wasm | settings_set_fraction | the name is Settings.setFraction |
| wasm | settings_set_named | the name is Settings.setNamed |
| wasm | settings_validate | the name is Settings.validate |
