#!/bin/sh
# All checks are offline. Run from any directory.
set -eu
step() { printf '\n== %s\n' "$1"; }
cd "$(dirname "$0")/.."
# A review names the base commit of the change: the steps of the languages that the change does not
# touch are left out first. When a step of this shorter gate fails, the whole gate decides.
if [ "$#" -eq 0 ] && [ -n "${SKYBUILD_REVIEW_BASE:-}" ]; then
  mkdir -p target
  if python3 -I tools/gate_scope.py target/gate-scoped.sh; then
    SCOPED=$(cat target/gate-scoped.sh)
    if env -u SKYBUILD_REVIEW_BASE sh -c "$SCOPED" "$PWD/tools/gate.sh"; then exit 0; fi
    printf '\n== A step of the shorter gate failed: the whole gate runs now\n'
  fi
  unset SKYBUILD_REVIEW_BASE
fi
export CARGO_NET_OFFLINE=true
export RUSTUP_AUTO_INSTALL=0
JS_TOOLS="${RICEMATH_JS_TOOLS:-$HOME/.local/share/ricemath-js-tools}"
export PATH="$JS_TOOLS/node_modules/.bin:$HOME/.local/bin:$PATH"
export RICEMATH_JS_TOOLS="$JS_TOOLS"
export PATH="$HOME/.cargo/bin:$PATH"
export PERL5LIB="$HOME/perl5/lib/perl5${PERL5LIB:+:$PERL5LIB}"
export PATH="$HOME/perl5/bin:$PATH"
step "Checks: functions and exact numbers"
python3 -I tools/check_spec_functions.py
python3 -I tools/check_exact_numbers.py --self-test
python3 -I tools/check_exact_numbers.py
step "Made files: C API"
python3 -I tools/gen_capi.py --check
step "Python: generated files"
python3 -I tools/gen_python_functions.py --check
python3 -I tools/gen_python_describe.py --check
step "Made files: third party notices"
python3 -I tools/third_party_notices.py --check
python3 -I tools/parts.py --write
python3 -I tools/parts.py --check
step "Python: public types are complete (pyright --verifytypes)"
if ! command -v pyright >/dev/null 2>&1; then
    echo "gate: missing tool: pyright" >&2
    exit 1
fi
PYTHONPATH=python pyright --verifytypes pyrmathpressure --ignoreexternal >/dev/null
step "Excel: generated files"
python3 -I tools/gen_excel.py --check
step "Perl: generated files"
python3 -I tools/gen_perl.py --check
step "R: generated files"
python3 -I tools/gen_r_functions.py --check
step "Made files: pages and tables"
python3 -I tools/gen_pages.py --check
python3 -I tools/check_pages.py --self-test
python3 -I tools/check_pages.py
python3 -I tools/check_table_cells.py --self-test
python3 -I tools/check_table_cells.py
step "crate package: file list and size"
python3 -I - <<'EOF'
"""crates.io package: only the crate files, the required files, and a small archive."""
import os
import subprocess
import sys
import tarfile
import tempfile

ALLOWED = {"Cargo.toml", "Cargo.toml.orig", "Cargo.lock", ".cargo_vcs_info.json", "README.md",
           "LICENSE-MIT", "LICENSE-APACHE", "NOTICE", "PROVENANCE.md", "CHANGELOG.md",
           "CITATION.cff"}
REQUIRED = ("Cargo.toml", "README.md", "LICENSE-MIT", "LICENSE-APACHE", "src/lib.rs")
LIMIT = 5000000
try:
    run = subprocess.run(["cargo", "package", "--list", "--allow-dirty", "--offline"],
                         capture_output=True, text=True)
except OSError as error:
    sys.exit(f"crates.io package: cargo package --list failed: {error}")
if run.returncode != 0:
    sys.exit("crates.io package: cargo package --list failed:\n" + run.stderr)
