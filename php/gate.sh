#!/usr/bin/env bash
# Gate of the PHP package: generated files, syntax, replay, coverage, errors, loader and the page example.
set -euo pipefail
command -v php >/dev/null 2>&1 || { echo "SKIPPED: PHP: php is not installed, nothing was tested"; exit 0; }
cd "$(dirname "$0")/.."
echo "== PHP package: generated files, syntax, replay, coverage, errors, loader, page example"
if ! php -r 'exit(PHP_VERSION_ID >= 80200 ? 0 : 1);'; then
    echo "gate: PHP is older than 8.2: $(php -r 'echo PHP_VERSION;')" >&2
    exit 1
fi
if ! php -d ffi.enable=1 -r 'exit(extension_loaded("ffi") ? 0 : 1);'; then
    echo "gate: the PHP extension ffi is not loaded" >&2
    exit 1
fi
python3 -I tools/gen_php.py --check
nice -n 10 cargo build --release --offline --locked -p ricemath-pressure-capi
LIB="$PWD/target/release/libricemath_pressure_capi.so"
if [ ! -f "$LIB" ]; then
    echo "gate: the build did not make $LIB" >&2
    exit 1
fi
# The replay data is tests/data/*.tsv, the files that the Java step reads; no command writes it.
mkdir -p target/php
while IFS= read -r file; do
    php -l "$file" >/dev/null
done < <(find php/src php/tests -name '*.php' | sort)
export RICEMATH_PRESSURE_LIB="$LIB"
for t in coverage replay errors loader page; do
    echo "-- php/tests/$t.php"
    php -d ffi.enable=1 -d error_reporting=-1 -d display_errors=1 "php/tests/$t.php"
done
echo "PHP gate: ok"
