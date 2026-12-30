"""Write the Swift wrapper files and the function table of swift/README.md.

The input is capi/include/ricemath_pressure.h and spec/functions/*.yaml.
Run: python3 -I tools/gen_swift.py          (write the files)
     python3 -I tools/gen_swift.py --check  (fail when a file differs; used by swift/gate.sh)
"""

import re
import sys
from pathlib import Path
from typing import NamedTuple

ROOT = Path(__file__).resolve().parent.parent
HEADER = ROOT / "capi" / "include" / "ricemath_pressure.h"
SOURCES = ROOT / "swift" / "Sources" / "RiceMathPressure"
TESTS = ROOT / "swift" / "tests" / "RiceMathPressureTests"
README = ROOT / "swift" / "README.md"
MARK_START = "<!-- functions:start -->"
MARK_END = "<!-- functions:end -->"
BANNER = "// DO NOT EDIT: written by tools/gen_swift.py from capi/include/ricemath_pressure.h."
ENUM_GROUPS = {
    "SHAPE": "Shape",
    "ENDS": "Ends",
    "COVER_EDGE": "CoverEdge",
    "COLLAPSE": "CollapseFormula",
    "CRITERION": "Criterion",
    "LENGTH": "LengthLimitKind",
}
ARG_ENUM = {"shape": "Shape", "ends": "Ends", "edge": "CoverEdge", "criterion": "Criterion"}
FIELD_ENUM = {
    ("collapse_result", "governing"): "CollapseFormula",
    ("length_limit", "kind"): "LengthLimitKind",
}
SKIP_STRUCTS = ("detail", "measured", "uncertain", "budget", "field")
KEYWORDS = {"in", "is", "as", "for", "var", "let", "func", "repeat", "default", "self", "init"}


class Func(NamedTuple):
    """One plain function of the header."""

    name: str
    args: list[tuple[str, str]]
    out: str
    doc: str


class Batch(NamedTuple):
    """One bulk call of the header."""

    name: str
    inputs: list[str]
    doc: str


class Header(NamedTuple):
    """The parts of the header that the generator uses."""

    enums: dict[str, list[tuple[str, int]]]
    structs: dict[str, list[tuple[str, str]]]
    funcs: list[Func]
    fields: dict[str, list[str] | None]
    batches: list[Batch]


def camel(name: str) -> str:
    """Return the upper camel case form of a snake case name."""
    return "".join(word.capitalize() for word in name.split("_"))


def lower_camel(name: str) -> str:
    """Return the lower camel case form of a snake case name."""
    text = camel(name)
    return text[:1].lower() + text[1:]


def arg(name: str) -> str:
    """Return a Swift name for an argument, with quotes when it is a keyword."""
    text = lower_camel(name)
    return f"`{text}`" if text in KEYWORDS else text


def plain(text: str) -> str:
    """Return a text that is safe in a Swift comment line."""
    return re.sub(r"\s+", " ", text.replace("`", "")).strip()


def read_enums(text: str) -> dict[str, list[tuple[str, int]]]:
    """Read the enum groups from the defines of the header."""
    enums: dict[str, list[tuple[str, int]]] = {}
    for match in re.finditer(r"#define RM_PRESSURE_([A-Z_]+?) (\d+)", text):
        word, code = match.group(1), int(match.group(2))
        for prefix, cls in ENUM_GROUPS.items():
            if word.startswith(prefix + "_") and not word.startswith("LENGTH_MISMATCH"):
                enums.setdefault(cls, []).append((word[len(prefix) + 1 :], code))
                break
    return enums


def read_structs(text: str) -> dict[str, list[tuple[str, str]]]:
    """Read the result structs: name to a list of (field, d or i)."""
    structs = {}
    pattern = r"typedef struct rm_pressure_(\w+) \{(.*?)\} rm_pressure_\1;"
    for match in re.finditer(pattern, text, re.DOTALL):
        if match.group(1) in SKIP_STRUCTS:
            continue
        found = re.findall(r"(double|int32_t) (\w+);", match.group(2))
        structs[match.group(1)] = [(n, "d" if t == "double" else "i") for t, n in found]
    return structs


def read_args(params: str) -> tuple[list[tuple[str, str]], str]:
    """Read the arguments and the output type of a plain function."""
    args, out = [], "double"
    for part in params.split(", "):
        kind, _, name = part.rpartition(" ")
        name = name.lstrip("*")
        if name == "out":
            out = kind.replace("rm_pressure_", "").replace("*", "").strip()
        elif name != "detail":
            args.append((name, "enum" if kind == "int32_t" else "float"))
    return args, out


