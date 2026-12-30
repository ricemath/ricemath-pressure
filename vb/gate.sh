#!/usr/bin/env bash
# Visual Basic package: build with -warnaserror, run the tests and the example of the page.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v dotnet >/dev/null 2>&1 || { echo "SKIPPED: Visual Basic: dotnet is not installed, nothing was tested"; exit 0; }
echo "== Visual Basic package: build, tests, example"
nice -n 10 cargo build --release --offline --locked -p ricemath-pressure-capi
OUT="$PWD/target/vb"
mkdir -p "$OUT"
# The replay data is in tests/data and is read by the tests; no earlier step writes it.
rm -rf "$OUT/nosrc"
mkdir -p "$OUT/nosrc"
export RICEMATH_PRESSURE_LIB="$PWD/target/release/libricemath_pressure_capi.so"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
for proj in vb/tests/Ricemath.Pressure.Vb.Tests.vbproj vb/example/Example.vbproj; do
    dotnet restore "$proj" -p:RestoreSources="$OUT/nosrc" --nologo -v q
    dotnet build "$proj" -c Release -warnaserror --no-restore --nologo -v q
done
dotnet run --no-build -c Release --project vb/tests/Ricemath.Pressure.Vb.Tests.vbproj
# The output of the page example must equal the output of the program.
page_out="$(awk '/^```text$/{f=1;next} /^```$/{f=0} f' vb/README.md)"
prog_out="$(dotnet run --no-build -c Release --project vb/example/Example.vbproj)"
if [ "$page_out" != "$prog_out" ]; then
    echo "vb gate: the output of the page differs from the example" >&2
    echo "$prog_out" >&2
    exit 1
fi
echo "Visual Basic: ok"
