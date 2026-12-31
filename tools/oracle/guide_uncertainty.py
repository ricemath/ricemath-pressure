"""Generate rounded guide results from the defining hoop-stress equation (50 digits)."""

import re
from pathlib import Path

from mpmath import mp

mp.dps = 50
ROOT = Path(__file__).resolve().parents[2]


def main() -> None:
    """Replace example output markers with independently calculated wall and spread."""
    p, r, s, e = map(mp.mpf, ("2000000", "0.5", "138000000", "0.85"))

    def wall(p: mp.mpf, r: mp.mpf, s: mp.mpf, e: mp.mpf) -> mp.mpf:
        return r * (mp.sqrt((s * e + p) / (s * e - p)) - 1)

    value = wall(p, r, s, e)
    variance = (mp.diff(lambda x: wall(x, r, s, e), p) * 100000) ** 2
    variance += (mp.diff(lambda x: wall(p, x, s, e), r) / 1000) ** 2
    result = " ".join(f"{float(x * 1000):.6f}" for x in (value, value, mp.sqrt(variance)))
    page = ROOT / "docs/guide/numbers-with-an-uncertainty.md"
    sheet = f"{float(value):.9f}\n{float(value):.9f} {float(mp.sqrt(variance)):.9f}"
    text = page.read_text()
    fortran = result.replace(" 0.", " .")
    text = re.sub(
        r"(```fortran\n.*?```\n```text\n# output\n).*?(```)",
        lambda m: m[1] + fortran + "\n" + m[2],
        text,
        flags=re.DOTALL,
    )
    page.write_text(text.replace("SHEET_ORACLE", sheet).replace("ORACLE", result), encoding="utf-8")


if __name__ == "__main__":
    main()