paths = [line.strip() for line in run.stdout.splitlines() if line.strip()]
bad = [p for p in paths if p not in ALLOWED and not p.startswith(("src/", "tests/", "examples/"))]
if bad:
    sys.exit("crates.io package: path not allowed in the package: " + ", ".join(bad))
missing = [p for p in REQUIRED if p not in paths]
if missing:
    sys.exit("crates.io package: required file not in the package: " + ", ".join(missing))
handle, archive = tempfile.mkstemp(suffix=".tar.gz")
os.close(handle)
try:
    with tarfile.open(archive, "w:gz") as tar:
        for p in paths:
            source = "Cargo.toml" if p == "Cargo.toml.orig" else p
            if os.path.isfile(source):
                tar.add(source, arcname=p)
    size = os.path.getsize(archive)
finally:
    os.remove(archive)
if size > LIMIT:
    sys.exit(f"crates.io package: archive is {size} bytes, more than {LIMIT}")
print(f"crates.io package: {len(paths)} files, {size} bytes")
EOF
step "crate package: tests run in the unpacked package (no python3, node or git)"
python3 -I - <<'EOF2'
import glob, os, re, shutil, subprocess, sys, tarfile, tempfile
root = os.getcwd()
run = subprocess.run(["cargo", "package", "--no-verify", "--allow-dirty", "--offline"], capture_output=True, text=True)
if run.returncode != 0:
    sys.exit("package test: cargo package failed:\n" + run.stderr)
crates = glob.glob(os.path.join(root, "target", "package", "ricemath-pressure-*.crate"))
if len(crates) != 1:
    sys.exit("package test: expected exactly one .crate file, found %d" % len(crates))
work = tempfile.mkdtemp(prefix="pkgtest-")
try:
    unpack = os.path.join(work, "unpacked")
    bindir = os.path.join(work, "bin")
    os.makedirs(unpack)
    os.makedirs(bindir)
    with tarfile.open(crates[0]) as tar:
        tar.extractall(unpack, filter="data")
    for tool in ("cargo", "rustc", "cc", "gcc", "ld", "as", "ar"):
        found = shutil.which(tool)
        if found:
            os.symlink(found, os.path.join(bindir, tool))
    for tool in ("python3", "node", "git"):
        path = os.path.join(bindir, tool)
        with open(path, "w") as f:
            f.write("#!/bin/sh\necho '%s is not available in the package test' >&2\nexit 127\n" % tool)
        os.chmod(path, 0o755)
    env = dict(os.environ, PATH=bindir, CARGO_TARGET_DIR=os.path.join(root, "target", "package-test"))
    folder = glob.glob(os.path.join(unpack, "ricemath-pressure-*"))[0]
    test = subprocess.run([shutil.which("cargo"), "test", "--offline"], cwd=folder, env=env, capture_output=True, text=True)
    if test.returncode != 0:
        print(test.stdout)
        print(test.stderr)
        sys.exit("package test: cargo test failed in the unpacked package")
    total = sum(int(n) for n in re.findall(r"test result: ok\. (\d+) passed", test.stdout))
    print("package test: %d tests passed" % total)
    if total == 0:
        sys.exit("package test: no test ran")
finally:
    shutil.rmtree(work, ignore_errors=True)
EOF2
step "Lint: tables, unsafe policy, exceptions, ruff"
python3 -I tools/lint/check_lints.py
if ! command -v ruff >/dev/null 2>&1; then
    echo "gate: missing tool: ruff" >&2
    exit 1
