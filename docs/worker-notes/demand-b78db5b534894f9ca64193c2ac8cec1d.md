Start: checking whether gate is already green on base; port seems present.
- 2026-12-26T09:25:03Z launcher: no commit for 60 s; 90 s elapsed. Files changed so far: docs/worker-notes/demand-b78db5b534894f9ca64193c2ac8cec1d.md.
- 2026-12-26T09:26:04Z launcher: no commit for 60 s; 151 s elapsed. Files changed so far: docs/worker-notes/demand-b78db5b534894f9ca64193c2ac8cec1d.md.
- 2026-12-26T09:27:04Z launcher: no commit for 60 s; 212 s elapsed. Files changed so far: docs/worker-notes/demand-b78db5b534894f9ca64193c2ac8cec1d.md.
Gate green, 14 fns ported; settings (item 3) missing in Ada; assessing.
Plan: add Ricemath_Pressure.Settings (+generated Settings_Data by tools/gen_ada_settings.py), config_cases replay test, README/docs/changelog, gate --check line.
Generator tools/gen_ada_settings.py written; now hand-writing ada/src/ricemath_pressure-settings.ads/.adb (parser).
Settings package builds; adding replay test of config_cases/constants into pressure_tests.adb.
Settings tests pass (7/7). Now gate line, README settings section, changelog, commit.
