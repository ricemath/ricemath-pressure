#!/bin/sh
# Builds the add-in for Windows (mingw cross compiler) into target/excel-xll/ricemath_pressure.xll,
# and checks its exports against the registration text of the host test program.
# A missing tool is an error. Usage: sh excel-xll/build.sh   (run from the repository root; offline)
set -eu
cd "$(dirname "$0")/.."
export PATH="$HOME/.cargo/bin:$PATH"
CC=x86_64-w64-mingw32-gcc
OBJDUMP=x86_64-w64-mingw32-objdump
for tool in "$CC" "$OBJDUMP"; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "excel-xll: missing tool: $tool" >&2
        exit 1
    fi
done
if ! rustup target list --installed | grep -qx x86_64-pc-windows-gnu; then
    echo "excel-xll: missing Rust target: x86_64-pc-windows-gnu" >&2
    exit 1
fi
OUT=target/excel-xll
mkdir -p "$OUT"
nice -n 10 cargo build --offline --locked -j 2 -p ricemath-pressure-capi --target x86_64-pc-windows-gnu
LIB=target/x86_64-pc-windows-gnu/debug/libricemath_pressure_capi.a
"$CC" -shared -std=c99 -Wall -Wextra -Werror -Icapi/include -Iexcel-xll/src \
    excel-xll/src/rmx.c excel-xll/src/rmx_settings.c excel-xll/src/addin.c "$LIB" -lws2_32 -luserenv -lntdll -lbcrypt -lsynchronization -lkernel32 \
    -static-libgcc -o "$OUT/ricemath_pressure.xll"
# Host test program (same code of the add-in) and its registration text.
cc -std=c99 -D_POSIX_C_SOURCE=200809L -Wall -Wextra -Werror -Icapi/include -Iexcel-xll/src \
    excel-xll/src/rmx.c excel-xll/src/rmx_settings.c excel-xll/tests/replay.c target/debug/libricemath_pressure_capi.a \
    -lpthread -ldl -lm -o "$OUT/replay"
"$OUT/replay" . --registration > "$OUT/registration.tsv"
"$OBJDUMP" -p "$OUT/ricemath_pressure.xll" | awk '/Export Address Table|\[Ordinal\/Name Pointer\]/{on=1} on && $NF ~ /^(rmx_x_|xlAuto)/ {print $NF}' | sort -u > "$OUT/exports.txt"
cut -f1 "$OUT/registration.tsv" | sort -u > "$OUT/wanted.txt"
echo xlAutoOpen >> "$OUT/wanted.txt"
echo xlAutoClose >> "$OUT/wanted.txt"
echo xlAutoFree12 >> "$OUT/wanted.txt"
sort -u "$OUT/wanted.txt" -o "$OUT/wanted.txt"
if ! diff "$OUT/wanted.txt" "$OUT/exports.txt"; then
    echo "excel-xll: the exports of the .xll differ from the registration text" >&2
    exit 1
fi
# Each registration line: a type text with one Q for the result and one for each argument.
awk -F'\t' '{ n = split($4, a, ","); if (length($2) != n + 1 || $2 !~ /^Q+$/) { print "bad registration: " $1; bad = 1 } } END { exit bad }' "$OUT/registration.tsv"
echo "excel-xll: $(wc -l < "$OUT/registration.tsv") functions registered and exported"
