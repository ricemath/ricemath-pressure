"""Run the Rust and Python examples on docs/pages/examples.md and check their output."""

import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
from typing import NoReturn

ROOT = pathlib.Path(__file__).resolve().parents[1]
PAGE = ROOT / "docs/pages/examples.md"


def _fail(message: str) -> NoReturn:
    """Stop with a page-specific error."""
    error = f"document_examples: {message}"
    raise SystemExit(error)


def run_program(args: list[str], cwd: pathlib.Path, env: dict[str, str]) -> str:
    """Run a repository example or compiler without a shell, with a bounded duration."""
    result = subprocess.run(
        ["/usr/bin/nice", "-n", "10", *args],
        cwd=cwd,
        env=env,
        text=True,
        capture_output=True,
        check=False,
        timeout=55,
    )
    if result.returncode:
        message = f"{args[0]} failed:\n{result.stdout}\n{result.stderr}"
        raise RuntimeError(message)
    return result.stdout


def main() -> None:
    """Run each paired example and compare its output."""
    if not PAGE.is_file():
        print("document_examples: docs/pages is not present; skipped")
        return
    text = PAGE.read_text(encoding="utf-8")
    blocks = re.findall(r"```(rust|python|text)\n(.*?)```", text, re.DOTALL)
    examples = []
    index = 0
    while index < len(blocks):
        lang, code = blocks[index]
        if lang != "rust" or index + 2 >= len(blocks):
            _fail("expected each example to have Rust, Python and output blocks")
        py_lang, py_code = blocks[index + 1]
        out_lang, expected = blocks[index + 2]
        if py_lang != "python" or out_lang != "text" or not expected.startswith("# output\n"):
            _fail("expected each example to have Rust, Python and # output blocks")
        examples.append((code, py_code, expected.removeprefix("# output\n")))
        index += 3

    cargo = shutil.which("cargo") or _fail("cargo is required to run Rust examples")
    with tempfile.TemporaryDirectory(prefix="ricemath-doc-examples-") as folder:
        work = pathlib.Path(folder)
        (work / "src").mkdir()
        (work / "Cargo.toml").write_text(
            '[package]\nname = "doc-examples"\nversion = "0.0.0"\nedition = "2021"\n'
            f'\n[dependencies]\nricemath-pressure = {{ path = "{ROOT}" }}\n',
            encoding="utf-8",
        )
        env = os.environ.copy()
        env["PYTHONPATH"] = str(ROOT / "python")
        env.pop("RICEMATH_CONFIG", None)
        for number, (rust, python, expected) in enumerate(examples, 1):
            (work / "src/main.rs").write_text(rust, encoding="utf-8")
            # The repository page is the reviewed source of these runnable examples.
            rust_run = subprocess.run(
                [cargo, "run", "--offline", "--quiet", "--manifest-path", str(work / "Cargo.toml")],
                cwd=ROOT,
                env=env,
                text=True,
                capture_output=True,
                check=False,
            )
            if rust_run.returncode:
                _fail(f"Rust example {number} failed:\n{rust_run.stderr}")
            python_source = (
                f"import sys; sys.path.insert(0, {str(ROOT / 'python')!r}); exec({python!r})"
            )
            python_run = subprocess.run(
                [sys.executable, "-I", "-c", python_source],
                cwd=folder,
                env=env,
                text=True,
                capture_output=True,
                check=False,
            )
            if python_run.returncode:
                _fail(f"Python example {number} failed:\n{python_run.stderr}")
            for language, actual in (("Rust", rust_run.stdout), ("Python", python_run.stdout)):
                if actual != expected:
                    _fail(f"{language} example {number} printed {actual!r}; expected {expected!r}")
    print(f"document_examples: {len(examples)} examples ok")


if __name__ == "__main__":
    main()
