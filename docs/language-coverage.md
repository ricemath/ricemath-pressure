# Language coverage

Each language folder of this library should have the functions of the C header. A function that a
language does not have, and that cannot be there, has a row in the table below with the reason that
the user can read. A function that is only not written yet is in `tools/language_gaps/LANGUAGE.txt` (one file for each language), and
the list becomes shorter as the functions are written. An empty table means that no function is
left out for a technical reason.

| language | function | reason |
| --- | --- | --- |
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
