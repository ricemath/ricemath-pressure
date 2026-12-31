step "Lint: tools/lint.sh in a temporary repository with a false linter"
LT=$(mktemp -d)
mkdir -p "$LT/bin" "$LT/repo/tools" "$LT/repo/capi/include" "$LT/repo/cobol"
# The false linters answer with the word in the file $LT/answer.
for tool in cc c++ cobc; do
    printf '#!/bin/sh\n[ "$(cat "%s/answer")" = ok ]\n' "$LT" >"$LT/bin/$tool"
    chmod +x "$LT/bin/$tool"
done
cp tools/lint.sh "$LT/repo/tools/lint.sh"
echo ok >"$LT/answer"
(
    cd "$LT/repo"
    git init -q .
    git config user.email lint@example.invalid
    git config user.name lint
    : >capi/a.c
    : >cobol/a.cob
    git add -A
    git commit -q -m start
    git update-ref refs/remotes/origin/main HEAD
    run() { PATH="$LT/bin:$PATH" sh tools/lint.sh "$@" 2>&1; }
    # A clean branch names no language.
    [ -z "$(run | grep -v '^$')" ] || { echo "lint test: a clean branch names a language" >&2; exit 1; }
    # A new file that is not in git: only its language.
    : >capi/b.c
    out=$(run)
    case "$out" in *"capi is done"*) ;; *) echo "lint test: capi not linted" >&2; exit 1 ;; esac
    case "$out" in *cobol*) echo "lint test: cobol linted without a change" >&2; exit 1 ;; esac
    # A finding: exit 1 and the language is named.
    echo bad >"$LT/answer"
    if out=$(run); then echo "lint test: a finding did not fail" >&2; exit 1; fi
    case "$out" in *"lint: capi has findings"*) ;; *) echo "lint test: language not named" >&2; exit 1 ;; esac
    # A tool that is not installed (the shell answers 127) fails.
    printf '#!/bin/sh\nexit 127\n' >"$LT/bin/cc"
    echo ok >"$LT/answer"
    if run capi >/dev/null; then echo "lint test: a missing tool passed" >&2; exit 1; fi
)
rm -rf "$LT"
