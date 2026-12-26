"""Writes perl/lib/Math/RiceMath/Pressure/Functions.pm from capi/include/ricemath_pressure.h.
Run: python3 -I tools/gen_perl.py          (write)
     python3 -I tools/gen_perl.py --check  (fail when the file differs; used by tools/gate.sh)
The reader of the header is the one of tools/gen_python_functions.py (same rules, same names)."""

import os
import re
import sys
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HEADER = os.path.join(ROOT, "capi", "include", "ricemath_pressure.h")
OUT = os.path.join(ROOT, "perl", "lib", "Math", "RiceMath", "Pressure", "Functions.pm")
P = "rm_pressure_"
GROUPS = {
    "SHAPE": "Shape", "ENDS": "Ends", "COVER_EDGE": "CoverEdge", "COLLAPSE": "CollapseFormula",
    "CRITERION": "Criterion", "LENGTH": "LengthLimitKind", "WARN": "WarningKind",
}
ARG_ENUM = {"shape": "Shape", "ends": "Ends", "edge": "CoverEdge", "criterion": "Criterion"}
SKIP = ("settings_",)
SPECIAL = ("detail", "measured", "uncertain", "budget", "field")


def read_enums(text):
    enums = {}
    for m in re.finditer(r"#define RM_PRESSURE_([A-Z_]+?) (\d+)", text):
        name = m.group(1)
        if name.startswith("LENGTH_MISMATCH"):
            continue
        for group, cls in GROUPS.items():
            if name.startswith(group + "_"):
                enums.setdefault(cls, []).append((name[len(group) + 1:], int(m.group(2))))
                break
    return enums