def read_header() -> Header:
    """Read the header."""
    text = HEADER.read_text(encoding="utf-8")
    lines = text.split("\n")
    funcs, batches = [], []
    fields: dict[str, list[str] | None] = {}
    for number, line in enumerate(lines):
        match = re.match(r"int32_t rm_pressure_(\w+)\((.*)\);$", line)
        if not match:
            continue
        name, params = match.group(1), match.group(2)
        doc = lines[number - 1].strip()
        doc = doc[3:-3].strip() if doc.startswith("/* ") and doc.endswith(" */") else ""
        if name.startswith("settings_") or name.endswith("_u"):
            continue
        if name.endswith("_propagate"):
            found = re.search(r"/\* \d+ fields: ([a-z_, ]+) \*/", params)
            fields[name[:-10]] = [x.strip() for x in found.group(1).split(",")] if found else None
        elif name.endswith("_batch"):
            names = re.findall(r"const double \*(\w+)", params)
            batches.append(Batch(name[:-6], names, doc))
        else:
            args, out = read_args(params)
            funcs.append(Func(name, args, out, doc))
    return Header(read_enums(text), read_structs(text), funcs, fields, batches)


def read_spec(name: str) -> dict[str, str]:
    """Read the quoted lines of spec/functions/<name>.yaml."""
    spec = {}
    path = ROOT / "spec" / "functions" / f"{name}.yaml"
    for line in path.read_text(encoding="utf-8").split("\n"):
        match = re.match(r'(\w+): "(.*)"$', line.rstrip())
        if match:
            spec[match.group(1)] = match.group(2)
    return spec


def gen_enums(header: Header) -> list[str]:
    """Write the enums of the C library."""
    out = [BANNER, "", "import CRiceMathPressure", ""]
    for cls, members in header.enums.items():
        if cls == "WarningKind":
            continue
        out += [f"/// A choice of the C library: {cls}."]
        out += [f"public enum {cls}: Int32, Sendable, CaseIterable {{"]
        out += [f"    case {lower_camel(n)} = {v}" for n, v in members]
        out += ["}", ""]
    return out


def field_type(struct: str, field: str, kind: str, *, single: bool) -> str:
    """Return the Swift type of a field of a result struct."""
    if kind == "d":
        return "Float" if single else "Double"
    return FIELD_ENUM.get((struct, field)) or "Bool"


def field_value(struct: str, field: str, kind: str) -> str:
    """Return the Swift expression that converts a C field."""
    if kind == "d":
        return f"c.{field}"
    if FIELD_ENUM.get((struct, field)):
        return "try member(c." + field + ")"
    return f"c.{field} != 0"


def uncertain_fields(header: Header, struct: str) -> list[str]:
    """Return the names of the uncertain outputs of a struct."""
    for func in header.funcs:
        names = header.fields.get(func.name)
        if func.out == struct and names:
            return names
    return [f for f, k in header.structs[struct] if k == "d"]


def gen_struct(header: Header, name: str) -> list[str]:
    """Write the three Swift structs of one result."""
    fields = header.structs[name]
    cls = camel(name)
    out = [f"/// The result of a call: {name.replace('_', ' ')}."]
    out += [f"public struct {cls}: Sendable, Equatable {{"]
    for f, k in fields:
        out.append(f"    public let {lower_camel(f)}: {field_type(name, f, k, single=False)}")
    out += [f"    init(_ c: rm_pressure_{name}) throws {{"]
    out += [f"        {lower_camel(f)} = {field_value(name, f, k)}" for f, k in fields]
    out += ["    }", "}", ""]
    out += [f"/// The result of a call with `Float` numbers: {name.replace('_', ' ')}."]
    out += [f"public struct {cls}Float: Sendable, Equatable {{"]
    for f, k in fields:
        out.append(f"    public let {lower_camel(f)}: {field_type(name, f, k, single=True)}")
    out += [f"    init(_ d: {cls}) {{"]
    for f, k in fields:
        value = f"Float(d.{lower_camel(f)})" if k == "d" else f"d.{lower_camel(f)}"
        out.append(f"        {lower_camel(f)} = {value}")
    out += ["    }", "}", ""]
    names = uncertain_fields(header, name)
    out += [f"/// The result of a call with `Measured` numbers: {name.replace('_', ' ')}."]
    out += [f"public struct {cls}Uncertain: Sendable, Equatable {{"]
    out += [f"    public let {lower_camel(f)}: Uncertain" for f in names]
    out += ["}", ""]
    return out


def gen_results(header: Header) -> list[str]:
    """Write the result structs."""
    out = [BANNER, "", "import CRiceMathPressure", ""]
    for name in header.structs:
        out += gen_struct(header, name)
    return out


def params(func: Func, kind: str) -> list[str]:
    """Return the Swift parameters of a function for one form."""
    number = {"double": "Double", "float": "Float", "measured": "Measured"}[kind]
    return [
        f"{arg(n)}: {number if k == 'float' else ARG_ENUM[n]}" for n, k in func.args
    ]


