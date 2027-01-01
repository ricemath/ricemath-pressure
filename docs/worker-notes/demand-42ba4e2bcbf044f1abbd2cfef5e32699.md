# Worker notes: deconflict tools/gate.d/64-language-gate-tools.sh

- Only conflicted file: tools/gate.d/64-language-gate-tools.sh.
- Branch side: added the pipefail-detection block at the end; kept the case-based tool check.
- dev-001 side: added the `/bin/sh` comment line at top; replaced the check with an exact-line `grep -Fxq` match.
- Resolution: keep the comment, the pipefail block, and dev-001's stricter exact-line check.
- Verified: no conflict markers remain; `sh -n` passes.
- Not committed by me: the launcher commits the resolved tree (per the context pack).
