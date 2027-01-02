"""Check the form of each user page (a page with the user-page mark)."""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MARK = "<!-- user-page -->"
NEEDED = ("README.md", "docs/pages/functions.md", "docs/pages/under-construction.md")
FOLDERS = {
    "capi": ("docs/c-api.md",),
    "wasm": ("wasm/js/README.md",),
    "python": ("python/README.md",),
    "go": ("go/README.md",),
    "ada": ("ada/README.md", "docs/ada.md"),
    "r": ("r/README.md",),
    "java": ("java/README.md",),
    "csharp": ("csharp/README.md",),
    "fortran": ("fortran/README.md",),
    "cobol": ("cobol/README.md",),
    "perl": ("perl/README.md", "docs/perl.md"),
    "matlab": ("matlab/README.md", "docs/matlab.md"),
    "excel": ("excel/README.md", "docs/excel.md"),
    "excel-xll": ("excel-xll/README.md", "docs/excel-xll.md"),
    "kotlin": ("kotlin/README.md",),
    "php": ("php/README.md",),
    "swift": ("swift/README.md",),
    "vb": ("vb/README.md",),
    "blood": ("blood/README.md",),
}
PARTS = ("**Languages:**", "justanyone.com", "LICENSE-MIT", "LICENSE-APACHE")
PREP = "<!-- package: in preparation -->"
FUNCTION = re.compile(
    r"`[A-Za-z_][\w.:]*\(|^### `|^## Functions|functions:start|rm_pressure_", re.MULTILINE
)
BANNED = re.compile(r"factory-progress|\bdev-0\d\d\b|PLAN\.md|/home/")


def faults(label: str, text: str, *, language: bool = False) -> list[str]:
    """Return the faults of one page; a language page that is ready needs more."""
    out = [f"{label}: missing: {part}" for part in (MARK, *PARTS) if part not in text]
    out += [f"{label}: not for a user page: {m}" for m in sorted(set(BANNED.findall(text)))]
    if not label.startswith("docs/pages/") and "\n## Release notes" not in text:
        out.append(f"{label}: missing: ## Release notes")
    if language and PREP not in text:
        if "```" not in text:
            out.append(f"{label}: missing: an example")
        if not FUNCTION.search(text):
            out.append(f"{label}: missing: the function texts")
    return out


def self_test() -> None:
    """Check the rule for a page in preparation and a page that is ready."""
    page = "\n".join((MARK, "# X", PREP, *PARTS, "## Release notes", ""))
    assert not faults("x/README.md", page, language=True)
    ready = page.replace(PREP, "")
    assert len(faults("x/README.md", ready, language=True)) == 2
    assert not faults("x/README.md", ready, language=False)
    print("check_pages: self-test ok")


def main() -> None:
    """Check the needed pages and the page of each language folder."""
    pages = list(NEEDED)
    languages = set()
    out = []
    for folder, names in FOLDERS.items():
        if (ROOT / folder).is_dir():
            here = [name for name in names if (ROOT / name).is_file()]
            pages += here[:1]
            languages.update(here[:1])
            if not here:
                out.append(f"{names[0]}: missing: the page of {folder}/")
    for name in pages:
        path = ROOT / name
        if path.is_file():
            out += faults(name, path.read_text(encoding="utf-8"), language=name in languages)
        else:
            out.append(f"{name}: missing")
    if out:
        sys.exit("\n".join(out))
    print(f"user pages: ok, {len(pages)} pages")


if "--self-test" in sys.argv:
    self_test()
else:
    main()
