"""Gate check of spec/exact.md section 2: a decimal literal in src/ must be an exact number.

Usage: python3 -I tools/check_exact_numbers.py [--src DIR] | --self-test
Python standard library only. It reads the code of each .rs file under src/ (no comments, no
strings, no character literals, no lifetimes) up to a line that is `#[cfg(test)]`.
"""
import math
import math
import re
import sys
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE_TABLES = ("spec/constants.tsv", "spec/settings.tsv", "spec/calibrations/shipped.tsv")
CHAR = re.compile(r"'(?:\\(?:u\{[0-9a-fA-F_]+\}|x[0-9a-fA-F]{2}|.)|[^\\'\n])'", re.DOTALL)
LIFETIME = re.compile(r"'[A-Za-z_][A-Za-z0-9_]*")
RAW = re.compile(r'r(#*)"')
MARK = re.compile(r"//\s*exact-ok:\s*\S")
BEGIN = re.compile(r"^\s*//\s*exact-ok-begin:\s*\S")
END = re.compile(r"^\s*//\s*exact-ok-end\s*$")


def blank(piece: str) -> str:
    """Spaces for a piece of text, with its line feeds kept (line numbers stay right)."""
    return "".join(c if c == "\n" else " " for c in piece)


def _line_end(text: str, i: int) -> int:
    end = text.find("\n", i)
    return len(text) if end < 0 else end


def _block_end(text: str, i: int) -> int:
    depth, end = 1, i + 2
    while depth and end < len(text):
        if text.startswith("/*", end):
            depth, end = depth + 1, end + 2
        elif text.startswith("*/", end):
            depth, end = depth - 1, end + 2
        else:
            end += 1
    return end


def _string_end(text: str, i: int) -> int:
    end = i + 1
    while end < len(text) and text[end] != '"':
        end += 2 if text[end] == "\\" else 1
    return min(end + 1, len(text))


def _raw_end(text: str, i: int) -> int | None:
    m = RAW.match(text, i)
    if m is None or (i > 0 and is_ident(text[i - 1]) and text[i - 1] != "b"):
        return None
    close = '"' + m.group(1)
    end = text.find(close, m.end())
    return len(text) if end < 0 else end + len(close)


def _quote_end(text: str, i: int) -> int:
    m = CHAR.match(text, i) or LIFETIME.match(text, i)
    return m.end() if m else i + 1


def _mask_end(text: str, i: int) -> int | None:
    """End of the comment, string, char or lifetime that starts at i, or None."""
    if text.startswith("//", i):
        return _line_end(text, i)
    if text.startswith("/*", i):
        return _block_end(text, i)
    if text[i] == '"':
        return _string_end(text, i)
    if text[i] == "'":
        return _quote_end(text, i)
    return _raw_end(text, i)


def _line_end(text: str, i: int) -> int:
    end = text.find("\n", i)
    return len(text) if end < 0 else end


def _block_end(text: str, i: int) -> int:
    depth, end = 1, i + 2
    while depth and end < len(text):
        if text.startswith("/*", end):
            depth, end = depth + 1, end + 2
        elif text.startswith("*/", end):
            depth, end = depth - 1, end + 2
        else:
            end += 1
    return end


def _string_end(text: str, i: int) -> int:
    end = i + 1
    while end < len(text) and text[end] != '"':
        end += 2 if text[end] == "\\" else 1
    return min(end + 1, len(text))


def _raw_end(text: str, i: int) -> int | None:
    m = RAW.match(text, i)
    if m is None or (i > 0 and is_ident(text[i - 1]) and text[i - 1] != "b"):
        return None
    close = '"' + m.group(1)
    end = text.find(close, m.end())
    return len(text) if end < 0 else end + len(close)


def _quote_end(text: str, i: int) -> int:
    m = CHAR.match(text, i) or LIFETIME.match(text, i)
    return m.end() if m else i + 1


def _mask_end(text: str, i: int) -> int | None:
    """End of the comment, string, char or lifetime that starts at i, or None."""
    if text.startswith("//", i):
        return _line_end(text, i)
    if text.startswith("/*", i):
        return _block_end(text, i)
    if text[i] == '"':
        return _string_end(text, i)
    if text[i] == "'":
        return _quote_end(text, i)
    return _raw_end(text, i)


def code_only(text: str) -> str:
    """Rust source with comments, strings, character literals and lifetimes masked."""
    out, i = [], 0
    while i < len(text):
        end = _mask_end(text, i)
        if end is None:
            out.append(text[i])
            i += 1
        else:
            out.append(blank(text[i:end]))
            i = end
    return "".join(out)


