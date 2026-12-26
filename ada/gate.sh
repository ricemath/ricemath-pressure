#!/bin/sh
# Ada library: build with all warnings as errors, run the AUnit tests and the README example.
# A missing tool is an error, never a skip.
set -eu
cd "$(dirname "$0")"
for tool in gprbuild gprls gnat; do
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
gprbuild -q -p -P examples/examples.gpr
examples/bin/hoop | diff - examples/hoop.expected
echo "ada gate: tests passed"
