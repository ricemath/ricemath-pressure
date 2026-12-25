"""Check YAML spec name/id and signature function names against Rust declarations.

Supports the scalar name/signature algorithm specs and dotted id function specs.
This is a presence check, not a YAML schema validator or a Rust type checker.
"""
import re
import sys
from pathlib import Path


def code_only(text: str) -> str:
    """Return Rust source with string literals and comments masked out."""
    # Mask strings and comments so examples cannot supply an absent declaration.
    token = re.compile(r'r(#+)?".*?"\1|r".*?"|"(?:\\.|[^"\\])*"|//[^\n]*|/\*', re.DOTALL)
    result, start = [], 0
    while match := token.search(text, start):
        result.append(text[start:match.start()])
        end = match.end()
        if match.group() == "/*":
            depth = 1
            while depth and end < len(text):
                if text[end:end + 2] == "/*":
                    depth += 1
                    end += 2
                elif text[end:end + 2] == "*/":
                    depth -= 1
                    end += 2
                else:
                    end += 1
        result.append(" ")
        start = end
    return "".join(result) + text[start:]


source = "\n".join(code_only(p.read_text()) for p in Path("src").rglob("*.rs"))
functions = set(re.findall(r"\bfn\s+([A-Za-z_][A-Za-z_0-9]*)\s*[<(]", source))
for spec in sorted(Path("spec").rglob("*")):
    if spec.suffix not in (".yaml", ".yml"):
        continue
    text = spec.read_text()
    names = re.findall(r"^signature:\s*[^\n]*?\bfn\s+(\w+)", text, re.MULTILINE)
    if not names:
        match = re.search(r"""^(?:name|id):\s*["']?([\w.]+)""", text, re.MULTILINE)
        if not match:
            sys.exit(f"{spec}: missing scalar name, id or function signature")
        names = [match[1].rsplit(".", 1)[-1]]
    for name in names:
        if name not in functions:
            sys.exit(f"{spec}: source function {name} is missing")