fi
ruff check --no-cache --config tools/lint/ruff-baseline.toml tools tests
step "cargo fmt: format check"
nice -n 10 cargo fmt --all --check
step "cargo clippy: workspace"
nice -n 10 cargo clippy --offline --locked -j 2 --workspace --all-targets -- -D warnings
step "Build: C library for the later steps"
nice -n 10 cargo build --offline --locked -j 2 -p ricemath-pressure-capi
step "cargo test: workspace"
nice -n 10 cargo test --offline --locked -j 2 --workspace
step "R: package, install into a temporary library and run testthat (a missing Rscript is an error)"
sh tools/check_r_package.sh
step "C library: smoke test build"
SMOKE=$(mktemp -d)
cc -std=c99 -Wall -Wextra -Werror -Icapi/include capi/tests/smoke.c target/debug/libricemath_pressure_capi.a -lpthread -ldl -lm -o "$SMOKE/smoke"
step "C library: example, the output is compared with capi/examples/batch.expected"
cc -std=c99 -Wall -Wextra -Werror -Icapi/include capi/examples/batch.c target/debug/libricemath_pressure_capi.a -lpthread -ldl -lm -o "$SMOKE/batch"
"$SMOKE/batch" | diff - capi/examples/batch.expected
step "SIMD: capi with the simd feature"
nice -n 10 cargo test --offline --locked -j 2 -p ricemath-pressure-capi --features simd --test batch
step "C library: smoke test run"
"$SMOKE/smoke"
step "no_std: default features off"
nice -n 10 cargo build --offline --locked -j 2 --no-default-features
step "no_std: microcontroller, the library builds without the standard library"
if ! rustup target list --installed | grep -qx thumbv7em-none-eabihf; then
    echo "gate: missing Rust target: thumbv7em-none-eabihf" >&2
    exit 1
fi
nice -n 10 cargo build --offline --locked -j 2 -p ricemath-pressure --no-default-features --target thumbv7em-none-eabihf
nice -n 10 cargo build --offline --locked -j 2 -p ricemath-pressure --no-default-features --features simd --target thumbv7em-none-eabihf
step "WebAssembly: build, host tests, Node replay of the reference rows and config cases"
if ! command -v node >/dev/null 2>&1; then
    echo "gate: missing tool: node" >&2
    exit 1
fi
sh wasm/build.sh
nice -n 10 cargo test --offline --locked -j 2 -p ricemath-pressure-wasm
node wasm/node/replay.mjs
step "WebAssembly: JavaScript package, generated files and licences"
if ! command -v tsc >/dev/null 2>&1; then
    echo "gate: missing tool: tsc" >&2
    exit 1
