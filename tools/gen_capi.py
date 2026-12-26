"""Writes capi/include/ricemath_pressure.h from the exports of capi/src/lib.rs.

Usage: python3 -I tools/gen_capi.py          write the header
       python3 -I tools/gen_capi.py --check  fail when the committed header differs
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "capi", "src", "lib.rs")
HEADER = os.path.join(ROOT, "capi", "include", "ricemath_pressure.h")

SCALAR = {"i32": "int32_t", "u32": "uint32_t", "i64": "int64_t", "u64": "uint64_t",
          "usize": "size_t", "f64": "double", "c_char": "char", "c_void": "void", "u8": "char"}


def ctype(rust):
    rust = rust.strip()
    m = re.fullmatch(r"\*(const|mut)\s+(.+)", rust)
    if m:
        const = "const " if m.group(1) == "const" else ""
        return f"{const}{ctype(m.group(2))} *"
    return SCALAR.get(rust, rust)


def declare(rust_type, name):
    m = re.fullmatch(r"\[(\w+);\s*(\d+)\]", rust_type.strip())
    if m:
        return f"{ctype(m.group(1))} {name}[{m.group(2)}]"
    t = ctype(rust_type)
    return f"{t}{name}" if t.endswith("*") else f"{t} {name}"


def comment(lines, indent=""):
    out = []
    for line in lines:
        out.append(f"{indent}/* {line} */" if len(lines) == 1 else f"{indent} * {line}")
    if len(lines) > 1:
        out = [f"{indent}/*"] + out + [f"{indent} */"]
    return out


def main():
    text = open(SRC, encoding="utf-8").read().splitlines()
    out = [
        "/* ricemath_pressure.h: written by tools/gen_capi.py from capi/src/lib.rs. Do not edit. */",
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
        first = []
        for d in docs:
            if not d:
                break
            first.append(d)
        m = re.match(r"pub const (RM_PRESSURE_\w+): i32 = (-?\d+);", line)
        if m:
            out += comment(first) + [f"#define {m.group(1)} {m.group(2)}", ""]
        elif line.startswith("pub struct rm_pressure_"):
            name = line.split()[2]
            fields = []
            i += 1
            while text[i].strip() != "}":
                f = re.match(r"\s*pub (\w+): (.+),$", text[i])
                if f:
                    fields.append(f"    {declare(f.group(2), f.group(1))};")
                i += 1
            out += comment(first) + [f"typedef struct {name} {{"] + fields + [f"}} {name};", ""]
        elif line.startswith('pub unsafe extern "C" fn rm_pressure_'):
            sig = line
            while not sig.rstrip().endswith("{"):
                i += 1
                sig += " " + text[i].strip()
            m = re.match(r'pub unsafe extern "C" fn (\w+)\((.*)\) -> (\w+) \{', sig)
            args = []
            for a in [x for x in m.group(2).split(",") if x.strip()]:
                n, t = a.split(":", 1)
                args.append(declare(t, n.strip()))
            out += comment(first) + [f"{ctype(m.group(3))} {m.group(1)}({', '.join(args) or 'void'});", ""]
        docs = []
        i += 1
    out += ["#ifdef __cplusplus", "}", "#endif", "", "#endif", ""]
    body = "\n".join(out)
    if "--check" in sys.argv:
        try:
            current = open(HEADER, encoding="utf-8").read()
        except OSError:
            current = None
        if current != body:
            sys.exit("capi header: capi/include/ricemath_pressure.h differs; run tools/gen_capi.py")
        print("capi header: up to date")
    else:
        os.makedirs(os.path.dirname(HEADER), exist_ok=True)
        open(HEADER, "w", encoding="utf-8").write(body)


main()
