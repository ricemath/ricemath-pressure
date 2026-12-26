#!/bin/sh
# Ada library: build with all warnings as errors, run the AUnit tests, and run the example of README.md.
# A missing required tool is an error. Run from any directory. All steps are offline.
set -eu
cd "$(dirname "$0")"
for tool in gnatmake gprbuild; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
nice -n 10 gprbuild -p -P ricemath_pressure.gpr -j2 -q
# The tests need the AUnit project (aunit.gpr); gprbuild stops with an error when it is missing.
nice -n 10 gprbuild -p -P tests/ricemath_pressure_tests.gpr -j2 -q
tests/obj/test_runner
nice -n 10 gprbuild -p -P examples/examples.gpr -j2 -q
examples/obj/readme_example | diff - examples/readme_example.expected