def read_structs(text):
    structs = {}
    for m in re.finditer(r"typedef struct rm_pressure_(\w+) \{(.*?)\} rm_pressure_\1;", text, re.DOTALL):
        if m.group(1) in SPECIAL:
            continue
        offset, fields = 0, []
        for t, n in re.findall(r"(double|int32_t) (\w+);", m.group(2)):
            if t == "double":
                offset = (offset + 7) // 8 * 8
                fields.append((n, "d", offset))
                offset += 8
            else:
                fields.append((n, "i", offset))
                offset += 4
        structs[m.group(1)] = (fields, (offset + 7) // 8 * 8)
    return structs


def read_params(params):
    args, out = [], None
    for part in params.split(", "):
        t, _, n = part.rpartition(" ")
        n = n.lstrip("*")
        if n == "out":
            out = t.replace(P, "").replace("*", "").strip()
        elif n != "detail":
            args.append((n, "e" if t == "int32_t" else "d"))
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
            props[name[:-10]] = [x.strip() for x in f.group(2).split(",")] if f else []
        elif not (name.startswith(SKIP) or name.endswith(("_u", "_batch"))):
            args, out = read_params(params)
            funcs[name] = (args, out, doc)
    return funcs, props


def read_settings():
    rows = []
    path = os.path.join(ROOT, "spec", "constants.tsv")
    with open(path, encoding="utf-8") as f:
        lines = [x.rstrip("\n").split("\t") for x in f if x.strip() and not x.startswith("#")]
    first = lines[1][0]
    for set_name, field, _v, _sd, unit, source, locator, *_note in lines[1:]:
        if set_name == first:
            rows.append(("constants." + field, unit, f"{source}, {locator}" if locator else source))
    return rows


def q(text):
    return "'" + text.replace("\\", "\\\\").replace("'", "\\'") + "'"


def generate():
    text = Path(HEADER).read_text(encoding="utf-8")
    enums, structs = read_enums(text), read_structs(text)
    funcs, props = read_funcs(text)
    if not funcs:
        sys.exit("gen_perl: no function found in the header")
    o = ["# Written by tools/gen_perl.py from capi/include/ricemath_pressure.h. Generated: do not edit.",
         "package Math::RiceMath::Pressure::Functions;", "use strict;", "use warnings;", "",
         "our $VERSION = '0.1.0';", "", "our %ENUMS = ("]
    for cls, members in enums.items():
        o.append("    %s => { %s }," % (cls, ", ".join("%s => %d" % m for m in members)))
    o += [");", "", "our %STRUCTS = ("]
    for sname, (fields, size) in structs.items():
        fl = ", ".join("[%s, %s, %d]" % (q(n), q(k), off) for n, k, off in fields)
        o.append("    %s => { size => %d, fields => [%s] }," % (sname, size, fl))
    o += [");", "", "our %FUNCTIONS = ("]
    for name, (args, out, doc) in funcs.items():
        al = ", ".join(
            "[%s, 'd']" % q(n) if k == "d" else "[%s, 'e', %s]" % (q(n), q(ARG_ENUM[n])) for n, k in args)
        if out == "double":
            outs = "out => 'double'"
        else:
            outs = "out => %s" % q(out)
        u = props.get(name)
        us = "undef" if u is None else "[%s]" % ", ".join(q(x) for x in u)
        o.append("    %s => { doc => %s, args => [%s], %s, uncertain => %s }," % (name, q(doc), al, outs, us))
    o += [");", "", "# key, unit, citation of each setting of the default set (spec/constants.tsv)", "our @SETTINGS = ("]
    for key, unit, cite in read_settings():
        o.append("    [%s, %s, %s]," % (q(key), q(unit), q(cite)))
    o += [");", ""]
    for name in funcs:
        o.append("sub %s { return Math::RiceMath::Pressure::call_function( %s, @_ ); }" % (name, q(name)))
    o += ["", "our @NAMES = qw(" + " ".join(funcs) + ");", "", "1;", ""]
    return "\n".join(o)


README = os.path.join(ROOT, "perl", "README.md")
BEGIN, END = "<!-- functions:begin -->", "<!-- functions:end -->"


def read_spec(name):
    spec = {}
    path = os.path.join(ROOT, "spec", "functions", name + ".yaml")
    for line in Path(path).read_text(encoding="utf-8").split("\n"):
        m = re.match(r'(\w+): "(.*)"$', line.rstrip())
        if m:
            spec[m.group(1)] = m.group(2)
    return spec


def readme_functions():
    text = Path(HEADER).read_text(encoding="utf-8")
    enums = read_enums(text)
    funcs, props = read_funcs(text)
    out = []
    for name, (args, ret, doc) in funcs.items():
        spec = read_spec(name)
        words = []
        for n, k in args:
            words.append(n if k == "d" else "%s (%s)" % (n, "/".join(m.lower() for m, _ in enums[ARG_ENUM[n]])))
        out.append("### `%s`" % name)
        out.append("")
        out.append(doc)
        out.append("")
        out.append("- Inputs: %s." % ", ".join(words))
        out.append("- Units: %s." % spec.get("units", ""))
        out.append("- Valid range: %s." % spec.get("range", ""))
        out.append("- Result: %s." % ("one number" if ret == "double" else "a hash with the keys " + ", ".join(f for f, _, _ in read_structs(text)[ret][0])))
        out.append("- With `std_dev`: %s." % ("yes" if name in props else "no"))
        out.append("")
    return "\n".join(out)


def readme_text():
    with open(README, encoding="utf-8") as f:
        old = f.read()
    a, b = old.index(BEGIN) + len(BEGIN), old.index(END)
    return old[:a] + "\n\n" + readme_functions() + old[b:]


def main():
    text = generate()
    if "--check" in sys.argv:
        try:
            with open(README, encoding="utf-8") as f:
                same = f.read() == readme_text()
        except (OSError, ValueError):
            same = False
        if not same:
            sys.exit("gen_perl: the function list of perl/README.md differs; run tools/gen_perl.py")
    if "--check" in sys.argv:
        try:
            with open(OUT, encoding="utf-8") as f:
                same = f.read() == text
        except OSError:
            same = False
        if not same:
            sys.exit("gen_perl: perl/lib/Math/RiceMath/Pressure/Functions.pm differs; run tools/gen_perl.py")
        return
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)
    if os.path.exists(README):
        new = readme_text()
        with open(README, "w", encoding="utf-8") as f:
            f.write(new)


main()
