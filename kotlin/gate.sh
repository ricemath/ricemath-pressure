#!/usr/bin/env bash
# Kotlin package: generated files, compile with -Werror, tests, example of the page.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v kotlinc >/dev/null 2>&1 || { echo "SKIPPED: Kotlin: kotlinc is not installed, nothing was tested"; exit 0; }
for tool in javac java; do
    command -v "$tool" >/dev/null 2>&1 || { echo "kotlin gate: missing tool: $tool" >&2; exit 1; }
done
STDLIB="$(dirname "$(dirname "$(readlink -f "$(command -v kotlinc)")")")/lib/kotlin-stdlib.jar"
[ -f "$STDLIB" ] || { echo "kotlin gate: kotlin-stdlib.jar is not beside kotlinc: $STDLIB" >&2; exit 1; }
echo "== Kotlin package: generated files, build, tests, example"
python3 -I tools/gen_kotlin.py --check
nice -n 10 cargo build --release --offline --locked -p ricemath-pressure-capi
OUT="$PWD/target/kotlin"
rm -rf "$OUT"
mkdir -p "$OUT/java" "$OUT/classes"
# The replay data is in tests/data and is read by the tests; no earlier step writes it.
# shellcheck disable=SC2046
javac --release 22 -d "$OUT/java" $(find java/src java/generated -name '*.java')
# shellcheck disable=SC2046
kotlinc -Werror -jvm-target 22 -cp "$OUT/java" -d "$OUT/classes" \
    $(find kotlin/src kotlin/examples -name '*.kt')
CP="$OUT/classes:$OUT/java:$STDLIB"
LIB="$PWD/target/release/libricemath_pressure_capi.so"
for t in coverage replay errors page; do
    java --enable-native-access=ALL-UNNAMED -Dricemath.pressure.lib="$LIB" -cp "$CP" TestMainKt "$t"
done
java --enable-native-access=ALL-UNNAMED -Dricemath.pressure.lib="$LIB" -cp "$CP" ExampleKt
echo "Kotlin: ok"
