#!/bin/sh
# Ada library: build with all warnings as errors, then run the AUnit tests.
# A missing required tool is an error. Run from any directory. All steps are offline.
set -eu
cd "$(dirname "$0")"
for tool in gnatmake gprbuild; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
if ! gprls -P tests/ricemath_pressure_tests.gpr >/dev/null 2>&1; then
    echo "gate: missing Ada library: AUnit (the project aunit.gpr was not found)" >&2
    exit 1
fi
nice -n 10 gprbuild -P ricemath_pressure.gpr -j2 -q
nice -n 10 gprbuild -P tests/ricemath_pressure_tests.gpr -j2 -q
tests/obj/test_runner
