#!/bin/sh
# Build the Ada crate with all warnings as errors and run the AUnit tests.
# A missing tool is an error, never a skip.
set -eu
cd "$(dirname "$0")"
for tool in gprbuild gnatmake; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ada/gate.sh: missing tool: $tool" >&2
        exit 1
    fi
done
if [ -z "${AUNIT_DIR:-}" ]; then
    AUNIT_DIR=$(ls -d "$HOME"/.local/share/alire/builds/aunit_*/*/ 2>/dev/null | head -n 1 || true)
fi
if [ -z "$AUNIT_DIR" ] || [ ! -f "$AUNIT_DIR/lib/gnat/aunit.gpr" ]; then
    echo "ada/gate.sh: missing AUnit (set AUNIT_DIR to its folder)" >&2
    exit 1
fi
GPR_PROJECT_PATH="$AUNIT_DIR/lib/gnat:${GPR_PROJECT_PATH:-}"
export GPR_PROJECT_PATH
gprbuild -q -P ricemath_pressure.gpr -p
gprbuild -q -P tests/tests.gpr -p
./tests/bin/test_main
