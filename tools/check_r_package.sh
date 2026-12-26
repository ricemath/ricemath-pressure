#!/bin/sh
# Installs the R package ricemathpressure (folder r/) into a temporary library and runs its testthat tests.
# It needs the C library from `cargo build -p ricemath-pressure-capi` (target/debug). A missing Rscript is an error.
set -eu
cd "$(dirname "$0")/.."
ROOT=$(pwd)
if ! command -v Rscript >/dev/null 2>&1; then
    echo "check_r_package: Rscript not found" >&2
    exit 1
fi
LIB_A="$ROOT/target/debug/libricemath_pressure_capi.a"
if [ ! -f "$LIB_A" ]; then
    echo "check_r_package: missing $LIB_A; build ricemath-pressure-capi first" >&2
    exit 1
fi
python3 -I tools/gen_r_functions.py --check
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/lib" "$TMP/src"
cp -R r/. "$TMP/src/"
export RM_R_CAPI_INCLUDE="$ROOT/capi/include"
export RM_R_CAPI_LIB="$LIB_A"
export RM_R_REPO_ROOT="$ROOT"
export RM_R_LIB="$TMP/lib"
# The tests set their own variables; none of these may reach the package.
unset RICEMATH_CONFIG
R CMD INSTALL --no-docs --library="$TMP/lib" "$TMP/src" >"$TMP/install.log" 2>&1 || { cat "$TMP/install.log" >&2; exit 1; }
cd "$TMP/src/tests"
R_LIBS="$TMP/lib" Rscript -e 'library(testthat); library(ricemathpressure); res <- test_dir("testthat", reporter = "summary", stop_on_failure = TRUE, package = "ricemathpressure", load_package = "installed")'
echo "== r/README.md: the first line is the mark; each r block runs"
head -n 1 "$ROOT/r/README.md" | grep -qx '<!-- user-page -->' || { echo "check_r_package: r/README.md lacks the user-page mark" >&2; exit 1; }
awk '/^```r$/{on=1; next} /^```$/{on=0} on' "$ROOT/r/README.md" >"$TMP/readme.R"
(cd "$TMP" && R_LIBS="$TMP/lib" Rscript readme.R >"$TMP/readme.out") || { cat "$TMP/readme.out" >&2; exit 1; }
cat "$TMP/readme.out"
echo "R package: tests passed"
