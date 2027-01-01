# Foundation test generation

The generator uses existing oracle input fixtures and an offline Rust reference executable.
Blood sources and tests have no Rust or C linkage. Run the generator from `tools/oracle/`
to follow the repository's fixture-generation rule; the script lives here to keep this task's
changes within `blood/` and `.gitignore`.

Build the reference library first:

```sh
nice -n 10 cargo build --offline --locked -j 2 -p ricemath-pressure
```

Stage, execute and remove the temporary oracle generator:

```sh
python3 - <<'PY'
from pathlib import Path
import shutil
import subprocess

staged = Path('tools/oracle/blood_foundation.py')
if staged.exists():
    raise SystemExit('oracle staging path is occupied')
shutil.copyfile('blood/oracle/blood_foundation.py', staged)
try:
    subprocess.run(['python3', '-I', str(staged)], check=True)
finally:
    staged.unlink()
PY
```

The generated native tests compare 238 batch input cases and 512 square roots against Rust,
plus chunk boundaries, length validation, first-element errors and the generated fraction bits.
Finite outputs match bit for bit; NaNs are compared by classification, as in the Rust batch tests.

For a fresh external comparison table and complete native replay, run `bash blood/test.sh`.
The runner generates `target/blood/table.tsv`, builds `check.main`, and tests each corruption
separately. The table is temporary and is never used to generate coverage or expected results.
To replay manually: `target/blood/replay target/blood/table.tsv`.
The case ID after the function name identifies each input case; remaining fields are inputs
then the result. Batch results encode `output-list|status`, including unchanged output on a
length error and the first element error. All float fields use binary64 bits. The initial
Rust APIs have no f32 forms. Regenerate input sources by staging `blood/oracle/replay.py` as
`tools/oracle/blood_replay.py`, running it, then removing that temporary staged generator.
After input-source generation, run `rustfmt --edition 2024 examples/blood_table.rs`.
