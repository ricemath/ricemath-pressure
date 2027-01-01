"""Writes excel/generated/ (functions.ts, functions.json, manifest.xml) and the function list of
excel/README.md from capi/include/ricemath_pressure.h and docs/pages/functions.md.
The header is read with the parser of tools/gen_js.py.

Usage: python3 -I tools/gen_excel.py          write the files
       python3 -I tools/gen_excel.py --check  fail when a committed file differs
"""
import importlib.util
import json
import os
import re
import sys
import uuid
from pathlib import Path

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, ".."))
GEN = os.path.join(ROOT, "excel", "generated")
README = os.path.join(ROOT, "excel", "README.md")
DOCS = os.path.join(ROOT, "docs", "pages", "functions.md")
FIRST = "Written by tools/gen_excel.py from capi/include/ricemath_pressure.h. Do not edit."
START, END = "<!-- functions:start -->", "<!-- functions:end -->"

_spec = importlib.util.spec_from_file_location("gen_js", os.path.join(HERE, "gen_js.py"))
assert _spec is not None and _spec.loader is not None
gen_js = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gen_js)


def out_kind(out):
    """'d' (a number), 's:a,b' (a row of numbers), 'u' (one uncertain), 'F:a,b' (uncertain fields)."""
    if out is None or out["k"] == "d":
        return "d"
    if out["k"] == "u":
        return "u"
    if out["k"] == "F":
        return "F:" + ",".join(out["names"])
    return "s:" + ",".join(f[0] for f in out["f"])


def collect():
    text = Path(gen_js.HEADER).read_text(encoding="utf-8")
    structs = gen_js.parse_structs(text)
    funcs = gen_js.parse_functions(text)
    names = sorted(n for n in funcs if not n.startswith("settings_"))
    base = sorted({re.sub(r"_(u|propagate|batch)$", "", n) for n in names})
    specs = gen_js.build_specs(funcs, structs, base)
    argsof = gen_js.build_argsof(funcs, base)
    by = {s[0]: s for s in specs}
    items = []
    for b in base:
        if b not in argsof or b not in funcs:
            continue
        form = "u" if b + "_u" in funcs else ("propagate" if b + "_propagate" in funcs else "")
        uform = by[b + "_u"] if b + "_u" in by else by.get(b + "_propagate")
        items.append({
            "id": b.upper(),
            "c": b,
            "js": gen_js.camel(b),
            "args": [[pn, k] for pn, k in argsof[b]],
            "out": out_kind(by[b][2]),
            "uncertain": form,
            "uout": out_kind(uform[2]) if uform else "",
            "propagate": b + "_propagate" in funcs,
        })
    if not items:
        sys.exit("gen_excel: no function found in the header")
    return items


def docs_words():
    """Maps a function name to the words of its row in docs/pages/functions.md."""
    words = {}
    for line in Path(DOCS).read_text(encoding="utf-8").splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) != 2 or not cells[0].startswith("`"):
            continue
        for name in re.findall(r"`(\w+)\(", cells[0]):
            words[name] = cells[1]
    return words


def make_ts(items):
    rows = [json.dumps(i, separators=(",", ":")) for i in items]
    return (f"// {FIRST}\n// Each entry: id (Excel name), c (C name), js (package name), args [name, kind n|e],\n"
            "// out and uout (d, s:fields, u, F:fields), uncertain (u, propagate or empty).\n"
            "export interface Spec {\n  id: string;\n  c: string;\n  js: string;\n  args: [string, \"n\" | \"e\"][];\n"
            "  out: string;\n  uncertain: string;\n  uout: string;\n  propagate: boolean;\n}\n\n"
            "export const SPECS: Spec[] = [\n" + "".join(f"  {r},\n" for r in rows) + "];\n")


def param(name, text):
    return {"name": name, "description": text, "type": "any", "dimensionality": "matrix"}


def make_json(items):
    fns = []
    for i in items:
        ps = [param(n, "enumeration name or number" if k == "e" else "number or range of numbers") for n, k in i["args"]]
        fns.append({"id": i["id"], "name": i["id"], "description": f"{i['c']} (see the user page)",
                    "parameters": ps, "result": {"dimensionality": "matrix"}})
        if i["uncertain"]:
            us = ps + [param(n + "_sd", "standard deviation of " + n) for n, k in i["args"] if k == "n"]
            us.append(param("correlation", "optional correlation matrix of the numeric inputs"))
            us[-1]["optional"] = True
            fns.append({"id": i["id"] + "_U", "name": i["id"] + "_U",
                        "description": f"{i['c']} with standard deviations: value, std_dev, note",
                        "parameters": us, "result": {"dimensionality": "matrix"}})
    fns += [
        {"id": "SETTINGS_RESET", "name": "SETTINGS_RESET", "description": "set the default settings; gives the fingerprint",
         "parameters": [], "result": {"dimensionality": "scalar"}},
        {"id": "SETTINGS_FROM_YAML", "name": "SETTINGS_FROM_YAML", "description": "apply the text of a settings file to the default",
         "parameters": [param("text", "text of a .yml file")], "result": {"dimensionality": "scalar"}},
        {"id": "SETTINGS_FROM_ENV", "name": "SETTINGS_FROM_ENV", "description": "apply RICEMATH_PRESSURE_* lines to the default",
         "parameters": [param("text", "text of a .env file or of lines NAME=value")], "result": {"dimensionality": "scalar"}},
        {"id": "SETTINGS_SET", "name": "SETTINGS_SET", "description": "set one setting of the default",
         "parameters": [param("key", "key of the setting"), param("value", "number"),
                        param("std_dev", "standard deviation") | {"optional": True}],
         "result": {"dimensionality": "scalar"}},
        {"id": "SETTINGS_GET", "name": "SETTINGS_GET", "description": "value and standard deviation of one setting",
         "parameters": [param("key", "key of the setting")], "result": {"dimensionality": "matrix"}},
        {"id": "SETTINGS_VALIDATE", "name": "SETTINGS_VALIDATE", "description": "check the default settings; gives TRUE or an error",
         "parameters": [], "result": {"dimensionality": "scalar"}},
        {"id": "SETTINGS_YAML", "name": "SETTINGS_YAML", "description": "the default settings as text",
         "parameters": [], "result": {"dimensionality": "scalar"}},
        {"id": "SETTINGS_DESCRIBE", "name": "SETTINGS_DESCRIBE", "description": "key, unit, citation, locator and text of each setting",
         "parameters": [], "result": {"dimensionality": "matrix"}},
    ]
    return json.dumps({"allowCustomDataForDataTypeAny": True, "functions": fns}, indent=2) + "\n"