def is_ident(c: str) -> bool:
    return c.isalnum() or c == "_"


def _ident_end(code: str, i: int) -> int:
    while i < len(code) and is_ident(code[i]):
        i += 1
    return i


def _digits(code: str, i: int) -> int:
    while i < len(code) and (code[i].isdigit() or code[i] == "_"):
        i += 1
    return i


def _is_point(code: str, i: int) -> bool:
    if i >= len(code) or code[i] != ".":
        return False
    nxt = code[i + 1] if i + 1 < len(code) else ""
    return not (nxt == "." or nxt.isalpha() or nxt == "_")


def _exp_start(code: str, i: int) -> int:
    """Index of the first exponent digit, or 0 when there is no exponent."""
    if i >= len(code) or code[i] not in "eE":
        return 0
    j = i + 1
    if j < len(code) and code[j] in "+-":
        j += 1
    return j if j < len(code) and code[j].isdigit() else 0


def _number(code: str, start: int):
    """Return (end, body end, is decimal) of the number token at start."""
    i = _digits(code, start)
    decimal = _is_point(code, i)
    if decimal:
        i = _digits(code, i + 1)
    j = _exp_start(code, i)
    if j:
        decimal, i = True, _digits(code, j)
    body_end = i
    if i < len(code) and (code[i].isalpha() or code[i] == "_"):
        end = _ident_end(code, i)
        decimal = decimal or code[i:end].lstrip("_") in ("f32", "f64")
        i = end
    return i, body_end, decimal


def _skip_special(code: str, i: int) -> int | None:
    """End of a tuple index or a hex, octal or binary literal at i, or None."""
    if i > 0 and code[i - 1] == ".":
        while i < len(code) and code[i].isdigit():
            i += 1
        return i
    if code[i] == "0" and i + 1 < len(code) and code[i + 1] in "xob":
        return _ident_end(code, i + 2)
    return None


def literals(code: str):
    """Yield (offset, body, literal text) for each decimal literal of masked code."""
    i, n = 0, len(code)
    while i < n:
        c = code[i]
        if is_ident(c) and not c.isdigit():
            i = _ident_end(code, i)
        elif not c.isdigit():
            i += 1
        else:
            skip = _skip_special(code, i)
            if skip is not None:
                i = skip
                continue
            end, body_end, decimal = _number(code, i)
            if decimal:
                yield i, code[i:body_end], code[i:end]
            i = end


def value_of(body: str):
    return Fraction(body.replace("_", ""))


def exact_in_binary(v: Fraction) -> bool:
    try:
        return Fraction(float(v)) == v
    except OverflowError:
        return False


def is_power_of_ten(body: str) -> bool:
    return re.fullmatch(r"1e\+?\d+", body.replace("_", "")) is not None


def cell_values(root: Path):
    values = set()
    for name in SOURCE_TABLES:
        path = root / name
        if not path.is_file():
            continue
        for line in path.read_text().splitlines():
            for cell in line.split("\t"):
                cell = cell.strip()
                try:
                    if re.fullmatch(r"[+-]?\d+/\d+", cell):
                        p, q = cell.split("/")
                        v = float(Fraction(int(p), int(q)))
                    else:
                        v = float(cell)
                except (ValueError, ZeroDivisionError, OverflowError):
                    continue
                if math.isfinite(v):
                    values.add(v)
    return values


def _skip_lines(raw: list) -> set:
    skip, inside = set(), False
    for k, line in enumerate(raw):
        if BEGIN.match(line):
            inside = True
        elif END.match(line):
            inside = False
        elif inside:
            skip.add(k)
    return skip


def _marked(line: str) -> bool:
    line = line.rstrip()
    return bool(MARK.search(line[-400:])) and line.split("//")[-1].lstrip().startswith("exact-ok:")


def _refused(body: str, sources: set) -> bool:
    try:
        v = value_of(body)
    except ValueError:
        return True
    if exact_in_binary(v) or is_power_of_ten(body):
        return False
    try:
        return float(v) not in sources
    except OverflowError:
        return True


def _skip_lines(raw: list) -> set:
    skip, inside = set(), False
    for k, line in enumerate(raw):
        if BEGIN.match(line):
            inside = True
        elif END.match(line):
            inside = False
        elif inside:
            skip.add(k)
    return skip


def _marked(line: str) -> bool:
    line = line.rstrip()
    return bool(MARK.search(line[-400:])) and line.split("//")[-1].lstrip().startswith("exact-ok:")


def _refused(body: str, sources: set) -> bool:
    try:
        v = value_of(body)
    except ValueError:
        return True
    if exact_in_binary(v) or is_power_of_ten(body):
        return False
    try:
        return float(v) not in sources
    except OverflowError:
        return True


