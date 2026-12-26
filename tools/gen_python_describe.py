"""Writes python/pyrmathpressure/_describe_data.py (unit and citation of each setting) from spec/constants.tsv.
Run: python3 -I tools/gen_python_describe.py          (write)
     python3 -I tools/gen_python_describe.py --check  (fail when the file differs; used by tools/gate.sh)"""

import os
import pathlib
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "spec", "constants.tsv")
OUT = os.path.join(ROOT, "python", "pyrmathpressure", "_describe_data.py")


def build():
    sets = {}
    with open(SOURCE, encoding="utf-8") as f:
        rows = [line.rstrip("\n").split("\t") for line in f if line.strip() and not line.startswith("#")]
    for set_name, field, _value, _sd, unit, source, locator, *_note in rows[1:]:
        sets.setdefault(set_name, {})[field] = (unit, f"{source}, {locator}" if locator else source)
    lines = [
        '"""Unit and citation of each setting. Written by tools/gen_python_describe.py from spec/constants.tsv. Do not edit."""',
        "",
        "from __future__ import annotations",
        "",
        "# set name -> key (group.field) -> (unit, citation)",
        "SETS: dict[str, dict[str, tuple[str, str]]] = {",
    ]
    for name, fields in sets.items():
        lines.append(f"    {name!r}: {{")
        for field, (unit, cite) in fields.items():
            lines.append(f"        {'constants.' + field!r}: ({unit!r}, {cite!r}),")
        lines.append("    },")
    lines += ["}", ""]
    return "\n".join(lines)


def main():
    text = build()
    if "--check" in sys.argv:
        try:
            current = pathlib.Path(OUT).read_text(encoding="utf-8")
        except OSError:
            current = None
        if current != text:
            sys.exit("gen_python_describe: _describe_data.py is out of date; run tools/gen_python_describe.py")
        return
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)


main()
