"""Writes capi/include/ricemath_pressure.h from the exports of capi/src/lib.rs.

Usage: python3 -I tools/gen_capi.py          write the header
       python3 -I tools/gen_capi.py --check  fail when the committed header differs
"""
import os
import re
import sys
from pathlib import Path

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = [os.path.join(ROOT, "capi", "src", n) for n in ("lib.rs", "calls.rs", "calls_other.rs", "calls_u.rs", "calls_batch.rs")]
HEADER = os.path.join(ROOT, "capi", "include", "ricemath_pressure.h")

SCALAR = {"i32": "int32_t", "u32": "uint32_t", "i64": "int64_t", "u64": "uint64_t",
          "usize": "size_t", "f64": "double", "c_char": "char", "c_void": "void", "u8": "char"}


def ctype(rust: str) -> str:
    rust = rust.strip()
    m = re.fullmatch(r"\*(const|mut)\s+(.+)", rust)
    if m:
        const = "const " if m.group(1) == "const" else ""
        return f"{const}{ctype(m.group(2))} *"
    return SCALAR.get(rust, rust)


def declare(rust_type: str, name: str) -> str:
    m = re.fullmatch(r"\[(\w+);\s*(\d+)\]", rust_type.strip())
    if m is not None:
        return f"{ctype(m.group(1))} {name}[{m.group(2)}]"
    t = ctype(rust_type)
    return f"{t}{name}" if t.endswith("*") else f"{t} {name}"


def comment(lines, indent=""):
    if len(lines) == 1:
        return [f"{indent}/* {lines[0]} */"]
    return [f"{indent}/*", *[f"{indent} * {x}" for x in lines], f"{indent} */"]


PREFIX = [
    "/* ricemath_pressure.h: written by tools/gen_capi.py from capi/src/lib.rs, capi/src/calls.rs, capi/src/calls_other.rs, capi/src/calls_u.rs and capi/src/calls_batch.rs. Do not edit. */",
    "#ifndef RICEMATH_PRESSURE_H",
    "#define RICEMATH_PRESSURE_H",
    "",
    "#include <stddef.h>",
    "#include <stdint.h>",
    "",
    "#ifdef __cplusplus",
    'extern "C" {',
    "#endif",
    "",
]
SUFFIX = ["#ifdef __cplusplus", "}", "#endif", "", "#endif", ""]
FN = re.compile(r'pub unsafe extern "C" fn (\w+)\((.*)\) -> (\w+) \{')
CONST = re.compile(r"pub const (RM_PRESSURE_\w+): i32 = (-?\d+);")
FIELD = re.compile(r"\s*pub (\w+): (.+),$")


def first_paragraph(docs):
    first = []
    for d in docs:
        if not d:
            break
        first.append(d)
    return first


def read_struct(text, i, name):
    fields = []
    i += 1
    while text[i].strip() != "}":
        f = FIELD.match(text[i])
        if f:
            fields.append(f"    {declare(f.group(2), f.group(1))};")
        i += 1
    return i, [f"typedef struct {name} {{", *fields, f"}} {name};", ""]


def read_fn(text, i):
    sig = text[i].rstrip()
    while not sig.rstrip().endswith("{"):
        i += 1
        sig += " " + text[i].strip()
    m = FN.match(sig)
    if m is None:
        raise SystemExit(f"capi header: cannot parse {sig}")
    args = []
    for a in [x for x in m.group(2).split(",") if x.strip()]:
        n, t = a.split(":", 1)
        args.append(declare(t, n.strip()))
    return i, [f"{ctype(m.group(3))} {m.group(1)}({', '.join(args) or 'void'});", ""]


ROW = re.compile(
    r"(single|multi)!\((\w+), [\w:]+, [\w:]+, \[([^\]]*)\], \[([^\]]*)\], \[([^\]]*)\](?:, \[([^\]]*)\])?\);"
)


def names(s):
    return [x.strip() for x in s.split(",") if x.strip()]


def table_row(m):
    kind, name, before, enums, after, fields = m.groups()
    ens = [f"int32_t {e.split('=')[0].strip()}" for e in names(enums)]
    ins = [f"rm_pressure_measured {n}" for n in names(before)] + ens
    ins += [f"rm_pressure_measured {n}" for n in names(after)]
    ni = len(names(before)) + len(names(after))
    if kind == "single":
        o_u = o_p = "rm_pressure_uncertain *out"
        g = f"double *gradient /* {ni} values */"
    else:
        mm = len(names(fields))
        o_u = o_p = f"rm_pressure_field *outputs /* {mm} fields: {', '.join(names(fields))} */"
        g = f"double *gradient /* {mm} rows of {ni} values */"
    d = "rm_pressure_detail *detail"
    u = ", ".join(ins + [o_u, d])
    pr = ", ".join(["const double *values", "const double *std_devs",
                    f"const double *correlation /* {ni} x {ni} row by row, or NULL */"] + ens + [o_p, g, d])
    return [
        f"/* `{name}` with uncertainty: one rm_pressure_measured for each input. */",
        f"int32_t rm_pressure_{name}_u({u});",
        "",
        f"/* `{name}` with the gradient: values, standard deviations and an optional correlation matrix. */",
        f"int32_t rm_pressure_{name}_propagate({pr});",
        "",
    ]


def build(text):
    out = PREFIX.copy()
    docs = []
    i = 0
    while i < len(text):
        line = text[i].rstrip()
        if line.startswith("///"):
            docs.append(line[3:].strip())
            i += 1
            continue
        if line.startswith("#["):
            i += 1
            continue
        first = comment(first_paragraph(docs))
        m = CONST.match(line)
        if m:
            out += first + [f"#define {m.group(1)} {m.group(2)}", ""]
        elif line.startswith("pub struct rm_pressure_"):
            i, body = read_struct(text, i, line.split()[2])
            out += first + body
        elif ROW.match(line):
            out += table_row(ROW.match(line))
        elif line.startswith('pub unsafe extern "C" fn rm_pressure_'):
            i, body = read_fn(text, i)
            out += first + body
        docs = []
        i += 1
    return "\n".join(out + SUFFIX)


def main():
    body = build([line for p in SRC for line in Path(p).read_text(encoding="utf-8").splitlines()])
    header = Path(HEADER)
    if "--check" in sys.argv:
        current = header.read_text(encoding="utf-8") if header.exists() else None
        if current != body:
            sys.exit("capi header: capi/include/ricemath_pressure.h differs; run tools/gen_capi.py")
        print("capi header: up to date")
    else:
        header.parent.mkdir(parents=True, exist_ok=True)
        header.write_text(body, encoding="utf-8")


main()
