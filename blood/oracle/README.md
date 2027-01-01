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
