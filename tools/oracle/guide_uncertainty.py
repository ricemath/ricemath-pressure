"""Generate rounded guide results from the defining hoop-stress equation (50 digits)."""

import re
import sys
from pathlib import Path

from mpmath import mp
from mpmath.ctx_mp_python import _mpf

mp.dps = 50
ROOT = Path(__file__).resolve().parents[2]


def main() -> None:
    """Replace example output markers with independently calculated wall and spread."""
    p, r, s, e = map(mp.mpf, ("2000000", "0.5", "138000000", "0.85"))

    def wall(p: _mpf, r: _mpf, s: _mpf, e: _mpf) -> _mpf:
        stress = mp.fmul(s, e)
        ratio = mp.fdiv(mp.fadd(stress, p), mp.fsub(stress, p))
        return mp.fmul(r, mp.fsub(mp.sqrt(ratio), 1))

    value = wall(p, r, s, e)
    variance = (mp.diff(lambda x: wall(x, r, s, e), p) * 100000) ** 2
    variance += (mp.diff(lambda x: wall(p, x, s, e), r) / 1000) ** 2
    result = " ".join(f"{float(mp.fmul(x, 1000)):.6f}" for x in (value, value, mp.sqrt(variance)))
    page = ROOT / "docs/guide/numbers-with-an-uncertainty.md"
    sheet = f"{float(value):.9f}\n{float(value):.9f} {float(mp.sqrt(variance)):.9f}"
    original = page.read_text(encoding="utf-8")
    nominal = f"wall = {float(mp.fmul(value, 1000)):.6f} mm\n"
    uncertain = (
        f"wall = {float(mp.fmul(value, 1000)):.6f} +/- {float(mp.sqrt(variance) * 1000):.6f} mm\n"
    )

    def output(match: re.Match[str]) -> str:
        language, code = match[1], match[2]
        if language == "rust":
            expected = uncertain if "cylinder_thickness_hoop_u" in code else nominal
        elif language == "python":
            expected = nominal + uncertain
        elif language in ("excel", "excel-xll"):
            expected = sheet + "\n"
        elif language == "fortran":
            expected = result.replace(" 0.", " .") + "\n"
        else:
            expected = result + "\n"
        return f"```{language}\n{code}```\n```text\n# output\n{expected}```"

    text = re.sub(
        r"```([a-z-]+)\n(.*?)```\n```text\n# output\n.*?```", output, original, flags=re.DOTALL
    )
    if "--check" in sys.argv:
        if text != original:
            message = "uncertainty guide: regenerate output with tools/oracle/guide_uncertainty.py"
            raise SystemExit(message)
    else:
        page.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    main()
