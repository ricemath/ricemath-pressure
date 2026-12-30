"""Check lint standard v1 (tables, unsafe policy, exceptions). --write makes the baseline."""

import pathlib
import re
import subprocess
import sys
import tomllib

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = ROOT / "tools/lint/baseline.txt"
SKIP = {"target", ".git", "node_modules", "vendor"}
ALL = {"level": "deny", "priority": -1}
RUST = """missing_docs missing_debug_implementations unreachable_pub trivial_casts
trivial_numeric_casts unused_qualifications unsafe_op_in_unsafe_fn"""
DENY = """allow_attributes allow_attributes_without_reason cognitive_complexity dbg_macro
expect_used float_cmp_const indexing_slicing lossy_float_literal multiple_unsafe_ops_per_block
panic print_stderr print_stdout std_instead_of_core todo undocumented_unsafe_blocks
unimplemented unreachable unwrap_used"""
CONST = {
    "rust": {"rust_2018_idioms": ALL} | dict.fromkeys(RUST.split(), "deny"),
    "clippy": {"all": ALL, "pedantic": ALL, "many_single_char_names": "allow"}
    | dict.fromkeys(DENY.split(), "deny"),
}
SAFE = "#![forbid(unsafe_code)]"
SIMD = (
    '#![cfg_attr(not(feature = "simd"), forbid(unsafe_code))]',
    '#![cfg_attr(feature = "simd", deny(unsafe_code))]',
)
ATTR = re.compile(r'#!?\[[^\]]*?\b(allow|expect)\(((?:"[^"]*"|[^")])*)\)')


def files(name: str) -> list[pathlib.Path]:
    """Return the files with this name pattern, without build folders."""
    found = sorted(ROOT.rglob(name))
    return [p for p in found if not SKIP.intersection(p.relative_to(ROOT).parts)]


def tables() -> list[str]:
    """Return the faults of the Cargo.toml files and of the unsafe policy."""
    bad = []
    for path in files("Cargo.toml"):
        data = tomllib.loads(path.read_text(encoding="utf-8"))
        rel = path.relative_to(ROOT)
        if "package" in data and data.get("lints") != {"workspace": True}:
            bad.append(f"{rel}: needs [lints] with workspace = true only")
        if "workspace" in data and data["workspace"].get("lints") != CONST:
            bad.append(f"{rel}: the workspace lint tables are not lint standard v1")
    lib = (ROOT / "src/lib.rs").read_text(encoding="utf-8")
    if SAFE not in lib and not all(line in lib for line in SIMD):
        bad.append("src/lib.rs: no unsafe policy")
    return bad


def main() -> None:
    """Run each rule and print the faults."""
    bad = tables()
    counts = {}
    for path in files("*.rs"):
        rel = path.relative_to(ROOT).as_posix()
        for kind, body in ATTR.findall(path.read_text(encoding="utf-8")):
            names, reason, _ = body.partition("reason")
            if kind == "allow" or not reason:
                bad.append(f"{rel}: write expect with a reason: {kind}({names.strip()}")
            counts[rel] = counts.get(rel, 0) + len(re.findall(r"[\w:]+", names))
    text = "# Lint exceptions: path and count. A new exception adds its line.\n"
    text += "".join(f"{name} {n}\n" for name, n in sorted(counts.items()))
    if "--write" in sys.argv:
        BASE.write_text(text, encoding="utf-8")
    if (ROOT / "tools/lint/baseline.d/_frame.txt").is_file():
        shown = subprocess.run(
            [sys.executable, "-I", "tools/parts.py", "--show", "tools/lint/baseline.txt"],
            cwd=ROOT, capture_output=True, text=True, check=True)
        old = shown.stdout
    else:
        old = BASE.read_text(encoding="utf-8") if BASE.is_file() else ""
    lines = [x for x in old.splitlines() if x and x[0] != "#"]
    if sorted(lines) != sorted(text.splitlines()[1:]):
        bad.append("tools/lint/baseline.txt: does not agree with the expect attributes")
    if bad:
        sys.exit("\n".join(bad))
    print(f"lint standard v1: ok, {sum(counts.values())} exceptions")


main()
