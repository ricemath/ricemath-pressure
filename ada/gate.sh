#!/bin/sh
# Ada library: build with all warnings as errors, run the AUnit tests. A missing tool is an error.
set -eu
cd "$(dirname "$0")"
for tool in gprbuild gnat; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ada gate: missing tool: $tool" >&2
        exit 1
    fi
done
if ! gprls -P tests/ricemath_pressure_tests.gpr >/dev/null 2>&1; then
    echo "ada gate: missing Ada library: aunit" >&2
    exit 1
fi
grep -q '<!-- user-page -->' README.md
gprbuild -q -p -P tests/ricemath_pressure_tests.gpr
tests/bin/test_main
echo "ada gate: tests passed"
