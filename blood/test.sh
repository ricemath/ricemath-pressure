#!/usr/bin/env bash
# Focused foundation checks; invoke with bash, as required by pipefail.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v blood >/dev/null 2>&1 || { echo "ERROR: the tool blood is missing"; exit 1; }
python3 -I tools/parts.py --write
mw-test blood/contracts.mjs
SECONDS=0
for operation in --version check test lint; do
    # Retain previous outputs, but never reuse a compiler store for another run.
    python3 -I - <<'PY'
from pathlib import Path
import shutil
import time

work = Path('target/blood/work')
work.parent.mkdir(parents=True, exist_ok=True)
if work.exists():
    work.rename(work.with_name('previous-' + str(time.time_ns())))
shutil.copytree('blood', work, ignore=shutil.ignore_patterns('.blood'))
PY
    timeout 60s bash -c '
        cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood "$1"
    ' blood-foundation "$operation"
done
printf "Blood foundation checks passed in %s seconds\n" "$SECONDS"
nice -n 10 cargo run --offline --locked --quiet -j 2 --example blood_table > target/blood/table.tsv
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build check.main -o ../replay)
mw-test blood/replay.mjs