def make_manifest():
    guid = uuid.uuid5(uuid.NAMESPACE_URL, "ricemath-pressure-excel")
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<!-- {FIRST} -->
<OfficeApp xmlns="http://schemas.microsoft.com/office/appforoffice/1.1"
           xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
           xmlns:bt="http://schemas.microsoft.com/office/officeappbasictypes/1.0"
           xmlns:ov="http://schemas.microsoft.com/office/taskpaneappversionoverrides"
           xsi:type="TaskPaneApp">
  <Id>{guid}</Id>
  <Version>0.1.0.0</Version>
  <ProviderName>ricemath</ProviderName>
  <DefaultLocale>en-US</DefaultLocale>
  <DisplayName DefaultValue="RICEMATH PRESSURE"/>
  <Description DefaultValue="Pressure vessel and piping functions for Excel"/>
  <Hosts><Host Name="Workbook"/></Hosts>
  <DefaultSettings><SourceLocation DefaultValue="https://localhost:3000/taskpane.html"/></DefaultSettings>
  <Permissions>ReadWriteDocument</Permissions>
  <VersionOverrides xmlns="http://schemas.microsoft.com/office/taskpaneappversionoverrides" xsi:type="VersionOverridesV1_0">
    <Hosts>
      <Host xsi:type="Workbook">
        <AllFormFactors>
          <ExtensionPoint xsi:type="CustomFunctions">
            <Script><SourceLocation resid="Functions.Script.Url"/></Script>
            <Page><SourceLocation resid="Functions.Page.Url"/></Page>
            <Metadata><SourceLocation resid="Functions.Metadata.Url"/></Metadata>
            <Namespace resid="Functions.Namespace"/>
          </ExtensionPoint>
        </AllFormFactors>
      </Host>
    </Hosts>
    <Resources>
      <bt:Urls>
        <bt:Url id="Functions.Script.Url" DefaultValue="https://localhost:3000/functions.js"/>
        <bt:Url id="Functions.Metadata.Url" DefaultValue="https://localhost:3000/functions.json"/>
        <bt:Url id="Functions.Page.Url" DefaultValue="https://localhost:3000/functions.html"/>
      </bt:Urls>
      <bt:ShortStrings>
        <bt:String id="Functions.Namespace" DefaultValue="RICEMATH.PRESSURE"/>
      </bt:ShortStrings>
    </Resources>
  </VersionOverrides>
</OfficeApp>
"""


def make_readme_list(items):
    words = docs_words()
    lines = ["| Excel function | Inputs | Result |", "|---|---|---|"]
    for i in items:
        args = ", ".join(n for n, _ in i["args"])
        res = {"d": "one number", "u": "one number"}.get(i["out"], "a row: " + i["out"].split(":")[-1].replace(",", ", "))
        said = words.get(i["c"], "see the module list of `docs/pages/functions.md`")
        extra = " `_U` form: " + ("value, std_dev, note" + (" of each output" if i["uout"].startswith("F") else "")) if i["uncertain"] else ""
        lines.append(f"| `RICEMATH.PRESSURE.{i['id']}` | {args} | {res}. {said}.{extra} |")
    return "\n".join(lines)


def splice(readme, table):
    a, b = readme.find(START), readme.find(END)
    if a < 0 or b < a:
        sys.exit("gen_excel: excel/README.md has no function list markers")
    return readme[: a + len(START)] + "\n" + table + "\n" + readme[b:]


def outputs():
    items = collect()
    files = {
        os.path.join(GEN, "functions.ts"): make_ts(items),
        os.path.join(GEN, "functions.json"): make_json(items),
        os.path.join(GEN, "manifest.xml"): make_manifest(),
    }
    if Path(README).exists():
        files[README] = splice(Path(README).read_text(encoding="utf-8"), make_readme_list(items))
    return files


if __name__ == "__main__":
    files = outputs()
    if "--check" in sys.argv:
        bad = [p for p, t in files.items() if not Path(p).exists() or Path(p).read_text(encoding="utf-8") != t]
        if bad:
            sys.exit("gen_excel: file differs: " + ", ".join(os.path.relpath(p, ROOT) for p in bad))
    else:
        for p, t in files.items():
            Path(p).parent.mkdir(parents=True, exist_ok=True)
            Path(p).write_text(t, encoding="utf-8")