fi
python3 -I tools/gen_js.py --check
cmp LICENSE-MIT wasm/js/LICENSE-MIT
cmp LICENSE-APACHE wasm/js/LICENSE-APACHE
cmp NOTICE wasm/js/NOTICE
cmp NOTICE go/NOTICE
step "Python: wheel, LICENSE-MIT, LICENSE-APACHE and NOTICE equal the root files"
WHEEL_DIR="$PWD/target/wheel-licences"
rm -rf "$WHEEL_DIR"
mkdir -p "$WHEEL_DIR"
cp LICENSE-MIT LICENSE-APACHE NOTICE python/
WHEEL_RC=0
(cd python && python3 -I -c 'import sys; from setuptools import build_meta; print(build_meta.build_wheel(sys.argv[1]))' "$WHEEL_DIR" >/dev/null) || WHEEL_RC=$?
rm -f python/LICENSE-MIT python/LICENSE-APACHE python/NOTICE
rm -rf python/build python/pyrmathpressure.egg-info python/*.egg-info
if [ "$WHEEL_RC" -ne 0 ]; then
    echo "gate: the wheel build failed" >&2
    exit 1
fi
python3 -I - "$WHEEL_DIR" <<'EOF'
"""The wheel has its licence files, and each one equals the root file."""
import glob
import sys
import zipfile
from pathlib import Path

wheels = glob.glob(sys.argv[1] + "/*.whl")
if len(wheels) != 1:
    sys.exit(f"wheel: expected one wheel, found {len(wheels)}")
archive = zipfile.ZipFile(wheels[0])
for name in ("LICENSE-MIT", "LICENSE-APACHE", "NOTICE"):
    members = [m for m in archive.namelist() if m.endswith(".dist-info/licenses/" + name)]
    if len(members) != 1:
        sys.exit(f"wheel: {name} is in the wheel {len(members)} times, expected once")
    if archive.read(members[0]) != Path(name).read_bytes():
        sys.exit(f"wheel: {name} in the wheel differs from the root file")
print("wheel: LICENSE-MIT, LICENSE-APACHE and NOTICE equal the root files")
EOF
rm -rf "$WHEEL_DIR"
step "WebAssembly: JavaScript package, types (tsc strict), Node tests, README example"
tsc -p wasm/js
node --test wasm/js/test/package.test.mjs
node wasm/js/test/readme.mjs
step "C#: generated files, format, build (warnings are errors), tests"
if ! command -v dotnet >/dev/null 2>&1; then
    echo "gate: missing tool: dotnet" >&2
    exit 1
fi
python3 -I tools/gen_csharp.py --check
dotnet format csharp/tests/Ricemath.Pressure.Tests.csproj --verify-no-changes --exclude csharp/generated
dotnet build csharp/tests/Ricemath.Pressure.Tests.csproj -warnaserror --nologo -v q
RICEMATH_PRESSURE_LIB="$PWD/target/debug/libricemath_pressure_capi.so" dotnet run --no-build --project csharp/tests
step "MATLAB: package, generated files, MEX build, Octave tests, user page"
for tool in octave mkoctfile; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
python3 -I tools/gen_matlab.py --check
grep -q '<!-- user-page -->' matlab/README.md
MEXDIR=$(mktemp -d)
ROOT=$(pwd)
(cd "$MEXDIR" && mkoctfile --mex -Wall -I"$ROOT/capi/include" "$ROOT/matlab/src/ricemath_pressure_mex.c" "$ROOT/target/debug/libricemath_pressure_capi.a" -lpthread -ldl -lm -o "$MEXDIR/ricemath_pressure_mex.mex")
octave --no-gui --norc --eval "addpath('$MEXDIR'); addpath('$ROOT/matlab'); addpath('$ROOT/matlab/tests'); run_tests"
octave --no-gui --norc --eval "addpath('$MEXDIR'); addpath('$ROOT/matlab'); run('$ROOT/matlab/tests/readme_example.m')" | diff - matlab/tests/readme_example.expected
step "Excel: package, generated files, tsc strict, eslint, Node tests"
for tool in tsc eslint; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
cmp LICENSE-MIT excel/LICENSE-MIT
cmp LICENSE-APACHE excel/LICENSE-APACHE
tsc -p excel --typeRoots "$JS_TOOLS/node_modules/@types"
eslint -c excel/eslint.config.mjs excel/src excel/generated excel/test
node --test excel/test/excel.test.ts
node excel/test/readme.ts
step "COBOL: generated files, GnuCOBOL tests (replay, settings, uncertain, invalid input, coverage)"
if ! command -v cobc >/dev/null 2>&1; then
    echo "gate: missing tool: cobc" >&2
    exit 1
fi
python3 -I tools/gen_cobol.py --check
python3 -I tools/check_cobol_readme.py
COBOL_OUT=$(mktemp -d)
for t in replay settings uncertain invalid coverage; do
    cobc -x -Wall -Werror -fstatic-call -I cobol/copy -I cobol/generated -Icapi/include \
        -o "$COBOL_OUT/test_$t" "cobol/tests/test_$t.cob" cobol/generated/rm_cobol_u.c \
        target/debug/libricemath_pressure_capi.a -lpthread -ldl -lm
    "$COBOL_OUT/test_$t"
done
step "Fortran: package, generated files, build with -std=f2018 -Wall -Wextra -Werror, tests"
for tool in gfortran fpm perl prove perlcritic perltidy; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
python3 -I tools/gen_fortran.py --check
(cd fortran && fpm test --flag "-std=f2018 -Wall -Wextra -Werror" --link-flag "-L$PWD/../target/debug -Wl,-rpath,$PWD/../target/debug")
step "Perl: package, tools, perlcritic, perltidy, prove"
if ! perl -MFFI::Platypus -MTest2::V0 -e1 2>/dev/null; then
    echo "gate: missing Perl module: FFI::Platypus or Test2::V0" >&2
    exit 1
fi
(
    cd perl
    perlcritic --profile .perlcriticrc lib t/lib Makefile.PL
    perlcritic --profile .perlcriticrc --exclude Modules:: t/*.t
    # The generated file is not formatted by hand; the other files must equal their perltidy output.
    for f in lib/Math/RiceMath/Pressure.pm lib/Math/RiceMath/Pressure/Error.pm lib/Math/RiceMath/Pressure/Settings.pm \
        t/*.t t/lib/PressureTest.pm Makefile.PL; do
        perltidy --profile=.perltidyrc -st "$f" | cmp -s - "$f" || { echo "gate: perltidy differs: perl/$f" >&2; exit 1; }
    done
    prove -l t
)
step "Java: package, tools, generated files, javac -Werror, javadoc doclint, tests"
for tool in java javac javadoc x86_64-w64-mingw32-gcc x86_64-w64-mingw32-objdump go golangci-lint; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
python3 -I tools/gen_java.py --check
JAVA_OUT=$(mktemp -d)
JAVA_SOURCES=$(find java/src java/generated java/test java/examples -name '*.java')
# shellcheck disable=SC2086
javac --release 22 -Xlint:all -Werror -d "$JAVA_OUT" $JAVA_SOURCES
javadoc --release 22 -Xdoclint:all -Werror -quiet -d "$JAVA_OUT/doc" -sourcepath java/src:java/generated -subpackages com.ricemath.pressure
for t in Replay Coverage Errors Settings Threads Example; do
    java --enable-native-access=ALL-UNNAMED -cp "$JAVA_OUT" "com.ricemath.pressure.${t}Test"
done
step "XLL: generated files, Windows build (mingw), exports, registration text, host replay"
python3 -I tools/gen_excel_xll.py --check
sh excel-xll/build.sh
target/excel-xll/replay .
python3 -I tools/check_excel_xll_readme.py
step "Go: library, gofmt, go vet, golangci-lint, go test -race"
for tool in go golangci-lint; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
python3 -I tools/gen_go_forms.py --check
if [ -n "$(gofmt -l go)" ]; then
    echo "gate: gofmt differs in go/" >&2
    exit 1
fi
(cd go && go vet ./... && golangci-lint run --config .golangci.yml ./... && go test -race -count=1 ./...)
step "Ada: library, build (warnings are errors), AUnit tests"
for tool in gprbuild gnatmake; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "gate: missing tool: $tool" >&2
        exit 1
    fi
done
python3 -I tools/gen_ada_settings.py --check
grep -q '<!-- user-page -->' ada/README.md
sh ada/gate.sh
step "cargo doc: workspace"
RUSTDOCFLAGS="-D warnings" nice -n 10 cargo doc --offline --locked -j 2 --no-deps
step "Kotlin: package tests"
if [ -f kotlin/gate.sh ]; then bash kotlin/gate.sh; else echo "Kotlin: no kotlin/gate.sh, the package is in preparation"; fi
step "PHP: package tests"
if [ -f php/gate.sh ]; then bash php/gate.sh; else echo "PHP: no php/gate.sh, the package is in preparation"; fi
step "Swift: package tests"
if [ -f swift/gate.sh ]; then bash swift/gate.sh; else echo "Swift: no swift/gate.sh, the package is in preparation"; fi
step "Visual Basic: package tests"
if [ -f vb/gate.sh ]; then bash vb/gate.sh; else echo "Visual Basic: no vb/gate.sh, the package is in preparation"; fi
# A step of a task is a file of its own: tools/gate.d/NN-WRITER.sh, in the order of the numbers. It runs in a shell of its own.
for part in tools/gate.d/[0-9][0-9]-*.sh; do
    [ -f "$part" ] || continue
    (. "./$part")
done
printf '\nGATE GREEN\n'
