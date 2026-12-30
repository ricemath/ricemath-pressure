#!/usr/bin/env bash
# The gate of the Swift package: generated files, build (warnings are errors), XCTest tests, example.
set -euo pipefail
command -v swift >/dev/null 2>&1 || { echo "SKIPPED: Swift: swift is not installed, nothing was tested"; exit 0; }
cd "$(dirname "${BASH_SOURCE[0]}")/.."

echo "Swift: generated files"
python3 -I tools/gen_swift.py --check
if grep -q unsafeFlags swift/Package.swift; then
    echo "Swift: Package.swift has unsafeFlags" >&2
    exit 1
fi
if grep -q '<!-- package: in preparation -->' swift/README.md; then
    echo "Swift: the page still says that the package is in preparation" >&2
    exit 1
fi

echo "Swift: C library"
nice -n 10 cargo build --release --offline --locked -j 2 -p ricemath-pressure-capi
lib="$PWD/target/release"
test -f "$lib/libricemath_pressure_capi.so"
# The replay data is tests/data/*.tsv, which is in the repository; the tests read it by path.
mkdir -p target/swift
flags=(-Xswiftc -warnings-as-errors -Xlinker -L -Xlinker "$lib" -Xlinker -rpath -Xlinker "$lib")

echo "Swift: tests"
log="target/swift/test.log"
swift test --package-path swift --scratch-path "$PWD/target/swift" "${flags[@]}" 2>&1 | tee "$log"
count=$(sed -n 's/.*Executed \([0-9][0-9]*\) tests\{0,1\}.*/\1/p' "$log" | tail -n 1)
if [ -z "$count" ] || [ "$count" -lt 1 ]; then
    echo "Swift: no test was executed" >&2
    exit 1
fi
if grep -qi 'skipped' "$log"; then
    echo "Swift: a test was skipped" >&2
    exit 1
fi
if grep -q 'with [1-9][0-9]* failures' "$log"; then
    echo "Swift: a test failed" >&2
    exit 1
fi
echo "Swift: $count tests executed"

echo "Swift: example of the page"
swift build --package-path swift --scratch-path "$PWD/target/swift" "${flags[@]}" --product RiceMathPressureExample
target/swift/debug/RiceMathPressureExample > target/swift/example.out
python3 -I - <<'PY'
import re
import sys

page = open("swift/README.md", encoding="utf-8").read()
page = page[page.index("\n## Example\n") :]
code = re.search(r"```swift\n(.*?)```", page, re.DOTALL)
want = re.search(r"```text\n(.*?)```", page, re.DOTALL)
if not code or not want:
    sys.exit("Swift: the page has no example or no output")
main = "swift/Sources/RiceMathPressureExample/main.swift"
if code.group(1) != open(main, encoding="utf-8").read():
    sys.exit("Swift: the example of the page differs from " + main)
if want.group(1) != open("target/swift/example.out", encoding="utf-8").read():
    sys.exit("Swift: the output of the example differs from the output of the page")
print("Swift: the example and its output agree with the page")
PY
echo "Swift: ok"