def c_args(func: Func, *, measured: bool) -> list[str]:
    """Return the C arguments that come from the Swift arguments."""
    out = []
    for name, kind in func.args:
        if kind == "enum":
            out.append(f"{arg(name)}.rawValue")
        else:
            out.append(f"cMeasured({arg(name)})" if measured else arg(name))
    return out


def doc_lines(func: Func, note: str) -> list[str]:
    """Return the documentation comment of a function."""
    spec = read_spec(func.name)
    out = [f"/// {plain(func.doc) or lower_camel(func.name)}"]
    if note:
        out.append(f"/// {note}")
    out.append(f"/// Units: {plain(spec.get('units', ''))}. Range: {plain(spec.get('range', ''))}.")
    return out


def gen_plain(func: Func) -> list[str]:
    """Write the Double and Float forms of one function."""
    name = lower_camel(func.name)
    scalar = func.out == "double"
    call = ", ".join([*c_args(func, measured=False), "&out", "detail"])
    out = doc_lines(func, "")
    ret = "Double" if scalar else camel(func.out)
    out += [f"public func {name}({', '.join(params(func, 'double'))}) throws -> {ret} {{"]
    out += ["    var out = " + ("0.0" if scalar else f"rm_pressure_{func.out}()")]
    out += [f"    try invoke {{ detail in rm_pressure_{func.name}({call}) }}"]
    out += ["    return out" if scalar else f"    return try {ret}(out)", "}", ""]
    fret = "Float" if scalar else ret + "Float"
    names = ", ".join(f"{arg(n)}: " + (f"Double({arg(n)})" if k == "float" else arg(n))
                      for n, k in func.args)
    out += doc_lines(func, "This form uses `Float` numbers.")
    out += [f"public func {name}({', '.join(params(func, 'float'))}) throws -> {fret} {{"]
    out += [f"    let result = try {name}({names})"]
    out += ["    return Float(result)" if scalar else f"    return {fret}(result)", "}", ""]
    return out


def gen_uncertain(header: Header, func: Func) -> list[str]:
    """Write the Measured form of one function."""
    name = lower_camel(func.name)
    scalar = func.out == "double"
    names = header.fields[func.name] or []
    count = len(names)
    ret = "Uncertain" if scalar else camel(func.out) + "Uncertain"
    plist = [*params(func, "measured"), "correlation: [[Double]]? = nil"]
    numbers = ", ".join(arg(n) for n, k in func.args if k == "float")
    ints = [f"{arg(n)}.rawValue" for n, k in func.args if k == "enum"]
    cu = ", ".join([*c_args(func, measured=True), "out", "detail"])
    cp = ", ".join(["values", "deviations", "matrix", *ints, "out", "gradient", "detail"])
    note = "This form uses `Measured` numbers and gives a result with a standard deviation."
    out = doc_lines(func, note)
    out += [f"public func {name}({', '.join(plist)}) throws -> {ret} {{"]
    out += ["    guard let correlation else {"]
    if scalar:
        out += ["        return try uncertainScalar { out, detail in",
                f"            rm_pressure_{func.name}_u({cu})", "        }"]
    else:
        out += [f"        let u = try uncertainFields(count: {count}) {{ out, detail in",
                f"            rm_pressure_{func.name}_u({cu})", "        }"]
        out += ["        return " + ret + "(" + ", ".join(
            f"{lower_camel(f)}: u[{i}]" for i, f in enumerate(names)) + ")"]
    out += ["    }"]
    if scalar:
        out += [f"    return try propagateScalar([{numbers}], correlation) {{",
                "        values, deviations, matrix, out, gradient, detail in",
                f"        rm_pressure_{func.name}_propagate({cp})", "    }"]
    else:
        out += [f"    let u = try propagateFields([{numbers}], correlation, count: {count}) {{",
                "        values, deviations, matrix, out, gradient, detail in",
                f"        rm_pressure_{func.name}_propagate({cp})", "    }"]
        out += ["    return " + ret + "(" + ", ".join(
            f"{lower_camel(f)}: u[{i}]" for i, f in enumerate(names)) + ")"]
    return [*out, "}", ""]


