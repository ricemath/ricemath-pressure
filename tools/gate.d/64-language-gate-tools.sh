#!/bin/sh
set -eu

mkdir -p target/language-gate-tools/bin
for name in bash dirname readlink; do
    ln -sf "$(command -v "$name")" "target/language-gate-tools/bin/$name"
done
path="$PWD/target/language-gate-tools/bin"

for entry in "kotlin/gate.sh kotlinc" "php/gate.sh php" "swift/gate.sh swift" "vb/gate.sh dotnet"; do
    script=${entry% *}
    tool=${entry##* }
    set +e
    output=$(PATH="$path" bash "$script" 2>&1)
    status=$?
    set -e
    if [ "$status" -ne 1 ]; then
        echo "language gate tool check failed: $script (status $status)" >&2
        echo "$output" >&2
        exit 1
    fi
    case "$output" in
        *"MISSING TOOL: $tool"*) ;;
        *)
        echo "language gate tool check failed: $script (status $status)" >&2
        echo "$output" >&2
        exit 1
        ;;
    esac
done

if grep -n 'S[K]IPPED' kotlin/gate.sh php/gate.sh swift/gate.sh vb/gate.sh; then
    echo "language gate script contains a skipped-tool check" >&2
    exit 1
fi


# Detect pipefail in sourced parts without putting the searched word on this line.
if grep -nE '^[[:space:]]*set[[:space:]].*pipe[f]ail' tools/gate.d/[0-9][0-9]-*.sh; then
    echo "a sourced gate part uses a non-POSIX shell option" >&2
    exit 1
fi

echo "Language gate missing-tool checks: ok"
