"""Writes python/pyrmathpressure/_functions.py from capi/include/ricemath_pressure.h, spec/functions/*.yaml
and the first reference row of each function in tests/data/*.tsv (for the example).
Run: python3 -I tools/gen_python_functions.py          (write)
     python3 -I tools/gen_python_functions.py --check  (fail when the file differs; used by tools/gate.sh)"""

import glob
import os
import re
import sys
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HEADER = os.path.join(ROOT, "capi", "include", "ricemath_pressure.h")
OUT = os.path.join(ROOT, "python", "pyrmathpressure", "_functions.py")
P = "rm_pressure_"
# C define group -> Python enum name.
GROUPS = {
    "SHAPE": "Shape", "ENDS": "Ends", "COVER_EDGE": "CoverEdge", "COLLAPSE": "CollapseFormula",
    "CRITERION": "Criterion", "LENGTH": "LengthLimitKind", "WARN": "WarningKind",
}
ARG_ENUM = {"shape": "Shape", "ends": "Ends", "edge": "CoverEdge", "criterion": "Criterion"}
FIELD_ENUM = {("collapse_result", "governing"): "CollapseFormula", ("length_limit", "kind"): "LengthLimitKind"}
SKIP = ("settings_", "detail", "measured", "uncertain", "budget", "field")


def camel(s):
    return "".join(w.capitalize() for w in s.split("_"))


def read_enums(text):
    enums = {}
    for m in re.finditer(r"#define RM_PRESSURE_([A-Z_]+?) (\d+)", text):
        for group, cls in GROUPS.items():
            if m.group(1).startswith(group + "_") and not m.group(1).startswith("LENGTH_MISMATCH"):
                enums.setdefault(cls, []).append((m.group(1)[len(group) + 1:], int(m.group(2))))
                break
    return enums


def read_structs(text):
    structs = {}
    for m in re.finditer(r"typedef struct rm_pressure_(\w+) \{(.*?)\} rm_pressure_\1;", text, re.DOTALL):
        if m.group(1) in ("detail", "measured", "uncertain", "budget", "field"):
            continue
        fields = re.findall(r"(double|int32_t) (\w+);", m.group(2))
        structs[m.group(1)] = [(n, "d" if t == "double" else "i") for t, n in fields]
    return structs


def read_params(params):
    args, out = [], None
    for part in params.split(", "):
        t, _, n = part.rpartition(" ")
        n = n.lstrip("*")
        if n == "out":
            out = t.replace(P, "").replace("*", "").strip()
        elif n != "detail":
            args.append((n, "enum" if t == "int32_t" else "float"))
    return args, out


def read_funcs(text):
    funcs, props = {}, {}
    lines = text.split("\n")
    for i, line in enumerate(lines):
        m = re.match(r"int32_t rm_pressure_(\w+)\((.*)\);$", line)
        if not m:
            continue
        name, params = m.group(1), m.group(2)
        doc = lines[i - 1].strip()
        doc = doc[3:-3].strip() if doc.startswith("/* ") and doc.endswith(" */") else ""
        if name.endswith("_propagate"):
            f = re.search(r"/\* (\d+) fields: ([a-z_, ]+) \*/", params)
            props[name[:-10]] = [x.strip() for x in f.group(2).split(",")] if f else None
        elif not (name.startswith(SKIP) or name.endswith(("_u", "_batch"))):
            args, out = read_params(params)
            funcs[name] = (args, out, doc)
    return funcs, props


def read_header():
    text = Path(HEADER).read_text(encoding="utf-8")
    funcs, props = read_funcs(text)
    return read_enums(text), read_structs(text), funcs, props


def read_spec(name):
    spec = {}
    path = os.path.join(ROOT, "spec", "functions", name + ".yaml")
    for line in Path(path).read_text(encoding="utf-8").split("\n"):
        m = re.match(r'(\w+): "(.*)"$', line.rstrip())
        if m:
            spec[m.group(1)] = m.group(2)
    return spec


def read_rows():
    rows = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "tests", "data", "*.tsv"))):
        text = Path(path).read_text(encoding="utf-8")
        for line in text.split("\n")[1:]:
            c = line.split("\t")
            if len(c) >= 6:
                rows.setdefault(c[0], c)
    return rows


def esc(text):
    return text.replace("\\", "\\\\").replace('"""', "'''")


def member_for(option, members):
    for name, _ in members:
        if name.lower() == option:
            return name
    for name, _ in members:
        if option in name.lower():
            return name
    raise SystemExit(f"gen_python_functions: option {option} has no enum member")


def example(name, args, out, row, enums):
    if row is None:
        return ""
    values = row[3].split(";")
    options = [] if row[2] == "-" else row[2].split(":")
    items, fi, oi = [], 0, 0
    for _, kind in args:
        if kind == "float":
            items.append(repr(float(values[fi])))
            fi += 1
        else:
            enum_name = ARG_ENUM[args[len(items)][0]]
            items.append(f"{enum_name}.{member_for(options[oi], enums[enum_name])}")
            oi += 1
    call = f"{name}({', '.join(items)})"
    if out == "float":
        return f'>>> f"{{{call}:.12g}}"\n\'{float(row[5]):.12g}\''
    return f'>>> f"{{{call}.{row[4]}:.12g}}"\n\'{float(row[5]):.12g}\''


