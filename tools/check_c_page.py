"""Compile and run each complete C program of docs/c-api.md and compare its output.

Usage: check_c_page.py LIBRARY.a
A complete program is a ```c block with `int main`; the ```text block after it is its output.
The step fails when the page has no complete program.
"""

import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BLOCK = re.compile(r"```c\n(.*?)```(?:\s*Output:\s*```text\n(.*?)```)?", re.DOTALL)
FLAGS = ["cc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-pedantic"]


def main() -> None:
    """Build, run and compare each complete program."""
    library = sys.argv[1]
    text = (ROOT / "docs/c-api.md").read_text(encoding="utf-8")
    programs = [(code, out) for code, out in BLOCK.findall(text) if "int main" in code]
    if not programs:
        sys.exit("docs/c-api.md has no complete C program")
    with tempfile.TemporaryDirectory() as tmp:
        for number, (code, expected) in enumerate(programs, 1):
            source, binary = Path(tmp) / f"p{number}.c", Path(tmp) / f"p{number}"
            source.write_text(code, encoding="utf-8")
            build = [*FLAGS, f"-I{ROOT / 'capi/include'}", str(source), library]
            build += ["-lpthread", "-ldl", "-lm", "-o", str(binary)]
            subprocess.run(build, check=True)  # noqa: S603, RUF100
            done = subprocess.run([str(binary)], capture_output=True, text=True, check=True)  # noqa: S603, RUF100
            if not expected:
                sys.exit(f"program {number} has no output block")
            if done.stdout != expected:
                sys.exit(f"program {number}: output differs\n{done.stdout}\n---\n{expected}")
    print(f"C page: good, {len(programs)} program(s)")


if __name__ == "__main__":
    main()
