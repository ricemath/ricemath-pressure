"""Write the PHP package files that come from capi/include/ricemath_pressure.h.

Run: python3 -I tools/gen_php.py          (write)
     python3 -I tools/gen_php.py --check  (fail when a file differs; used by php/gate.sh)
"""

import importlib
import re
import sys
from pathlib import Path
from types import ModuleType

ROOT = Path(__file__).resolve().parent.parent
HEADER = ROOT / "capi" / "include" / "ricemath_pressure.h"
PHP = ROOT / "php"
START = "<!-- functions:start -->"
END = "<!-- functions:end -->"
GROUPS = {
    "SHAPE": "Shape",
    "ENDS": "Ends",
    "COVER_EDGE": "CoverEdge",
    "CRITERION": "Criterion",
    "WARN": "WarningKind",
}
ARG_ENUM = {"shape": "Shape", "ends": "Ends", "edge": "CoverEdge", "criterion": "Criterion"}
MARK = "// DO NOT EDIT: written by tools/gen_php.py from capi/include/ricemath_pressure.h."
SETTINGS_REASON = "The settings block is not in this package; every call uses the default settings."
U_REASON = "The uncertain form of the formula calls the propagate function of the same formula."


def lib() -> ModuleType:
    """Load the module that reads the header for the Python package."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    return importlib.import_module("gen_python_functions")


def camel(name: str) -> str:
    """Return the name in upper camel case."""
    return "".join(w.capitalize() for w in name.split("_"))


def lower_camel(name: str) -> str:
    """Return the name in lower camel case."""
    c = camel(name)
    return c[0].lower() + c[1:]


def doc_text(text: str) -> str:
    """Return text that is safe inside a PHP doc comment."""
    return re.sub(r"\s+", " ", text.replace("*/", "* /").replace("`", "")).strip()


def read_enums(text: str) -> dict[str, list[tuple[str, int]]]:
    """Read the enum groups of the #define lines."""
    enums: dict[str, list[tuple[str, int]]] = {}
    for m in re.finditer(r"#define RM_PRESSURE_([A-Z_]+?) (\d+)", text):
        for group, cls in GROUPS.items():
            if m.group(1).startswith(group + "_"):
                enums.setdefault(cls, []).append((m.group(1)[len(group) + 1 :], int(m.group(2))))
    kinds = []
    for m in re.finditer(r"#define RM_PRESSURE_(ERR|CFG)_([A-Z_]+) (\d+)", text):
        prefix = "CONFIG_" if m.group(1) == "CFG" else ""
        kinds.append((prefix + m.group(2), int(m.group(3))))
    enums["ErrorKind"] = kinds
    return enums


def php_enum(cls: str, members: list[tuple[str, int]]) -> list[str]:
    """Write one backed enum."""
    out = [f"enum {cls}: int", "{"]
    out += [f"    case {camel(n.lower())} = {v};" for n, v in members]
    if cls == "ErrorKind":
        out.append("    case Unknown = -1;")
    return [*out, "}", ""]


def php_result(name: str, fields: list[tuple[str, str]]) -> list[str]:
    """Write one readonly result class."""
    out = [f"final readonly class {camel(name)}", "{", "    public function __construct("]
    for field, kind in fields:
        out.append(f"        public {'float' if kind == 'd' else 'int'} ${lower_camel(field)},")
    return [*out, "    ) {", "    }", "}", ""]


def php_uncertain_result(cls: str, fields: list[str]) -> list[str]:
    """Write one readonly class that holds an Uncertain for each output."""
    out = [f"final readonly class {cls}Uncertain", "{", "    public function __construct("]
    out += [f"        public Uncertain ${lower_camel(f)}," for f in fields]
    return [*out, "    ) {", "    }", "}", ""]


def uncertain_fields(funcs: dict, props: dict) -> dict[str, list[str]]:
    """Map a result struct to the output names of its uncertain form."""
    found: dict[str, list[str]] = {}
    for name, (_args, out, _doc) in funcs.items():
        names = props.get(name)
        if out == "double" or not names:
            continue
        if found.setdefault(out, names) != names:
            message = f"gen_php: {name} has other output names than {out}"
            raise SystemExit(message)
    return found


def types_file(text: str, funcs: dict, props: dict) -> str:
    """Write php/src/Types.php: enums and result classes."""
    lines = ["<?php", MARK, "declare(strict_types=1);", "", "namespace RiceMath\\Pressure;", ""]
    for cls, members in read_enums(text).items():
        lines += php_enum(cls, members)
    structs = lib().read_structs(text)
    unc = uncertain_fields(funcs, props)
    for name, fields in structs.items():
        lines += php_result(name, fields)
        if name in unc:
            lines += php_uncertain_result(camel(name), unc[name])
    return "\n".join(lines)


