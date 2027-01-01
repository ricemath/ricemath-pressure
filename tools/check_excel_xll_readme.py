"""Checks excel-xll/README.md: the mark, the examples (compared with the host test program), each function of
the list, and words that must not be on a user page. Needs target/excel-xll/replay (built by excel-xll/build.sh)."""
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
text = Path(ROOT, "excel-xll", "README.md").read_text(encoding="utf-8")
errors = []
if not text.startswith("<!-- user-page -->"):
    errors.append("the first line is not the mark <!-- user-page -->")
run = subprocess.run([os.path.join(ROOT, "target", "excel-xll", "replay"), ROOT, "--example"], capture_output=True, text=True, check=False)
lines = run.stdout.strip().split("\n")
if run.returncode != 0 or len(lines) != 2:
    errors.append("the host test program gave no example")
else:
    for line in lines:
        if "\n" + line + "\n" not in text:
            errors.append(f"the example output {line!r} is not in the page")
names = []
for part in ("udf_list.h", "udf_s_list.h", "udf_b_list.h"):
    names += re.findall(r"^RMX_UDF\((\w+), \"(\w+)\"", Path(ROOT, "excel-xll", "src", part).read_text(encoding="utf-8"), re.MULTILINE)
if not names:
    errors.append("no function in excel-xll/src/udf_list.h")
for _c_name, excel in names:
    if f"`{excel}(" not in text:
        errors.append(f"the function {excel} is not on the page")
for word in ("registry", "crates.io", "pypi", "npm", "task", "branch", "TODO"):
    if re.search(r"\b" + word + r"\b", text, re.IGNORECASE):
        errors.append(f"the page has the word {word!r}")
if errors:
    sys.exit("check_excel_xll_readme: " + "; ".join(errors))
print(f"excel-xll README: {len(names)} functions, examples match")
