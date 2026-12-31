# Ada pressure language coverage

`Ricemath_Pressure.Batch` adds eight procedures: `Cylinder_Thickness_Hoop_Batch`,
`Cylinder_Pressure_Hoop_Batch`, `Pipe_Pressure_Thickness_Batch`,
`Pipe_Pressure_Thickness_Simple_Batch`, `Pipe_Bending_Stress_Batch`,
`Pipe_Displacement_Stress_Batch`, `Saddle_Shear_Stress_Batch` and
`Saddle_Longitudinal_Stress_Batch`. Each accepts the scalar inputs as `Real_Array`,
followed by `Output : in out Real_Array` and `Result : out Batch_Result`.
The output has caller-owned memory; array bounds can differ. Errors report a
zero-based index and preserve the unprocessed suffix.

`Settings.Set_Fraction (Item, Key, Num, Den, Result)` accepts signed integer ratios
within the exact-number limits. `Settings.Fingerprint (Item)` returns an
`Interfaces.Unsigned_64` FNV-1a identifier of the YAML bytes. Existing settings
operations and generated metadata have their Ada names recorded in the coverage table.

The AUnit tests in `ada/tests/src/pressure_tests.adb` replay every matching row in
`tests/data/thickness.tsv` and `tests/data/piping.tsv` through the eight batch calls.
They require exact equality with each Ada scalar result and use the existing oracle
replay tolerance for the reference value. They check empty arrays, different lower
bounds, length mismatches, failure indices and the written prefix. Settings tests
replay the generated YAML and fingerprint pins in `tests/data/plain_api.tsv`,
compare metadata to `spec/settings.tsv`, and exercise fraction rollback and round trips.

The focused AUnit run passed all 14 tests, including exact scalar equality for every
replayed batch row and exact equality with both generated settings pins.

No Rust result, C header, mathematical formula or calibration value changes.
No C-header function in the assigned set is omitted. The full project gate belongs
to merge tests in this run.
