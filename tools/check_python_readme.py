"""Checks python/README.md, the user page (mark `<!-- user-page -->`): each ```python block runs, in order and in
one namespace, in an empty folder; when a ```text block with the first line `# output` follows, the printed
text must be the same. The function table between the marks `<!-- functions:start -->` and
`<!-- functions:end -->` is written from python/pyrmathpressure (docstring line `Units:`).
Run: python3 -I tools/check_python_readme.py          (check)
     python3 -I tools/check_python_readme.py --write-table   (write the table)
     python3 -I tools/check_python_readme.py --show   (print the output of each example)"""

import ast
import contextlib
import io
import os
import pathlib
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
README = os.path.join(ROOT, "python", "README.md")
START, END = "<!-- functions:start -->", "<!-- functions:end -->"
MARK = "<!-- user-page -->"


def table():
    rows = []
    for fname in ("_functions.py", "_batch.py"):
        tree = ast.parse(pathlib.Path(ROOT, "python", "pyrmathpressure", fname).read_text(encoding="utf-8"))
        for node in tree.body:
            if isinstance(node, ast.FunctionDef) and not node.name.startswith("_"):
                args = ", ".join(a.arg for a in node.args.args)
                doc = ast.get_docstring(node) or ""
                units = next((line[6:].strip() for line in doc.splitlines() if line.startswith("Units:")), "")
                rows.append((f"`{node.name}({args})`", units))
    # batch functions are made in a loop: read them from the table of _batch.py
    src = pathlib.Path(ROOT, "python", "pyrmathpressure", "_batch.py").read_text(encoding="utf-8")
    for name, args, units in re.findall(r'^    "(\w+)": \(\s*\(([^)]*)\),\s*"([^"]*)"', src, re.MULTILINE | re.DOTALL):
        names = ", ".join(x.strip().strip('"') for x in args.split(",") if x.strip())
        rows.append((f"`{name}_batch({names})`", units))
    lines = ["| Function | Units |", "|---|---|"] + [f"| {a} | {b} |" for a, b in rows]
    return "\n".join(lines)


def blocks(text):
    return re.findall(r"```python\n(.*?)```(?:\n+```text\n# output\n(.*?)```)?", text, re.DOTALL)


def main():
    text = pathlib.Path(README).read_text(encoding="utf-8")
    if MARK not in text:
        sys.exit(f"check_python_readme: the mark {MARK} is missing")
    a, b = text.index(START), text.index(END)
    want = table()
    if "--write-table" in sys.argv:
        text = text[: a + len(START)] + "\n" + want + "\n" + text[b:]
        pathlib.Path(README).write_text(text, encoding="utf-8")
        return
    if text[a + len(START) : b].strip() != want.strip():
        sys.exit("check_python_readme: the function table is out of date; run with --write-table")
    sys.path.insert(0, os.path.join(ROOT, "python"))
    for var in [v for v in os.environ if v.startswith("RICEMATH_")]:
        del os.environ[var]
    namespace = {"__name__": "__readme__"}
    failures = []
    with tempfile.TemporaryDirectory() as folder:
        os.chdir(folder)
        for number, (code, expected) in enumerate(blocks(text), 1):
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                exec(compile(code, f"README block {number}", "exec"), namespace)  # noqa: S102
            if "--show" in sys.argv:
                print(f"--- block {number}\n{out.getvalue()}", end="")
            elif expected and out.getvalue() != expected:
                failures.append(f"block {number}: got\n{out.getvalue()}want\n{expected}")
    if failures:
        sys.exit("check_python_readme: " + "\n".join(failures))
    print(f"check_python_readme: {len(blocks(text))} examples ok")


main()
