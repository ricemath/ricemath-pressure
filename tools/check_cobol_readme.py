"""Checks cobol/README.md, the user page (mark `<!-- user-page -->`): the ```cobol block compiles with
GnuCOBOL against the C library and prints the text of the ```text block that starts with `# output`.
The function table between `<!-- functions:start -->` and `<!-- functions:end -->` is written from
capi/include/ricemath_pressure.h and must name every function of the header.
Run: python3 -I tools/check_cobol_readme.py                (check)
     python3 -I tools/check_cobol_readme.py --write-table  (write the table)"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
README = os.path.join(ROOT, "cobol", "README.md")
HEADER = os.path.join(ROOT, "capi", "include", "ricemath_pressure.h")
START, END = "<!-- functions:start -->", "<!-- functions:end -->"
MARK = "<!-- user-page -->"


def table():
    text = Path(HEADER).read_text(encoding="utf-8")
    rows = []
    for m in re.finditer(r"/\* ([^\n]*?) \*/\nint32_t rm_pressure_(\w+)\((.*)\);", text):
        args = re.sub(r"\s*/\*.*?\*/", "", m.group(3))
        names = [a.strip().split()[-1].lstrip("*") for a in args.split(",")]
        rows.append(f"| `rm_pressure_{m.group(2)}` | {', '.join(names)} | {m.group(1)} |")
    if not rows:
        sys.exit("check_cobol_readme: no function in the header")
    return "\n".join(["| Function | Arguments | What it gives |", "|---|---|---|"] + rows)


def main():
    text = Path(README).read_text(encoding="utf-8")
    if MARK not in text:
        sys.exit("check_cobol_readme: mark missing")
    a, b = text.index(START), text.index(END)
    if "--write-table" in sys.argv:
        text = text[:a + len(START)] + "\n" + table() + "\n" + text[b:]
        Path(README).write_text(text, encoding="utf-8")
        return
    if text[a + len(START):b].strip() != table():
        sys.exit("check_cobol_readme: function table differs; run --write-table")
    code = re.search(r"```cobol\n(.*?)```", text, re.DOTALL)
    want = re.search(r"```text\n# output\n(.*?)```", text, re.DOTALL)
    if code is None or want is None:
        sys.exit("check_cobol_readme: example or its output missing")
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, "example.cob")
        Path(src).write_text(code.group(1), encoding="utf-8")
        exe = os.path.join(tmp, "example")
        subprocess.run(["cobc", "-x", "-Wall", "-fstatic-call", "-o", exe, src,
                        os.path.join(ROOT, "target", "debug", "libricemath_pressure_capi.a"),
                        "-lpthread", "-ldl", "-lm"], check=True)
        got = subprocess.run([exe], capture_output=True, text=True, check=True).stdout
    if got != want.group(1):
        sys.exit(f"check_cobol_readme: output differs:\n{got}")


main()
