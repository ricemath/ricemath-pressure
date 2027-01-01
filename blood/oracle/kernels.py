"""Emit the IPIO2 table of blood/pressure/math_rem_pio2_large.blood from the locked libm source.

Usage: python3 -I blood/oracle/kernels.py <libm src/math dir>
The table is read from rem_pio2_large.rs (64-bit variant); no value is typed by hand.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEMPLATE = ROOT / "blood/oracle/math_rem_pio2_large.blood.in"


def table(src: str) -> list[str]:
    """Return the hex words of the 690-entry table."""
    body = src.split("const IPIO2: [i32; 690] = [", 1)[1].split("];", 1)[0]
    return re.findall(r"0x[0-9A-F]{6}", body)


def main() -> None:
    """Write the Blood module from the template."""
    src = (Path(sys.argv[1]) / "rem_pio2_large.rs").read_text()
    items = table(src)
    assert len(items) == 690
    rows = ["    " + ", ".join(items[k : k + 9]) + "," for k in range(0, 690, 9)]
    text = TEMPLATE.read_text().replace("__IPIO2__", "\n".join(rows))
    (ROOT / "blood/pressure/math_rem_pio2_large.blood").write_text(text)


if __name__ == "__main__":
    main()