def check_text(text: str, sources: set):
    """Return a list of (line, literal) for each refused decimal literal."""
    lines = text.split("\n")
    stop = next((k for k, x in enumerate(lines) if x.strip() == "#[cfg(test)]"), len(lines))
    raw = lines[:stop]
    code = code_only("\n".join(raw))
    skip = _skip_lines(raw)
    bad = []
    for offset, body, literal in literals(code):
        k = code.count("\n", 0, offset)
        if k in skip or _marked(raw[k]):
            continue
        if _refused(body, sources):
            bad.append((k + 1, literal))
    return bad


def run(src: Path, root: Path) -> int:
    sources = cell_values(root)
    failed = 0
    for path in sorted(src.rglob("*.rs")):
        for line, literal in check_text(path.read_text(), sources):
            print(f"{path}:{line}: decimal literal {literal} is not an exact number "
                  "(use exact::ratio(p, q); see spec/exact.md)")
            failed += 1
    if failed:
        print(f"check_exact_numbers: {failed} decimal literal(s) refused")
        return 1
    print("check_exact_numbers: ok")
    return 0


def self_test() -> int:
    sources = {6.6743e-11, 0.5, 2.0 / 3.0}
    passes = [
        "fn f() -> f64 { 2.0 + 0.5 + 1.5 + 0.125 + 1e3 }",
        "const A: f64 = 1e44; const B: f64 = 1_000.0;",
        "const G: f64 = 6.6743e-11; const T: f64 = 0.666_666_666_666_666_6;",
        "fn f() { let a = 1; let b = 0xFF; let c = 0o7; let d = 0b11; let e = 1_000u32; }",
        "fn f(p: (f64, f64)) -> f64 { p.0 + p.1 }",
        "fn f(p: ((f64, f64), f64)) -> f64 { (p.0).0 + p.0.1 }",
        "fn f() { for _ in 1..2 {} let _ = 1.max(2); let _ = 3.min(4); }",
        "// 0.1 in a comment\n/* 0.2 /* 0.3 */ 0.4 */\nfn f() {}",
        'fn f() -> &\'static str { "0.1 and 0.2" }',
        'fn f() -> &str { r#"0.1 "quoted" 0.2"# }',
        "fn f<'a>(x: &'a f64) -> char { let _ = '0'; '\\'' }",
        "fn f() -> f64 { 0.3 } // exact-ok: tolerance of the search",
        "// exact-ok-begin: table made by tools/oracle/x.py\nconst T: [f64; 1] = [0.1];\n// exact-ok-end\n",
        "fn f() {}\n#[cfg(test)]\nmod t { fn g() -> f64 { 0.1 } }",
    ]
    fails = [
        ("fn f() -> f64 { 0.3333333333333333 }", ["0.3333333333333333"]),
        ("fn f() -> f64 { 0.1 }", ["0.1"]),
        ("fn f() -> f64 { 2.5e-3 }", ["2.5e-3"]),
        ("fn f() -> f64 { 1e-7 }", ["1e-7"]),
        ("fn f() -> f64 { 1_000.1 }", ["1_000.1"]),
        ("fn f() -> f64 { 3f64 + 1.0 }", []),
        ("fn f() -> f64 { 0.1f64 }", ["0.1f64"]),
        ("fn f() -> f64 { 1.7e3 + 9007199254740993.0 }", ["9007199254740993.0"]),
        ("fn f() -> f64 { 0.1 } // not a mark\nfn g() -> f64 { 0.2 }", ["0.1", "0.2"]),
        ("// exact-ok-begin: x\nconst A: f64 = 0.1;\n// exact-ok-end\nconst B: f64 = 0.2;", ["0.2"]),
    ]
    bad = 0
    for text in passes:
        got = check_text(text, sources)
        if got:
            print(f"self-test: should pass, refused {got}: {text!r}")
            bad += 1
    for text, want in fails:
        got = [lit for _, lit in check_text(text, sources)]
        if got != want:
            print(f"self-test: want {want}, got {got}: {text!r}")
            bad += 1
    if [x for x in check_text("fn f() {}\n\nfn g() -> f64 { 0.7 }", sources)] != [(3, "0.7")]:
        print("self-test: the line number is wrong")
        bad += 1
    if bad:
        return 1
    print("check_exact_numbers: self-test ok")
    return 0


def main(argv) -> int:
    if "--self-test" in argv:
        return self_test()
    src = ROOT / "src"
    if "--src" in argv:
        src = Path(argv[argv.index("--src") + 1])
    return run(src, ROOT)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