def declarations(text: str) -> str:
    """Write php/src/declarations.h: the C declarations for FFI::cdef."""
    body = re.sub(r"/\*.*?\*/", "", text, flags=re.DOTALL)
    keep = []
    for line in body.split("\n"):
        s = line.strip()
        if s.startswith("#") or s in ('extern "C" {', "}"):
            continue
        keep.append(line.rstrip())
    joined = re.sub(r"\n{3,}", "\n\n", "\n".join(keep)).strip()
    types = re.findall(r"typedef struct (\w+) \{", joined)
    if len(types) != len(set(types)):
        message = "gen_php: a type is declared twice in the header"
        raise SystemExit(message)
    head = "/* DO NOT EDIT: written by tools/gen_php.py from the C header. */\n"
    return head + "\n" + joined + "\n"


class Fn:
    """The data of one formula, to write its methods."""

    def __init__(self, name: str, entry: tuple, props: dict) -> None:
        """Keep the name, the arguments, the result and the output names."""
        self.name = name
        self.args, self.out, self.doc = entry
        self.fields = props.get(name)
        self.has_unc = name in props
        self.method = lower_camel(name)

    def params(self, *, measured: bool) -> list[str]:
        """Return the PHP parameters."""
        out = []
        for n, k in self.args:
            if k == "enum":
                out.append(f"{ARG_ENUM[n]} ${lower_camel(n)}")
            else:
                out.append(f"{'Measured' if measured else 'float'} ${lower_camel(n)}")
        return out

    def enums(self) -> str:
        """Return the PHP list of the codes of the choice arguments."""
        return ", ".join(f"${lower_camel(n)}->value" for n, k in self.args if k == "enum")


def signature(prefix: str, params: list[str], ret: str) -> list[str]:
    """Write the head of a static method."""
    one = f"    public static function {prefix}({', '.join(params)}): {ret}"
    if len(one) <= 100:
        return [one, "    {"]
    out = [f"    public static function {prefix}("]
    out += [f"        {p}," for p in params]
    return [*out, f"    ): {ret}", "    {"]


def plain_method(fn: Fn, structs: dict) -> list[str]:
    """Write the plain method of a formula."""
    call = ", ".join(
        f"${lower_camel(n)}" if k == "float" else f"${lower_camel(n)}->value" for n, k in fn.args
    )
    what = doc_text(fn.doc) or fn.method
    o = ["    /**", f"     * {what}", "     *", "     * @throws PressureException", "     */"]
    if fn.out == "double":
        o += signature(fn.method, fn.params(measured=False), "float")
        return [*o, f"        return Native::scalar('{fn.name}', [{call}]);", "    }", ""]
    cls = camel(fn.out)
    o += signature(fn.method, fn.params(measured=False), cls)
    conv = ", ".join(f"$r->{f}" if k == "d" else f"(int) $r->{f}" for f, k in structs[fn.out])
    return [*o, f"        $r = Native::record('{fn.name}', 'rm_pressure_{fn.out}', [{call}]);",
            f"        return new {cls}({conv});", "    }", ""]


def uncertain_method(fn: Fn) -> list[str]:
    """Write the uncertain method of a formula."""
    params = [*fn.params(measured=True), "?array $correlation = null"]
    meas = ", ".join(f"${lower_camel(n)}" for n, k in fn.args if k == "float")
    codes = "[" + fn.enums() + "]"
    what = doc_text(fn.doc) or fn.method
    o = ["    /**", f"     * {what}, with a standard deviation for each number.", "     *",
         "     * @param array<int, array<int, float>>|null $correlation square matrix, or null",
         "     * @throws PressureException", "     */"]
    head = f"'{fn.name}_propagate', [{meas}], $correlation, {codes}"
    if fn.out == "double":
        o += signature(fn.method + "Uncertain", params, "Uncertain")
        return [*o, f"        return Native::uncertainScalar({head});", "    }", ""]
    k = len(fn.fields or [])
    o += signature(fn.method + "Uncertain", params, camel(fn.out) + "Uncertain")
    parts = ", ".join(f"$u[{i}]" for i in range(k))
    return [*o, f"        $u = Native::uncertainFields({head}, {k});",
            f"        return new {camel(fn.out)}Uncertain({parts});", "    }", ""]


