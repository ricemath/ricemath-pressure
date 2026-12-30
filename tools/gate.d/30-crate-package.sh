step "crate package: build the crate file, unpack it and run its tests"
nice -n 10 cargo package --locked --offline --no-verify --allow-dirty -j 2
CRATE_DIR=$(mktemp -d)
CRATE_VERSION=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)
tar -xzf "target/package/ricemath-pressure-$CRATE_VERSION.crate" -C "$CRATE_DIR"
(cd "$CRATE_DIR/ricemath-pressure-$CRATE_VERSION" && CARGO_TARGET_DIR="$CRATE_DIR/target" nice -n 10 cargo test --offline --locked -j 2)