def gen_batch(batch: Batch) -> list[str]:
    """Write the Double and Float forms of one bulk call."""
    name = lower_camel(batch.name) + "Batch"
    plist = ", ".join(f"{arg(n)}: [Double]" for n in batch.inputs)
    flist = ", ".join(f"{arg(n)}: [Float]" for n in batch.inputs)
    cargs = ", ".join(f"a[{i}]" for i in range(len(batch.inputs)))
    names = ", ".join(arg(n) for n in batch.inputs)
    fnames = ", ".join(f"{arg(n)}: {arg(n)}.map(Double.init)" for n in batch.inputs)
    out = [f"/// {plain(batch.doc)}",
           "/// Each array has one number for each row; the arrays have the same length."]
    out += [f"public func {name}({plist}) throws -> [Double] {{"]
    out += [f"    try runBatch([{names}]) {{ a, n, out, bad, detail in",
            f"        rm_pressure_{batch.name}_batch({cargs}, n, out, bad, detail)",
            "    }", "}", ""]
    out += [f"/// {plain(batch.doc)} This form uses `Float` numbers.",
            f"public func {name}({flist}) throws -> [Float] {{",
            f"    try {name}({fnames}).map(Float.init)", "}", ""]
    return out


def gen_functions(header: Header) -> dict[str, list[str]]:
    """Write the three files of functions."""
    base = [BANNER, "", "import CRiceMathPressure", ""]
    plain_out, unc_out, batch_out = base.copy(), base.copy(), base.copy()
    for func in header.funcs:
        plain_out += gen_plain(func)
        if func.name in header.fields:
            unc_out += gen_uncertain(header, func)
    for batch in header.batches:
        batch_out += gen_batch(batch)
    return {"Functions.swift": plain_out, "UncertainFunctions.swift": unc_out,
            "BatchFunctions.swift": batch_out}


def gen_table(header: Header) -> list[str]:
    """Write the dispatch tables that the tests use."""
    out = [BANNER, "", "import RiceMathPressure", "",
           "typealias Call = @Sendable ([Double], [String]) throws -> Any", ""]
    for label, kind in (("doubleCalls", "double"), ("floatCalls", "float"),
                        ("uncertainCalls", "measured")):
        out += [f"let {label}: [String: Call] = ["]
        for func in header.funcs:
            if kind == "measured" and func.name not in header.fields:
                continue
            out += [f'    "{func.name}": {{ v, o in', *call_lines(func, kind), "    },"]
        out += ["]", ""]
    return out


def call_lines(func: Func, kind: str) -> list[str]:
    """Return the lines of one entry of a dispatch table."""
    items, numbers, options = [], 0, 0
    for name, arg_kind in func.args:
        if arg_kind == "enum":
            items.append(f"{arg(name)}: try option(o, {options})")
            options += 1
            continue
        value = f"v[{numbers}]"
        numbers += 1
        items.append(f"{arg(name)}: " + {"double": value, "float": f"Float({value})",
                                         "measured": f"Measured({value})"}[kind])
    return [f"        try {lower_camel(func.name)}({', '.join(items)})"]


def readme_rows(header: Header) -> list[str]:
    """Write the table of functions of the page."""
    out = ["| Function | Inputs and result, with units | Forms |", "|---|---|---|"]
    for func in header.funcs:
        spec = read_spec(func.name)
        forms = "Double, Float" + (", Measured" if func.name in header.fields else "")
        doc = plain(func.doc).rstrip(".")
        units = plain(spec.get("units", ""))
        names = ", ".join(arg(n) for n, _ in func.args)
        call = f"{lower_camel(func.name)}({names})"
        out.append(f"| `{call}` | {doc}. Result unit: {units}. | {forms} |")
    for batch in header.batches:
        names = ", ".join(arg(n) for n in batch.inputs)
        doc = plain(batch.doc).rstrip(".")
        out.append(f"| `{lower_camel(batch.name)}Batch({names})` | {doc}. | Double, Float; bulk |")
    return out


def readme_text() -> str:
    """Return the page with the table between the marks."""
    current = README.read_text(encoding="utf-8")
    start = current.index(MARK_START) + len(MARK_START)
    end = current.index(MARK_END)
    table = "\n".join(readme_rows(read_header()))
    return current[:start] + "\n" + table + "\n" + current[end:]


def all_files() -> dict[Path, str]:
    """Return the path and the text of each generated file."""
    header = read_header()
    files = {SOURCES / "Enums.swift": gen_enums(header),
             SOURCES / "Results.swift": gen_results(header),
             TESTS / "GeneratedCalls.swift": gen_table(header)}
    for name, lines in gen_functions(header).items():
        files[SOURCES / name] = lines
    texts = {path: "\n".join(lines) + "\n" for path, lines in files.items()}
    if README.is_file() and MARK_START in README.read_text(encoding="utf-8"):
        texts[README] = readme_text()
    return texts


def main() -> None:
    """Write the files, or check them with --check."""
    check = "--check" in sys.argv
    for path, text in all_files().items():
        if check:
            same = path.is_file() and path.read_text(encoding="utf-8") == text
            if not same:
                message = f"gen_swift: {path.relative_to(ROOT)} differs; run tools/gen_swift.py"
                sys.exit(message)
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")


main()