def batch_method(fn: Fn, name: str, doc: str) -> list[str]:
    """Write the batch method of a formula."""
    cols = [n for n, _k in fn.args]
    params = [f"array ${lower_camel(n)}" for n in cols]
    listing = ", ".join(f"${lower_camel(n)}" for n in cols)
    o = ["    /**", f"     * {doc_text(doc)}", "     *", "     * @return list<float>",
         "     * @throws PressureException", "     */"]
    o += signature(fn.method + "Batch", params, "array")
    return [*o, f"        return Native::batch('{name}', [{listing}]);", "    }", ""]


def batch_functions(text: str) -> dict[str, tuple[list[str], str]]:
    """Read the batch calls: name, column names and doc."""
    out = {}
    lines = text.split("\n")
    for i, line in enumerate(lines):
        m = re.match(r"int32_t rm_pressure_(\w+_batch)\((.*)\);$", line)
        if m:
            cols = re.findall(r"const double \*(\w+)", m.group(2))
            doc = lines[i - 1].strip()[3:-3].strip()
            out[m.group(1)] = (cols, doc)
    return out


def pressure_file(text: str, funcs: dict, props: dict) -> str:
    """Write php/src/Pressure.php: one static method for each call."""
    structs = lib().read_structs(text)
    o = ["<?php", MARK, "declare(strict_types=1);", "", "namespace RiceMath\\Pressure;", "",
         "/** Every formula of the library. Units are SI; angles are in radians. */",
         "final class Pressure", "{", "    private function __construct()", "    {", "    }", ""]
    batches = batch_functions(text)
    for name, entry in funcs.items():
        fn = Fn(name, entry, props)
        o += plain_method(fn, structs)
        if fn.has_unc:
            o += uncertain_method(fn)
        if name + "_batch" in batches:
            o += batch_method(fn, name + "_batch", batches[name + "_batch"][1])
    return "\n".join([*o, "}", ""])


def not_in_package(text: str, funcs: dict, props: dict) -> str:
    """Write php/not-in-this-package.tsv: a reason for each call with no wrapper."""
    rows = []
    for name in re.findall(r"^\w+ rm_pressure_(\w+)\(", text, flags=re.MULTILINE):
        if name in funcs or name.removesuffix("_propagate") in props:
            continue
        if name.removesuffix("_batch") in funcs:
            continue
        rows.append(f"{name}\t{U_REASON if name.endswith('_u') else SETTINGS_REASON}")
    return "\n".join(rows) + "\n"


def page_table(funcs: dict, props: dict, batches: dict) -> str:
    """Write the function table of the page: one line for each function."""
    spec = lib().read_spec
    rows = ["| Call | What it does | Units | Other forms |", "| --- | --- | --- | --- |"]
    for name, (args, _out, doc) in funcs.items():
        fn = Fn(name, (args, _out, doc), props)
        sig = ", ".join(lower_camel(n) for n, k in args)
        forms = []
        if fn.has_unc:
            forms.append(f"`{fn.method}Uncertain`")
        if name + "_batch" in batches:
            forms.append(f"`{fn.method}Batch`")
        units = str(spec(name).get("units", "")).replace("|", "/")
        what = doc_text(doc).replace("|", "/")
        other = ", ".join(forms) or "-"
        rows.append(f"| `Pressure::{fn.method}({sig})` | {what} | {units} | {other} |")
    return "\n".join(rows)


def readme_text(current: str, table: str) -> str:
    """Put the table between the two marks of the page."""
    i, j = current.index(START) + len(START), current.index(END)
    return current[:i] + "\n" + table + "\n" + current[j:]


def outputs() -> dict[Path, str]:
    """Return each generated file with its text."""
    text = HEADER.read_text(encoding="utf-8")
    funcs, props = lib().read_funcs(text)
    readme = PHP / "README.md"
    files = {
        PHP / "src" / "declarations.h": declarations(text),
        PHP / "src" / "Types.php": types_file(text, funcs, props),
        PHP / "src" / "Pressure.php": pressure_file(text, funcs, props),
        PHP / "not-in-this-package.tsv": not_in_package(text, funcs, props),
    }
    table = page_table(funcs, props, batch_functions(text))
    files[readme] = readme_text(readme.read_text(encoding="utf-8"), table)
    return files


def main() -> None:
    """Write the files, or with --check compare them."""
    for path, text in outputs().items():
        if "--check" in sys.argv:
            same = path.is_file() and path.read_text(encoding="utf-8") == text
            if not same:
                message = f"gen_php: {path.relative_to(ROOT)} differs; run tools/gen_php.py"
                raise SystemExit(message)
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")


main()
