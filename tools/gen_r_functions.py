"""Writes r/src/functions.c (one thunk for each C call and the table of them), r/R/functions.R (the R
functions) and r/R/describe_data.R (unit and citation of each setting) from capi/include/ricemath_pressure.h
and spec/constants.tsv.
Run: python3 -I tools/gen_r_functions.py          (write)
     python3 -I tools/gen_r_functions.py --check  (fail when a file differs; used by tools/gate.sh)"""

import os
import re
import sys
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HEADER = Path(ROOT, "capi", "include", "ricemath_pressure.h")
GROUPS = {"SHAPE": "shape", "ENDS": "ends", "COVER_EDGE": "edge", "CRITERION": "criterion"}
SKIP = ("settings_", "detail", "measured", "uncertain", "budget", "field")
STRUCT_SKIP = ("detail", "measured", "uncertain", "budget", "field")


def enums(text):
    found = {}
    for m in re.finditer(r"#define RM_PRESSURE_([A-Z_]+?) (\d+)", text):
        for group, arg in GROUPS.items():
            if m.group(1).startswith(group + "_"):
                found.setdefault(arg, []).append((m.group(1)[len(group) + 1:].lower(), int(m.group(2))))
                break
    return found


def structs(text):
    found = {}
    for m in re.finditer(r"typedef struct rm_pressure_(\w+) \{(.*?)\} rm_pressure_\1;", text, re.DOTALL):
        if m.group(1) not in STRUCT_SKIP:
            found[m.group(1)] = re.findall(r"(double|int32_t) (\w+);", m.group(2))
    return found


def functions(text):
    plain, props = {}, {}
    for line in text.split("\n"):
        m = re.match(r"int32_t rm_pressure_(\w+)\((.*)\);$", line)
        if not m:
            continue
        name, params = m.groups()
        if name.endswith("_propagate"):
            f = re.search(r"(\d+) fields: ([a-z_, ]+) \*/", params)
            props[name[:-10]] = [x.strip() for x in f.group(2).split(",")] if f else []
        elif not (name.startswith(SKIP) or name.endswith(("_u", "_batch"))):
            args, out = [], None
            for part in params.split(", "):
                t, _, n = part.rpartition(" ")
                n = n.lstrip("*")
                if n == "out":
                    out = t.replace("rm_pressure_", "").replace("*", "").strip()
                elif n != "detail":
                    args.append((n, "i" if t == "int32_t" else "d"))
            plain[name] = (args, out)
    return plain, props


def gen_c(plain, props, recs):
    o = ['/* Written by tools/gen_r_functions.py from capi/include/ricemath_pressure.h. Do not edit. */',
         '#include <stddef.h>', '#include "glue.h"', '']
    rows = []
    for name, (args, out) in plain.items():
        dn = [i for i, (_, k) in enumerate(args) if k == "d"]
        call, di, ii = [], 0, 0
        for _, k in args:
            if k == "d":
                call.append(f"d[{di}]")
                di += 1
            else:
                call.append(f"k[{ii}]")
                ii += 1
        ctype = "double" if out == "double" else f"rm_pressure_{out}"
        o.append(f"static int f_{name}(const double *d, const int *k, void *o, rm_pressure_detail *e) {{ (void)d; (void)k; "
                 f"return rm_pressure_{name}({', '.join(call)}{', ' if call else ''}({ctype} *)o, e); }}")
        pcall = ""
        if name in props:
            ints = ", ".join(f"k[{j}]" for j in range(ii))
            pty = "rm_pressure_uncertain" if out == "double" else "rm_pressure_field"
            o.append(f"static int p_{name}(const double *v, const double *s, const double *c, const int *k, void *o, double *g, "
                     f"rm_pressure_detail *e) {{ (void)k; return rm_pressure_{name}_propagate(v, s, c, {ints}{', ' if ii else ''}({pty} *)o, g, e); }}")
            pcall = f"p_{name}"
        if out == "double":
            fields = [("value", "d", "0")]
            size = "sizeof(double)"
            unc = ["value"]
        else:
            fields = [(f, "d" if t == "double" else "i", f"offsetof(rm_pressure_{out}, {f})") for t, f in recs[out]]
            size = f"sizeof(rm_pressure_{out})"
            unc = props.get(name) or [f for f, k, _ in fields if k == "d"]
        fl = f"fl_{name}"
        o.append(f"static const rm_field {fl}[] = {{" + ", ".join(f'{{"{f}", \'{k}\', {off}}}' for f, k, off in fields) + "};")
        ul = ", ".join(f'"{u}"' for u in unc)
        o.append(f"static const char *const un_{name}[] = {{{ul}}};")
        names = ", ".join(f'"{n}"' for n, k in args)
        o.append(f"static const char *const an_{name}[] = {{{names or 'NULL'}}};")
        rows.append(f'    {{"{name}", {len(dn)}, {len(args) - len(dn)}, {1 if out == "double" else 0}, {len(fields)}, {fl}, '
                    f"{len(unc)}, un_{name}, an_{name}, {size}, f_{name}, {pcall or 'NULL'}}},")
    o += ["", "const rm_function rm_functions[] = {"] + rows + ["};", f"const int rm_function_count = {len(rows)};", ""]
    return "\n".join(o)




