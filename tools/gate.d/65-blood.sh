step "Blood native packages: policy, fresh tests, lint and bit replay"
command -v blood >/dev/null 2>&1 || { echo "ERROR: the tool blood is missing"; exit 1; }
node blood/policy.mjs prepare
node --test blood/contracts.mjs blood/gate.test.mjs blood/numerical.test.mjs
nice -n 10 cargo run --offline --locked --quiet -j 2 --example blood_table > target/blood/table.tsv

# Each compiler operation gets a new work copy with no .blood directory.
node blood/policy.mjs work
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood check)
node blood/policy.mjs work
if BLOOD_TEST_OUTPUT=$(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood test 2>&1); then
    printf '%s\n' "$BLOOD_TEST_OUTPUT"
else
    printf '%s\n' "$BLOOD_TEST_OUTPUT" >&2
    exit 1
fi
printf '%s\n' "$BLOOD_TEST_OUTPUT" | node blood/policy.mjs summary
node blood/policy.mjs work
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood lint)
node blood/policy.mjs work
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build check.main -o ../replay)
BLOOD_REPLAY_OUTPUT=$(target/blood/replay target/blood/table.tsv)
BLOOD_TABLE_LINES=$(wc -l < target/blood/table.tsv | tr -d '[:space:]')
if [ "$BLOOD_REPLAY_OUTPUT" != "Compared $BLOOD_TABLE_LINES lines" ]; then
    echo "ERROR: the Blood functions and the table have different line counts" >&2
    exit 1
fi
printf '%s\n' "$BLOOD_REPLAY_OUTPUT"
node --test blood/replay.mjs
node blood/policy.mjs coverage
node blood/policy.mjs work
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build example.main -o ../example)
target/blood/example | node blood/policy.mjs example
