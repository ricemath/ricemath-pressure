"""Gate check of spec/exact.md section 2: a decimal literal in src/ must be an exact number.

Usage: python3 -I tools/check_exact_numbers.py [--src DIR] | --self-test
Python standard library only. It reads the code of each .rs file under src/ (no comments, no
strings, no character literals, no lifetimes) up to a line that is `#[cfg(test)]`.
"""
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


def code_only(text: str) -> str:
    """Rust source with comments, strings, character literals and lifetimes masked."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith("//", i):
            end = text.find("\n", i)
            end = n if end < 0 else end
        elif text.startswith("/*", i):
            depth, end = 1, i + 2
            while depth and end < n:
                if text.startswith("/*", end):
                    depth, end = depth + 1, end + 2
                elif text.startswith("*/", end):
                    depth, end = depth - 1, end + 2
                else:
                    end += 1
        elif c == '"' or (m := RAW.match(text, i)) and (i == 0 or not (text[i - 1].isalnum() or text[i - 1] == "_") or text[i - 1] == "b"):
            if c == '"':
                end = i + 1
                while end < n and text[end] != '"':
                    end += 2 if text[end] == "\\" else 1
                end = min(end + 1, n)
            else:
                close = '"' + m.group(1)
                end = text.find(close, m.end())
                end = n if end < 0 else end + len(close)
        elif c == "'":
            m = CHAR.match(text, i) or LIFETIME.match(text, i)
            end = m.end() if m else i + 1
        else:
            out.append(c)
            i += 1
            continue
        out.append(blank(text[i:end]))
        i = end
    return "".join(out)


def is_ident(c: str) -> bool:
    return c.isalnum() or c == "_"


def literals(code: str):
    """Yield (offset, literal text) for each decimal literal of masked code."""
    i, n = 0, len(code)
    while i < n:
        c = code[i]
        if is_ident(c) and not c.isdigit():
            while i < n and is_ident(code[i]):
                i += 1
            continue
        if not c.isdigit():
            i += 1
            continue
        start = i
        if i > 0 and code[i - 1] == ".":  # tuple index: digits only
            while i < n and code[i].isdigit():
                i += 1
            continue
        if code[i] == "0" and i + 1 < n and code[i + 1] in "xob":
            i += 2
            while i < n and is_ident(code[i]):
                i += 1
            continue
        decimal = False
        while i < n and (code[i].isdigit() or code[i] == "_"):
            i += 1
        if i < n and code[i] == "." and not (i + 1 < n and (code[i + 1] == "." or code[i + 1].isalpha() or code[i + 1] == "_")):
            decimal = True
            i += 1
            while i < n and (code[i].isdigit() or code[i] == "_"):
                i += 1
        if i < n and code[i] in "eE":
            j = i + 1
            if j < n and code[j] in "+-":
                j += 1
            if j < n and code[j].isdigit():
                decimal = True
                i = j
                while i < n and (code[i].isdigit() or code[i] == "_"):
                    i += 1
        body_end = i
        if i < n and (code[i].isalpha() or code[i] == "_"):
            s = i
            while i < n and is_ident(code[i]):
                i += 1
            if code[s:i].lstrip("_") in ("f32", "f64"):
                decimal = True
        if decimal:
            yield start, code[start:body_end], code[start:i]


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
                if v == v and abs(v) != float("inf"):
                    values.add(v)
    return values


def check_text(text: str, sources: set):
    """Return a list of (line, literal) for each refused decimal literal."""
    lines = text.split("\n")
    stop = len(lines)
    for k, line in enumerate(lines):
        if line.strip() == "#[cfg(test)]":
            stop = k
            break
    text = "\n".join(lines[:stop])
    code = code_only(text)
    raw = text.split("\n")
    skip, bad = set(), []
    inside = False
    for k, line in enumerate(raw):
        if BEGIN.match(line):
            inside = True
        elif END.match(line):
            inside = False
        elif inside:
            skip.add(k)
    for offset, body, literal in literals(code):
        k = code.count("\n", 0, offset)
        if k in skip or MARK.search(raw[k].rstrip()[-400:]) and raw[k].rstrip().split("//")[-1].lstrip().startswith("exact-ok:"):
            continue
        try:
            v = value_of(body)
        except ValueError:
            bad.append((k + 1, literal))
            continue
        if exact_in_binary(v) or is_power_of_ten(body):
            continue
        try:
            if float(v) in sources:
                continue
        except OverflowError:
            pass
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