def gen_r(plain, props, enum_map, recs):
    o = ["# Written by tools/gen_r_functions.py from the C header. Do not edit.", ""]
    for arg, members in enum_map.items():
        vals = ", ".join(f"{n} = {v}L" for n, v in members)
        o.append(f".rm_enum_{arg} <- c({vals})")
    o.append("")
    names = []
    for name, (args, out) in plain.items():
        names.append(name)
        sig = ", ".join(n for n, _ in args)
        nums = [n for n, k in args if k == "d"]
        ints = [n for n, k in args if k == "i"]
        o.append(f"{name} <- function({sig}{', ' if sig else ''}std_dev = NULL, correlation = NULL, settings = NULL) {{")
        o.append(f'  .rm_call("{name}", list({", ".join(f"{n} = {n}" for n in nums)}), '
                 f'list({", ".join(f"{n} = .rm_enum(.rm_enum_{n}, {n}, \"{n}\")" for n in ints)}), std_dev, correlation, settings)')
        o += ["}", ""]
    o.append("rm_function_names <- c(" + ", ".join(f'"{n}"' for n in names) + ")")
    return "\n".join(o) + "\n", names


def gen_describe():
    rows = [l.rstrip("\n").split("\t") for l in Path(ROOT, "spec", "constants.tsv").read_text(encoding="utf-8").splitlines()
            if l.strip() and not l.startswith("#")]
    o = ["# Written by tools/gen_r_functions.py from spec/constants.tsv. Do not edit.",
         "# set, key, unit, citation", ".rm_describe_data <- data.frame(", "  set = c(", ]
    def q(s):
        return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
    sets, keys, units, cites = [], [], [], []
    for s, field, _v, _sd, unit, source, locator, *_ in rows[1:]:
        sets.append(q(s)); keys.append(q("constants." + field)); units.append(q(unit))
        cites.append(q(f"{source}, {locator}" if locator else source))
    for label, vals in (("set", sets), ("key", keys), ("unit", units), ("citation", cites)):
        if label != "set":
            o.append(f"  {label} = c(")
        else:
            o[-1] = "  set = c("
        o.append(",\n".join("    " + v for v in vals))
        o.append("  ),")
    o.append("  stringsAsFactors = FALSE)")
    return "\n".join(o) + "\n"


def gen_namespace(names):
    fixed = ["settings", "settings_from_file", "settings_from_env", "set_default_settings", "settings_yaml", "describe_settings",
             "settings_get", "settings_set", "settings_apply_yaml", "settings_apply_env_text", "settings_fingerprint"]
    o = ["# Written by tools/gen_r_functions.py. Do not edit.", "useDynLib(ricemathpressure, .registration = TRUE, .fixes = \"C_\")"]
    o += [f"export({n})" for n in fixed + names]
    o += ['S3method(print, ricemath_pressure_settings)', 'S3method(format, ricemath_pressure_settings)',
          'S3method(as.data.frame, ricemath_pressure_uncertain)']
    return "\n".join(o) + "\n"


def gen_man(names):
    al = "\n".join(f"\\alias{{{n}}}" for n in names)
    usage = "\n".join(f"{n}(...)" for n in names[:1])
    return ("% Written by tools/gen_r_functions.py. Do not edit.\n\\name{ricemath_pressure_functions}\n"
            "\\alias{ricemath_pressure_functions}\n" + al + "\n\\title{Formulas for vessels and pipes under pressure}\n"
            "\\description{Each function takes vectors in SI units and the arguments \\code{std_dev}, \\code{correlation} and\n"
            "\\code{settings}. See the user page r/README.md for the list with units.}\n"
            "\\usage{" + usage + "}\n\\arguments{\\item{...}{The inputs of the function, as in the table of r/README.md.}}\n"
            "\\value{A numeric vector, a named list of vectors, or (with \\code{std_dev}) uncertain results.}\n")


def gen_readme(names):
    path = Path(ROOT, "r", "README.md")
    text = path.read_text(encoding="utf-8")
    rows = ["| Function | Units |", "|---|---|"]
    for n in names:
        units = ""
        for line in Path(ROOT, "spec", "functions", n + ".yaml").read_text(encoding="utf-8").splitlines():
            if line.startswith("units:"):
                units = line.split('"')[1]
        rows.append(f"| `{n}` | {units} |")
    a, b = "<!-- functions:start -->", "<!-- functions:end -->"
    head, rest = text.split(a)
    tail = rest.split(b)[1]
    return head + a + "\n" + "\n".join(rows) + "\n" + b + tail


def build():
    text = HEADER.read_text(encoding="utf-8")
    plain, props = functions(text)
    recs = structs(text)
    em = enums(text)
    rcode, names = gen_r(plain, props, em, recs)
    return {
        "r/src/functions.c": gen_c(plain, props, recs),
        "r/R/functions.R": rcode,
        "r/R/describe_data.R": gen_describe(),
        "r/NAMESPACE": gen_namespace(names),
        "r/README.md": gen_readme(names),
        "r/man/ricemath_pressure_functions.Rd": gen_man(names),
    }


def main():
    files = build()
    for rel, body in files.items():
        path = Path(ROOT, rel)
        if "--check" in sys.argv:
            if not path.is_file() or path.read_text(encoding="utf-8") != body:
                sys.exit(f"gen_r_functions: {rel} differs; run tools/gen_r_functions.py")
        else:
            path.write_text(body, encoding="utf-8")


main()