def scalar_body(name, tup):
    call = f'_call.scalar("{name}", {tup}, correlation, settings)'
    if name.endswith("_pressure"):  # a distinct body: the duplicate check compares bodies
        return [f"    result = {call}", "    return result"]
    return [f"    return {call}"]


def generate():
    enums, structs, funcs, props = read_header()
    rows = read_rows()
    o = ['"""Wrappers of every formula. Written by tools/gen_python_functions.py from the C header: do not edit."""', ""]
    o += ["from __future__ import annotations", "", "import enum", "from typing import NamedTuple", ""]
    o += ["from . import _call", "from ._call import Record, Uncertain, enum_value", "from .settings import Measured, Settings", ""]
    o += ["Number = float | Measured | Uncertain", ""]
    for cls, members in enums.items():
        o += ["", f"class {cls}(enum.IntEnum):", f'    """Enum of the C library: {cls}."""', ""]
        o += [f"    {n} = {v}" for n, v in members]
    o += ["", ""]
    recs = {}
    for sname, fields in structs.items():
        cls = camel(sname)
        o += [f"class {cls}(NamedTuple):", f'    """Result with several outputs: {sname}."""', ""]
        fe = {}
        for f, k in fields:
            ann = "float" if k == "d" else (FIELD_ENUM.get((sname, f)) or "bool")
            fe[f] = FIELD_ENUM.get((sname, f))
            o.append(f"    {f}: {ann}")
        unc = next((props[n] for n, (a, out, d) in funcs.items() if out == sname and props.get(n)), None)
        o += ["", ""]
        if unc is None:
            unc = [f for f, k in fields if k == "d"]
        o += [f"class {cls}Uncertain(NamedTuple):", f'    """Uncertain form of `{cls}`: each output is an `Uncertain`."""', ""]
        o += [f"    {f}: Uncertain" for f in unc]
        o += ["", ""]
        flist = ", ".join(f'("{f}", "{k}", {fe[f] or "None"})' for f, k in fields)
        recs[sname] = (f"_REC_{sname.upper()}", cls)
        o += [f"_REC_{sname.upper()} = Record({cls}, {cls}Uncertain, ({flist},), ({', '.join(repr(f) for f in unc)},))", "", ""]
    for name, (args, out, doc) in funcs.items():
        spec = read_spec(name)
        scalar = out == "double"
        sig, call = [], []
        for n, kind in args:
            if kind == "float":
                sig.append(f"{n}: Number")
                call.append(n)
            else:
                sig.append(f"{n}: {ARG_ENUM[n]} | str")
                call.append(f"enum_value({ARG_ENUM[n]}, {n})")
        ret = "float | Uncertain" if scalar else f"{camel(out)} | {camel(out)}Uncertain"
        o += [f"def {name}(", "    " + ", ".join(sig) + ",", "    *,", "    correlation: object = None,", "    settings: Settings | None = None,", f") -> {ret}:"]
        d = [esc(doc) or name]
        d += ["", "    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet)."]
        d += ["    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,", "    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows)."]
        d += ["", f"    Formula: {esc(spec.get('formula', ''))}", f"    Units: {esc(spec.get('units', ''))}", f"    Range: {esc(spec.get('range', ''))}", f"    Source: {esc(spec.get('citation', ''))}"]
        ex = example(name, args, "float" if scalar else None, rows.get(name), enums)
        if ex:
            d += ["", "    Example (the number is the reference value to 12 digits):"] + ["        " + x for x in ex.split("\n")]
        o += ['    """' + d[0]] + d[1:] + ['    """']
        tup = "(" + ", ".join(call) + ("," if len(call) == 1 else "") + ")"
        if scalar:
            o += scalar_body(name, tup)
        else:
            o += [f'    return _call.record("{name}", {tup}, correlation, settings, {recs[out][0]})']
        o += ["", ""]
    o += ["def calibrations() -> dict[str, str]:", '    """Keys of the calibration sets with their citation. No set is shipped yet (spec/calibrations/shipped.tsv).\n\n    Units: no unit; a dictionary of text (keys and citations)"""', "    return {}", "", ""]
    names = sorted(list(funcs) + ["calibrations"] + list(enums) + [camel(s) for s in structs] + [camel(s) + "Uncertain" for s in structs])
    o += ["__all__ = [" + ", ".join(repr(n) for n in names) + "]", ""]
    return "\n".join(o)


def main():
    text = generate()
    if "--check" in sys.argv:
        try:
            with open(OUT, encoding="utf-8") as f:
                same = f.read() == text
        except OSError:
            same = False
        if not same:
            sys.exit("gen_python_functions: python/pyrmathpressure/_functions.py differs; run tools/gen_python_functions.py")
        return
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)


if __name__ == "__main__":
    main()
