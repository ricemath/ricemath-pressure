step "Parts list (SBOM) and pkg-config file of the C library"
SBOM_DIR=$(mktemp -d)
python3 -I tools/make_sbom.py ricemath-pressure-capi "$SBOM_DIR/capi.cdx.json"
python3 -I tools/make_sbom.py ricemath-pressure "$SBOM_DIR/crate.cdx.json"
python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); assert d["bomFormat"] == "CycloneDX" and d["components"]' "$SBOM_DIR/capi.cdx.json"
PKG_DIR="$SBOM_DIR/pkg"
mkdir -p "$PKG_DIR/include" "$PKG_DIR/lib"
cp capi/include/ricemath_pressure.h "$PKG_DIR/include/"
cp target/debug/libricemath_pressure_capi.so "$PKG_DIR/lib/"
python3 -I tools/c_pkg_config.py "$PKG_DIR" ricemath_pressure_capi
PKG_CONFIG_PATH="$PKG_DIR/lib/pkgconfig" pkg-config --cflags --libs ricemath_pressure_capi
# shellcheck disable=SC2046
cc -std=c99 -Wall -Wextra -Werror $(PKG_CONFIG_PATH="$PKG_DIR/lib/pkgconfig" pkg-config --cflags ricemath_pressure_capi) capi/examples/batch.c $(PKG_CONFIG_PATH="$PKG_DIR/lib/pkgconfig" pkg-config --libs ricemath_pressure_capi) -Wl,-rpath,"$PKG_DIR/lib" -o "$PKG_DIR/batch"
"$PKG_DIR/batch" | diff - capi/examples/batch.expected
