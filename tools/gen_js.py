"""Writes wasm/js/functions.js and wasm/js/functions.d.ts from capi/include/ricemath_pressure.h.

Usage: python3 -I tools/gen_js.py          write the files
       python3 -I tools/gen_js.py --check  fail when a committed file differs
"""
import json
import os
import re
import sys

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
    for m in re.finditer(r"typedef struct (\w+) \{(.*?)\} \w+;", text, re.S):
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
    for m in re.finditer(r"^int32_t rm_pressure_(\w+)\((.*)\);$", text, re.M):
        raw = m.group(2)
        comments = []

        def keep(c):
            comments.append(c.group(1).strip())
            return f"§{len(comments) - 1}§"

        raw = re.sub(r"\s*/\*(.*?)\*/", keep, raw)
        params = []
        for p in raw.split(","):
            p = p.strip()
            note = None
            c = re.search(r"§(\d+)§", p)
            if c:
                note = comments[int(c.group(1))]
                p = p.replace(c.group(0), "").strip()
            t, n = re.match(r"(.+?)\s*\**(\w+)$", p).groups()
            ptr = "*" in p.replace(n, "")
            params.append((re.sub(r"const ", "", t).strip(), ptr, n, note))
        funcs[m.group(1)] = params
    return funcs


def main():
    text = open(HEADER, encoding="utf-8").read()
    structs = parse_structs(text)
    funcs = parse_functions(text)
    specs, dts = [], []
    names = sorted(n for n in funcs if not n.startswith("settings_"))
    base = sorted({re.sub(r"_(u|propagate|batch)$", "", n) for n in names})
    for b in base:
        for suffix in ("", "_u", "_propagate", "_batch"):
            n = b + suffix
            if n not in funcs:
                continue
            tokens, args, out, extra = [], [], None, {}
            for t, ptr, pn, note in funcs[n]:
                if pn == "detail":
                    tokens.append("D")
                elif pn == "values":
                    tokens.append("V")
                elif pn == "std_devs":
                    tokens.append("S")
                elif pn == "correlation":
                    tokens.append("C")
                    extra["n"] = int(note.split()[0])
                elif pn == "gradient":
                    tokens.append("G")
                    extra["g"] = [int(x) for x in re.findall(r"\d+", note)]
                elif pn == "bad_index":
                    tokens.append("B")
                elif pn == "n" and not ptr:
                    tokens.append("N")
                elif pn in ("out", "outputs"):
                    tokens.append("O")
                    if t == "double":
                        out = {"k": "d"}
                    elif t == "rm_pressure_uncertain":
                        out = {"k": "u"}
                    elif t == "rm_pressure_field":
                        names_ = [x.strip() for x in note.split(":")[1].split(",")]
                        out = {"k": "F", "names": [camel(x) for x in names_]}
                    else:
                        fields, size = structs[t]
                        out = {"k": "s", "f": [[camel(f[0]), f[1], f[2]] for f in fields], "size": size}
                elif t == "rm_pressure_measured":
                    tokens.append("m:" + pn)
                    args.append((pn, "m"))
                elif t == "double" and ptr:
                    tokens.append("a:" + pn)
                    args.append((pn, "a"))
                elif t == "double":
                    tokens.append("n:" + pn)
                    args.append((pn, "n"))
                elif t == "int32_t" and pn in ENUMS:
                    tokens.append("e:" + pn)
                    args.append((pn, "e"))
                else:
                    sys.exit(f"gen_js: cannot map parameter {pn} of {n}")
            if suffix == "_propagate":
                args = [(f"{pn}", k) for pn, k in args if k == "e"]
                tokens = [t for t in tokens]
            specs.append((n, tokens, out, extra, suffix))
    # Argument names of each function come from its _u (or plain) form.
    argsof = {}
    for b in base:
        src = b + "_u" if b + "_u" in funcs else b
        if src not in funcs:
            continue
        argsof[b] = [(pn, "e" if pn in ENUMS else "n") for t, ptr, pn, note in funcs[src]
                     if t in ("double", "rm_pressure_measured", "int32_t") and not ptr and pn != "n"]
    lines = ["// Written by tools/gen_js.py from capi/include/ricemath_pressure.h. Do not edit.",
             'import { make } from "./runtime.js";', ""]
    d = ["// Written by tools/gen_js.py from capi/include/ricemath_pressure.h. Do not edit.",
         'import type { Measured, Uncertain, Field, Shape, Ends, Edge, Criterion } from "./types";', ""]
    for n, tokens, out, extra, suffix in specs:
        b = re.sub(r"_(u|propagate|batch)$", "", n)
        js = camel(b) + {"": "", "_u": "U", "_propagate": "Propagate", "_batch": "Batch"}[suffix]
        a = argsof.get(b, [])
        if suffix == "_u":
            continue  # reached through the plain function with an uncertain argument
        plain_has_u = (b + "_u") in funcs
        uspec = None
        if suffix == "" and plain_has_u:
            uspec = next(s for s in specs if s[0] == b + "_u")
        spec = {"x": n, "t": tokens, "o": out, **{k: v for k, v in extra.items()}}
        if uspec:
            spec["u"] = {"x": uspec[0], "t": uspec[1], "o": uspec[2]}
        spec["a"] = [p for p, _ in a]
        if suffix == "" and b not in argsof:
            continue
        lines.append(f"export const {js} = make({json.dumps(spec, separators=(',', ':'))});")
        # types
        def ty(pn, k, mode):
            if k == "e":
                return ENUMS[pn]
            if mode == "u":
                return "number | Measured"
            return "number"
        if suffix == "":
            res = {"d": "number", "s": "{ " + "; ".join(f"{f[0]}: number" for f in (out or {}).get("f", [])) + " }"}.get((out or {}).get("k"), "number")
            ures = "Uncertain"
            if uspec and uspec[2]["k"] == "F":
                ures = "{ " + "; ".join(f"{x}: Field | null" for x in uspec[2]["names"]) + " }"
            obj = lambda m: "{ " + "; ".join(f"{pn}: {ty(pn, k, m)}" for pn, k in a) + " }"
            pos = lambda m: ", ".join(f"{pn}: {ty(pn, k, m)}" for pn, k in a)
            d.append(f"export function {js}(args: {obj('p')}): {res};")
            d.append(f"export function {js}({pos('p')}): {res};")
            if uspec:
                d.append(f"export function {js}(args: {obj('u')}): {ures};")
                d.append(f"export function {js}({pos('u')}): {ures};")
        elif suffix == "_propagate":
            pres = out
            ures = "Uncertain" if out["k"] == "u" else "{ " + "; ".join(f"{x}: Field | null" for x in out["names"]) + " }"
            obj = "{ " + "; ".join(f"{pn}: {ty(pn, k, 'u')}" for pn, k in a) + "; correlation?: number[][] | null }"
            d.append(f"export function {js}(args: {obj}): {{ result: {ures}; gradient: number[]{'[]' if len(extra['g']) > 1 else ''} }};")
        else:
            ins = "; ".join(f"{t[2:]}: ArrayLike<number>" for t in tokens if t.startswith("a:"))
            d.append(f"export function {js}(args: {{ {ins} }}): Float64Array;")
    return "\n".join(lines) + "\n", "\n".join(d) + "\n"


if __name__ == "__main__":
    js, dts = main()
    if "--check" in sys.argv:
        bad = [p for p, t in ((OUT_JS, js), (OUT_DTS, dts)) if not os.path.exists(p) or open(p, encoding="utf-8").read() != t]
        if bad:
            sys.exit("gen_js: file differs: " + ", ".join(os.path.relpath(p, ROOT) for p in bad))
    else:
        os.makedirs(os.path.dirname(OUT_JS), exist_ok=True)
        open(OUT_JS, "w", encoding="utf-8").write(js)
        open(OUT_DTS, "w", encoding="utf-8").write(dts)
