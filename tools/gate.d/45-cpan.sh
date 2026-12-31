#!/bin/sh
set -eu
printf '\n== Perl: CPAN archive outside the repository\n'
ROOT=$(pwd)
python3 -I tools/gen_perl.py --check
CPAN_TEMP=$(mktemp -d)
# Only the files named by MANIFEST enter the build directory.
mkdir -p "$CPAN_TEMP/build" "$CPAN_TEMP/unpacked"
(cd perl && tar -cf - -T MANIFEST) | (cd "$CPAN_TEMP/build" && tar -xf -)
(
    cd "$CPAN_TEMP/build"
    perl Makefile.PL
    make distcheck
    make dist
)
set -- "$CPAN_TEMP"/build/Math-RiceMath-Pressure-*.tar.gz
[ "$#" -eq 1 ] && [ -f "$1" ] || { echo 'expected one CPAN archive' >&2; exit 1; }
tar -xzf "$1" -C "$CPAN_TEMP/unpacked"
set -- "$CPAN_TEMP"/unpacked/Math-RiceMath-Pressure-*
[ "$#" -eq 1 ] && [ -d "$1" ] || { echo 'expected one unpacked distribution' >&2; exit 1; }
case $(uname -s) in
    Darwin) LIBRARY=libricemath_pressure_capi.dylib ;;
    MINGW*|MSYS*|CYGWIN*) LIBRARY=ricemath_pressure_capi.dll ;;
    *) LIBRARY=libricemath_pressure_capi.so ;;
esac
RICEMATH_PRESSURE_LIB="$ROOT/target/debug/$LIBRARY"
[ -f "$RICEMATH_PRESSURE_LIB" ] || { echo 'build ricemath-pressure-capi before the CPAN archive check' >&2; exit 1; }
export RICEMATH_PRESSURE_LIB
(
    cd "$1"
    perl Makefile.PL
    make test
)
printf 'CPAN archive tests passed outside the repository\n'
