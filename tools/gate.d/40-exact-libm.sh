step "libm is exact in each Cargo.toml; pins, edge inputs, laws and names of the plain functions"
if grep -rn --include=Cargo.toml -E '^libm *=' . --exclude-dir=vendor --exclude-dir=target | grep -v '"=0.2.16"'; then
    echo "libm needs the version =0.2.16 in each Cargo.toml" >&2
    exit 1
fi
nice -n 10 cargo test --offline --locked -j 2 --test plain_api --test edge_inputs --test properties --test api_names
