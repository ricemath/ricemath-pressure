"""Check the function tables of the user pages.

A table row that has a name and only empty cells after it is a fault. The pages are README.md,
the README of each language folder, and the user pages of docs/ (docs/pages/*.md and the
language pages listed below). The separator line and the header row are skipped.

Run: python3 -I tools/check_table_cells.py             (check the pages)
     python3 -I tools/check_table_cells.py --self-test  (one good and one bad table)
"""

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LANGUAGE_PAGES = (
    "docs/c-api.md",
    "docs/ada.md",
    "docs/perl.md",
    "docs/matlab.md",
    "docs/excel.md",
    "docs/excel-xll.md",
)


def cells(line: str) -> list[str]:
    """Split one table row into its cells, without the outer bars."""
    return [c.strip() for c in line.strip().strip("|").split("|")]


def is_separator(row: list[str]) -> bool:
    """Return whether a row is the line of dashes that follows a header."""
    return all(c and set(c) <= set(":-") for c in row)


def faults(label: str, text: str) -> list[str]:
    """Return the faults of one page: rows with a name and only empty cells after it."""
    out = []
    for number, line in enumerate(text.splitlines(), 1):
        if not line.lstrip().startswith("|"):
            continue
        row = cells(line)
        if is_separator(row) or len(row) < 2:
            continue
        if row[0] and not any(row[1:]):
            out.append(f"{label}:{number}: row has a name and only empty cells: {row[0]}")
    return out


def pages() -> list[str]:
    """Return the user pages to check, relative to the repository root."""
    found = {"README.md", *LANGUAGE_PAGES}
    found |= {p.parent.name + "/README.md" for p in ROOT.glob("*/README.md")}
    found |= {f"docs/pages/{p.name}" for p in (ROOT / "docs" / "pages").glob("*.md")}
    return sorted(name for name in found if (ROOT / name).is_file())


def self_test() -> None:
    """Check that a good table passes and a bad table is reported."""
    good = "| Function | Units |\n|---|---|\n| `f(p)` | p Pa; result m |\n"
    bad = "| Function | Units |\n|---|---|\n| `f(p)` | p Pa |\n| `g(q)` |  |\n"
    if faults("good", good):
        sys.exit("check_table_cells: self test: the good table was reported")
    found = faults("bad", bad)
    if len(found) != 1 or "`g(q)`" not in found[0]:
        sys.exit("check_table_cells: self test: the bad table was not reported: " + repr(found))
    print("check_table_cells: self test ok")


def main() -> None:
    """Run the self test or check each user page."""
    if "--self-test" in sys.argv:
        self_test()
        return
    out = []
    names = pages()
    for name in names:
        out += faults(name, (ROOT / name).read_text(encoding="utf-8"))
    if out:
        sys.exit("\n".join(out))
    print(f"check_table_cells: ok, {len(names)} pages")


main()
