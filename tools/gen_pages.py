"""Write the language line and the footer of each user page.

Run `python3 -I tools/gen_pages.py` to write them, or with `--check` to compare.
"""

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
B = "https://github.com/ricemath/ricemath-pressure/blob/main/"
# name, folder, page, anchor
LANGUAGES = (
    ("Rust", ".", "README.md", "rust"),
    ("Go", "go", "go/README.md", "go"),
    ("Python", "python", "python/README.md", "python"),
    ("JavaScript and TypeScript", "wasm", "wasm/js/README.md", "js"),
    ("C", "capi", "docs/c-api.md", "c"),
    ("R", "r", "r/README.md", "r"),
    ("Perl", "perl", ("docs/perl.md", "perl/README.md"), "perl"),
    ("Java", "java", "java/README.md", "java"),
    ("Ada", "ada", ("docs/ada.md", "ada/README.md"), "ada"),
    ("Kotlin", "kotlin", "kotlin/README.md", "kotlin"),
    ("Fortran", "fortran", "fortran/README.md", "fortran"),
    ("COBOL", "cobol", "cobol/README.md", "cobol"),
    ("MATLAB and Octave", "matlab", ("docs/matlab.md", "matlab/README.md"), "matlab"),
    ("C# and .NET", "csharp", "csharp/README.md", "csharp"),
    ("Excel", "excel", ("docs/excel.md", "excel/README.md"), "excel"),
    ("PHP", "php", "php/README.md", "php"),
    ("Swift", "swift", "swift/README.md", "swift"),
    ("Visual Basic", "vb", "vb/README.md", "vb"),
)
FOOTER = (
    "---\n"
    "**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, "
    "who makes this library.\n"
    "\n"
    "Copyright (c) 2026 Kevin J. Rice. "
    f"Licensed under the [MIT licence]({B}LICENSE-MIT) "
    f"or the [Apache Licence 2.0]({B}LICENSE-APACHE), at your option.\n"
    "\n"
    "<!-- user-page -->\n"
)
FOOTER_START = "---\n**[justanyone.com]"
UNDER = ROOT / "docs" / "pages" / "under-construction.md"


def language_line() -> str:
    """Return the one line with a link for each language."""
    items = []
    for name, folder, page, anchor in LANGUAGES:
        if (ROOT / folder).is_dir():
            pages = (page,) if isinstance(page, str) else page
            found = [p for p in pages if (ROOT / p).is_file()]
            items.append(f"[{name}]({B}{(found or pages[-1:])[0]})")
        else:
            link = f"{B}docs/pages/under-construction.md#{anchor}"
            items.append(f"[{name} (under construction)]({link})")
    return "**Languages:** " + " | ".join(items)


def with_parts(text: str) -> str:
    """Return the text with the language line below the title and the footer at the end."""
    cut = text.rstrip().find("\n" + FOOTER_START)
    body = text.rstrip()[:cut] if cut >= 0 else text.rstrip()
    lines = [x for x in body.split("\n") if not x.startswith("**Languages:** ")]
    title = next(i for i, x in enumerate(lines) if x.startswith("# "))
    while lines[title + 1 : title + 2] == [""]:
        del lines[title + 1]
    lines[title + 1 : title + 1] = ["", language_line(), ""]
    body = "\n".join(lines).rstrip()
    return body + "\n\n" + FOOTER


def under_construction() -> str:
    """Return the page for the languages with no folder."""
    old = UNDER.read_text(encoding="utf-8") if UNDER.is_file() else ""
    if old:
        return old
    texts = {
        "kotlin": ("Kotlin", "It will call the C library from Kotlin on the Java virtual machine.",
                   "Use the Java package in `java/README.md` now."),
        "php": ("PHP", "It will call the C library from PHP.",
                "Use the C library in `docs/c-api.md` now."),
        "swift": ("Swift", "It will call the C library from Swift.",
                  "Use the C library in `docs/c-api.md` now."),
        "vb": ("Visual Basic", "It will call the C library from Visual Basic.",
               "Use the C# package in `csharp/README.md` now."),
    }
    out = ["# Languages under construction", ""]
    for anchor, (name, what, use) in texts.items():
        sentences = f"Under construction. {what} {use}"
        out += [f'<a id="{anchor}"></a>', "", f"## {name}", "", sentences, ""]
    return "\n".join(out)


def main() -> None:
    """Write the pages, or compare them with --check."""
    pages = ["README.md", "docs/pages/functions.md", "docs/pages/under-construction.md"]
    for _, folder, page, _ in LANGUAGES:
        if (ROOT / folder).is_dir():
            names = (page,) if isinstance(page, str) else page
            pages += [p for p in names if (ROOT / p).is_file()][:1]
    pages.append("excel-xll/README.md")
    pages = list(dict.fromkeys(pages))
    bad = []
    if not UNDER.is_file() and "--check" not in sys.argv:
        UNDER.write_text(under_construction(), encoding="utf-8")
    for name in pages:
        path = ROOT / name
        if not path.is_file():
            bad.append(name)
            continue
        old = path.read_text(encoding="utf-8")
        new = with_parts(old)
        if new != old:
            bad.append(name)
            if "--check" not in sys.argv:
                path.write_text(new, encoding="utf-8")
    if "--check" in sys.argv and bad:
        sys.exit("gen_pages: differs: " + ", ".join(bad) + "; run tools/gen_pages.py")


main()
