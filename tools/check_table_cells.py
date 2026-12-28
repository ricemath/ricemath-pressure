"""Check the function tables of the user pages: no row has a name and only empty cells after it.

The pages are README.md, the README of each language folder, and the pages of docs/ that are user pages
(docs/pages/*.md and the language pages of docs/). A row is a line that starts with `|`; the separator
line (`|---|`) and the header row are skipped.

Run: python3 -I tools/check_table_cells.py             (check the pages)
     python3 -I tools/check_table_cells.py --self-test  (one good and one bad table)"""

import glob
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANGUAGE_PAGES = (
    "docs/c-api.md", "docs/ada.md", "docs/perl.md", "docs/matlab.md", "docs/excel.md", "docs/excel-xll.md",
)


def cells(line: str) -> list[str]:
    """The cells of one table row, without the outer bars."""
    return [c.strip() for c in line.strip().strip("|").split("|")]


def is_separator(row: list[str]) -> bool:
    """True for the line of dashes that follows a header."""
    return all(c and set(c) <= set(":-") for c in row)


def faults(label: str, text: str) -> list[str]:
    """The rows of one page that have a name and only empty cells after it."""
    out = []
    for number, line in enumerate(text.splitlines(), 1):
        if not line.lstrip().startswith("|"):
            continue
        row = cells(line)
        if is_separator(row):
            continue
        if row[0] and not any(row[1:]) and len(row) > 1:
            out.append(f"{label}:{number}: table row has a name and only empty cells: {row[0]}")
    return out


def pages() -> list[str]:
    """The user pages to check, relative to the repository root."""
    found = {"README.md"} | set(LANGUAGE_PAGES)
    found |= {os.path.relpath(p, ROOT) for p in glob.glob(os.path.join(ROOT, "*", "README.md"))}
    found |= {os.path.relpath(p, ROOT) for p in glob.glob(os.path.join(ROOT, "docs", "pages", "*.md"))}
    return sorted(p for p in found if os.path.isfile(os.path.join(ROOT, p)))


def self_test() -> None:
    """A good table passes; a bad table, with a name and empty cells, fails."""
    good = "| Function | Units |\n|---|---|\n| `f(p)` | p Pa; result m |\n"
    bad = "| Function | Units |\n|---|---|\n| `f(p)` | p Pa |\n| `g(q)` |  |\n"
    if faults("good", good):
        sys.exit("check_table_cells: self test: the good table was reported")
    found = faults("bad", bad)
    if len(found) != 1 or "`g(q)`" not in found[0]:
        sys.exit("check_table_cells: self test: the bad table was not reported: " + repr(found))
    print("check_table_cells: self test ok")


def main() -> None:
    """Check each user page."""
    if "--self-test" in sys.argv:
        self_test()
        return
    out = []
    names = pages()
    for name in names:
        with open(os.path.join(ROOT, name), encoding="utf-8") as handle:
            out += faults(name, handle.read())
    if out:
        sys.exit("\n".join(out))
    print(f"check_table_cells: ok, {len(names)} pages")


main()
