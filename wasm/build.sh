#!/bin/sh
# Builds the wasm module and the npm package files. A missing target is an error.
set -eu
cd "$(dirname "$0")/.."
export CARGO_NET_OFFLINE=true
export RUSTUP_AUTO_INSTALL=0
export PATH="$HOME/.cargo/bin:$PATH"
if ! rustup target list --installed | grep -qx wasm32-unknown-unknown; then
    echo "wasm/build.sh: missing Rust target: wasm32-unknown-unknown" >&2
    exit 1
fi
nice -n 10 cargo build --offline --locked -j 2 -p ricemath-pressure-wasm --release --target wasm32-unknown-unknown
cp target/wasm32-unknown-unknown/release/ricemath_pressure_wasm.wasm wasm/ricemath_pressure.wasm
cp wasm/ricemath_pressure.wasm wasm/js/ricemath_pressure.wasm
cp LICENSE-MIT LICENSE-APACHE NOTICE wasm/js/
echo "wasm/ricemath_pressure.wasm: $(wc -c < wasm/ricemath_pressure.wasm) bytes"
