"""Writes perl/lib/Math/RiceMath/Pressure/Functions.pm from capi/include/ricemath_pressure.h.
Run: python3 -I tools/gen_perl.py          (write)
     python3 -I tools/gen_perl.py --check  (fail when the file differs; used by tools/gate.sh)
The reader of the header is the one of tools/gen_python_functions.py (same rules, same names)."""

import importlib.util
import os
import re
import sys
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HEADER = os.path.join(ROOT, "capi", "include", "ricemath_pressure.h")
OUT = os.path.join(ROOT, "perl", "lib", "Math", "RiceMath", "Pressure", "Functions.pm")
P = "rm_pressure_"
_spec = importlib.util.spec_from_file_location("gen_python_functions", os.path.join(ROOT, "tools", "gen_python_functions.py"))
assert _spec is not None and _spec.loader is not None
_py = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_py)
read_spec = _py.read_spec


def read_params(params):
    args, out = _py.read_params(params)
    return [(n, "e" if k == "enum" else "d") for n, k in args], out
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


def read_batches(text):
    batches = {}
    for name, params in re.findall(r"int32_t rm_pressure_(\w+_batch)\((.*?)\);", text):
        batches[name] = re.findall(r"const double \*(\w+)", params)
    return batches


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
        body = ", ".join(f"{k} => {v}" for k, v in members)
        o.append(f"    {cls} => {{ {body} }},")
    o += [");", "", "our %STRUCTS = ("]
    for sname, (fields, size) in structs.items():
        fl = ", ".join(f"[{q(n)}, {q(k)}, {off}]" for n, k, off in fields)
        o.append(f"    {sname} => {{ size => {size}, fields => [{fl}] }},")
    o += [");", "", "our %FUNCTIONS = ("]
    for name, (args, out, doc) in funcs.items():
        al = ", ".join(
            f"[{q(n)}, 'd']" if k == "d" else f"[{q(n)}, 'e', {q(ARG_ENUM[n])}]" for n, k in args)
        outs = "out => 'double'" if out == "double" else f"out => {q(out)}"
        u = props.get(name)
        us = "undef" if u is None else "[" + ", ".join(q(x) for x in u) + "]"
        o.append(f"    {name} => {{ doc => {q(doc)}, args => [{al}], {outs}, uncertain => {us} }},")
    o += [");", "", "our %BATCHES = ("]
    for name, args in read_batches(text).items():
        o.append(f"    {name} => [" + ", ".join(q(n) for n in args) + "],")
    o += [");", "", "our %INFO_FIELDS = ("]
    for name, value in re.findall(r"#define RM_PRESSURE_INFO_(\w+) (\d+)", text):
        o.append(f"    {name.lower()} => {value},")
    o += [");", "", "# key, unit, citation of each setting of the default set (spec/constants.tsv)", "our @SETTINGS = ("]
    o += [f"    [{q(key)}, {q(unit)}, {q(cite)}]," for key, unit, cite in read_settings()]
    o += [");", ""]
    o += [f"sub {name} {{ return Math::RiceMath::Pressure::call_function( {q(name)}, @_ ); }}" for name in funcs]
    o += [f"sub {name} {{ return Math::RiceMath::Pressure::call_batch( {q(name)}, @_ ); }}" for name in read_batches(text)]
    o += ["sub settings_info { return Math::RiceMath::Pressure::_settings_info(@_); }",
          "sub settings_info_count { return Math::RiceMath::Pressure::_settings_info_count(@_); }"]
    o += ["", "our @NAMES = qw(" + " ".join([*funcs, *read_batches(text), "settings_info", "settings_info_count"]) + ");", "", "1;", ""]
    return "\n".join(o)


README = os.path.join(ROOT, "perl", "README.md")
BEGIN, END = "<!-- functions:begin -->", "<!-- functions:end -->"


def readme_functions():
    text = Path(HEADER).read_text(encoding="utf-8")
    enums = read_enums(text)
    funcs, props = read_funcs(text)
    out = []
    for name, (args, ret, doc) in funcs.items():
        spec = read_spec(name)
        words = []
        for n, k in args:
            choices = "/".join(m.lower() for m, _ in enums[ARG_ENUM[n]]) if k != "d" else ""
            words.append(n if k == "d" else f"{n} ({choices})")
        out.append(f"### `{name}`")
        out.append("")
        out.append(doc)
        out.append("")
        keys = ", ".join(f for f, _, _ in read_structs(text)[ret][0]) if ret != "double" else ""
        result = "one number" if ret == "double" else "a hash with the keys " + keys
        out.append(f"- Inputs: {', '.join(words)}.")
        out.append(f"- Units: {spec.get('units', '')}.")
        out.append(f"- Valid range: {spec.get('range', '')}.")
        out.append(f"- Result: {result}.")
        out.append(f"- With `std_dev`: {'yes' if name in props else 'no'}.")
        out.append("")
    for name, args in read_batches(text).items():
        out += [f"### `{name}`", "", f"- Inputs: {', '.join(args)}, each an array reference of the same length.",
                f"- Units and range: as `{name.removesuffix('_batch')}` above.",
                "- Result: an array reference of numbers, in input order; empty arrays give an empty array.",
                "- Errors: a Pressure::Error with `bad_index` (zero based) for a rejected row; unequal lengths are refused.",
                "- Options: none; inputs are plain numbers.", ""]
    out += ["### `settings_info_count`", "", "`settings_info_count()` gives the number of metadata entries in the C library.", "",
            "### `settings_info`", "", "`settings_info($index, $field)` gives one metadata field as text. The index is zero based.",
            "The field is `key`, `unit`, `citation`, `locator` or `text`, or its C integer value.",
            "An invalid index or field raises a Pressure::Error. These entries describe settings fields, not individual constants.", ""]
    return "\n".join(out)


def readme_text():
    old = Path(README).read_text(encoding="utf-8")
    a, b = old.index(BEGIN) + len(BEGIN), old.index(END)
    return old[:a] + "\n\n" + readme_functions() + old[b:]


def main():
    text = generate()
    if "--check" in sys.argv:
        try:
            same = Path(README).read_text(encoding="utf-8") == readme_text()
        except (OSError, ValueError):
            same = False
        if not same:
            sys.exit("gen_perl: the function list of perl/README.md differs; run tools/gen_perl.py")
    if "--check" in sys.argv:
        try:
            same = Path(OUT).read_text(encoding="utf-8") == text
        except OSError:
            same = False
        if not same:
            sys.exit("gen_perl: perl/lib/Math/RiceMath/Pressure/Functions.pm differs; run tools/gen_perl.py")
        return
    Path(OUT).parent.mkdir(parents=True, exist_ok=True)
    Path(OUT).write_text(text, encoding="utf-8")
    if Path(README).exists():
        Path(README).write_text(readme_text(), encoding="utf-8")


main()
