"""Writes wasm/js/functions.js and wasm/js/functions.d.ts from capi/include/ricemath_pressure.h.

Usage: python3 -I tools/gen_js.py          write the files
       python3 -I tools/gen_js.py --check  fail when a committed file differs
"""
import json
import os
import re
import sys
from pathlib import Path

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
HEADER = os.path.join(ROOT, "capi", "include", "ricemath_pressure.h")
OUT_JS = os.path.join(ROOT, "wasm", "js", "functions.js")
OUT_DTS = os.path.join(ROOT, "wasm", "js", "functions.d.ts")
ENUMS = {"shape": "Shape", "ends": "Ends", "edge": "Edge", "criterion": "Criterion"}


def camel(name):
    head, *rest = name.split("_")
    return head + "".join(p.capitalize() for p in rest)


def parse_structs(text):
    structs = {}
    for m in re.finditer(r"typedef struct (\w+) \{(.*?)\} \w+;", text, re.DOTALL):
        off, fields = 0, []
        for t, n, arr in re.findall(r"(\w+) (\w+)(\[\d+\])?;", m.group(2)):
            if arr:
                size = int(arr[1:-1])
                off += size
                continue
            if t == "double":
                off = (off + 7) // 8 * 8
                fields.append([n, "f", off])
                off += 8
            elif t == "int32_t":
                fields.append([n, "i", off])
                off += 4
        structs[m.group(1)] = (fields, (off + 7) // 8 * 8)
    return structs


def parse_functions(text):
    funcs = {}
    for m in re.finditer(r"^int32_t rm_pressure_(\w+)\((.*)\);$", text, re.MULTILINE):
        comments = []

        def keep(c, store=comments):
            store.append(c.group(1).strip())
            return f"§{len(store) - 1}§"

        raw = re.sub(r"\s*/\*(.*?)\*/", keep, m.group(2))
        funcs[m.group(1)] = [parse_param(p.strip(), comments) for p in raw.split(",")]
    return funcs


def parse_param(p, comments):
    note = None
    c = re.search(r"§(\d+)§", p)
    if c:
        note = comments[int(c.group(1))]
        p = p.replace(c.group(0), "").strip()
    found = re.match(r"(.+?)\s*\**(\w+)$", p)
    if found is None:
        sys.exit(f"gen_js: cannot parse parameter {p}")
    t, n = found.groups()
    ptr = "*" in p.replace(n, "")
    return (re.sub(r"const ", "", t).strip(), ptr, n, note)


def out_spec(t, note, structs):
    if t == "double":
        return {"k": "d"}
    if t == "rm_pressure_uncertain":
        return {"k": "u"}
    if t == "rm_pressure_field":
        return {"k": "F", "names": [camel(x.strip()) for x in note.split(":")[1].split(",")]}
    fields, size = structs[t]
    return {"k": "s", "f": [[camel(f[0]), f[1], f[2]] for f in fields], "size": size}


SIMPLE = {"detail": "D", "values": "V", "std_devs": "S", "bad_index": "B"}


def token_for(n, t, ptr, pn, note, structs, extra):
    """Return (token, out) for one parameter."""
    if pn in SIMPLE:
        return SIMPLE[pn], None
    if pn == "correlation":
        extra["n"] = int(note.split()[0])
        return "C", None
    if pn == "gradient":
        extra["g"] = [int(x) for x in re.findall(r"\d+", note)]
        return "G", None
    if pn == "n" and not ptr:
        return "N", None
    if pn in ("out", "outputs"):
        return "O", out_spec(t, note, structs)
    if t == "rm_pressure_measured":
        return "m:" + pn, None
    if t == "double":
        return ("a:" if ptr else "n:") + pn, None
    if t == "int32_t" and pn in ENUMS:
        return "e:" + pn, None
    sys.exit(f"gen_js: cannot map parameter {pn} of {n}")


def build_specs(funcs, structs, base):
    specs = []
    for b in base:
        for suffix in ("", "_u", "_propagate", "_batch"):
            n = b + suffix
            if n not in funcs:
                continue
            tokens, out, extra = [], None, {}
            for t, ptr, pn, note in funcs[n]:
                tok, o = token_for(n, t, ptr, pn, note, structs, extra)
                tokens.append(tok)
                out = o or out
            specs.append((n, tokens, out, extra, suffix))
    return specs


def build_argsof(funcs, base):
    argsof = {}
    for b in base:
        src = b + "_u" if b + "_u" in funcs else b
        if src not in funcs:
            continue
        argsof[b] = [(pn, "e" if pn in ENUMS else "n") for t, ptr, pn, note in funcs[src]
                     if t in ("double", "rm_pressure_measured", "int32_t") and not ptr and pn != "n"]
    return argsof


def ty(pn, k, mode):
    if k == "e":
        return ENUMS[pn]
    return "number | Measured" if mode == "u" else "number"


def field_obj(names):
    return "{ " + "; ".join(f"{x}: Field | null" for x in names) + " }"


def plain_types(js, a, out, uspec):
    res = "number"
    if out and out["k"] == "s":
        res = "{ " + "; ".join(f"{f[0]}: number" for f in out["f"]) + " }"
    ures = field_obj(uspec[2]["names"]) if uspec and uspec[2]["k"] == "F" else "Uncertain"
    lines = []
    for mode, r in (("p", res), ("u", ures)):
        if mode == "u" and not uspec:
            continue
        obj = "{ " + "; ".join(f"{pn}: {ty(pn, k, mode)}" for pn, k in a) + " }"
        pos = ", ".join(f"{pn}: {ty(pn, k, mode)}" for pn, k in a)
        lines.append(f"export function {js}(args: {obj}): {r};")
        lines.append(f"export function {js}({pos}): {r};")
    return lines


def propagate_type(js, a, out, extra):
    ures = "Uncertain" if out["k"] == "u" else field_obj(out["names"])
    obj = "{ " + "; ".join(f"{pn}: {ty(pn, k, 'u')}" for pn, k in a) + "; correlation?: number[][] | null }"
    grad = "[]" if len(extra["g"]) > 1 else ""
    return f"export function {js}(args: {obj}): {{ result: {ures}; gradient: number[]{grad} }};"


def emit(specs, funcs, argsof):
    lines = ["// Written by tools/gen_js.py from capi/include/ricemath_pressure.h. Do not edit.",
             'import { make } from "./runtime.js";', ""]
    d = ["// Written by tools/gen_js.py from capi/include/ricemath_pressure.h. Do not edit.",
         'import type { Measured, Uncertain, Field, Shape, Ends, Edge, Criterion } from "./types";', ""]
    for n, tokens, out, extra, suffix in specs:
        if suffix == "_u":
            continue  # reached through the plain function with an uncertain argument
        b = re.sub(r"_(u|propagate|batch)$", "", n)
        js = camel(b) + {"": "", "_propagate": "Propagate", "_batch": "Batch"}[suffix]
        a = argsof.get(b, [])
        uspec = None
        if suffix == "" and (b + "_u") in funcs:
            uspec = next(s for s in specs if s[0] == b + "_u")
        spec = {"x": n, "t": tokens, "o": out, **extra}
        if uspec:
            spec["u"] = {"x": uspec[0], "t": uspec[1], "o": uspec[2]}
        spec["a"] = [p for p, _ in a]
        if suffix == "" and b not in argsof:
            continue
        lines.append(f"export const {js} = make({json.dumps(spec, separators=(',', ':'))});")
        if suffix == "":
            d.extend(plain_types(js, a, out, uspec))
        elif suffix == "_propagate":
            d.append(propagate_type(js, a, out, extra))
        else:
            ins = "; ".join(f"{t[2:]}: ArrayLike<number>" for t in tokens if t.startswith("a:"))
            d.append(f"export function {js}(args: {{ {ins} }}): Float64Array;")
    return "\n".join(lines) + "\n", "\n".join(d) + "\n"


def main():
    text = Path(HEADER).read_text(encoding="utf-8")
    structs = parse_structs(text)
    funcs = parse_functions(text)
    names = sorted(n for n in funcs if not n.startswith("settings_"))
    base = sorted({re.sub(r"_(u|propagate|batch)$", "", n) for n in names})
    return emit(build_specs(funcs, structs, base), funcs, build_argsof(funcs, base))


if __name__ == "__main__":
    js, dts = main()
    if "--check" in sys.argv:
        bad = [p for p, t in ((OUT_JS, js), (OUT_DTS, dts))
               if not Path(p).exists() or Path(p).read_text(encoding="utf-8") != t]
        if bad:
            sys.exit("gen_js: file differs: " + ", ".join(os.path.relpath(p, ROOT) for p in bad))
    else:
        Path(OUT_JS).parent.mkdir(parents=True, exist_ok=True)
        Path(OUT_JS).write_text(js, encoding="utf-8")
        Path(OUT_DTS).write_text(dts, encoding="utf-8")
