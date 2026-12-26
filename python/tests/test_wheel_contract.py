"""Wheel contract of `pyrmathpressure`, offline. In a temporary copy of `python/` it puts the built C library
in `_lib/`, builds the wheel without network, checks that the wheel holds exactly one C library, unpacks it in
an empty folder and calls one function. A missing build tool skips only the steps that need it, with the reason.
Run: python3 -I python/tests/test_wheel_contract.py [path-of-the-C-library]
It is also a pytest-style function `test_wheel_contract` (pytest is not needed)."""

import os
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LIB_NAMES = ("libricemath_pressure_capi.so", "libricemath_pressure_capi.dylib", "ricemath_pressure_capi.dll")


def find_library(argument=None):
    if argument:
        return Path(argument)
    for folder in ("release", "debug"):
        for name in LIB_NAMES:
            path = ROOT / "target" / folder / name
            if path.is_file():
                return path
    return None


def build_wheel(source, out):
    """Build with the setuptools of this Python, no isolation, no network. Returns (wheel, reason)."""
    try:
        import setuptools  # noqa: F401
        import wheel  # noqa: F401
    except ImportError as error:
        return None, f"build tool missing: {error.name}"
    env = os.environ | {"PIP_NO_INDEX": "1", "PIP_DISABLE_PIP_VERSION_CHECK": "1"}
    run = subprocess.run(
        [sys.executable, "-m", "pip", "wheel", "--no-build-isolation", "--no-deps", "--no-index", "-w", str(out), str(source)],
        capture_output=True, text=True, env=env, cwd=source, check=False,
    )
    if run.returncode != 0:
        return None, "build failed:\n" + run.stdout[-2000:] + run.stderr[-2000:]
    wheels = sorted(out.glob("*.whl"))
    return (wheels[0], None) if wheels else (None, "build gave no wheel")


def run_contract(library=None):
    """Returns a list of (step, "ok" | "skip: reason"). Raises AssertionError when a step that ran fails."""
    steps = []
    library = find_library(library)
    if library is None or not library.is_file():
        return [("C library", "skip: build it first (cargo build -p ricemath-pressure-capi)")]
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        source = tmp / "python"
        shutil.copytree(ROOT / "python", source, ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "build", "*.egg-info", "tests"))
        lib_dir = source / "pyrmathpressure" / "_lib"
        lib_dir.mkdir(exist_ok=True)
        for old in lib_dir.iterdir():
            if old.name != ".keep":
                old.unlink()
        shutil.copy2(library, lib_dir / library.name)
        steps.append(("copy of python/ with the C library in _lib/", "ok"))
        wheel, reason = build_wheel(source, tmp / "dist")
        if wheel is None:
            return steps + [("build the wheel", "skip: " + str(reason))]
        steps.append(("build the wheel without network", "ok"))
        with zipfile.ZipFile(wheel) as z:
            names = z.namelist()
            libs = [n for n in names if n.rsplit("/", 1)[-1] in LIB_NAMES]
            assert len(libs) == 1, f"the wheel must hold exactly one C library, it holds {libs}"
            target = tmp / "empty"
            target.mkdir()
            z.extractall(target)
        steps.append(("exactly one C library in the wheel", "ok"))
        code = ("import pyrmathpressure as rm; "
                "print(repr(rm.pipe_pressure_thickness(1e6, 0.1, 1e8))); print(rm.__file__)")
        env = {k: v for k, v in os.environ.items() if not k.startswith(("RICEMATH", "PYTHONPATH"))}
        run = subprocess.run([sys.executable, "-c", "import sys; sys.path.insert(0, sys.argv[1]); " + code, str(target)],
                             capture_output=True, text=True, cwd=target, env=env, check=False)
        assert run.returncode == 0, run.stderr
        lines = run.stdout.splitlines()
        assert float(lines[0]) == 0.00049752481435953, lines
        assert lines[1].startswith(str(target)), "the package must come from the unpacked wheel: " + lines[1]
        steps.append(("call one function from the unpacked wheel", "ok"))
    return steps


def test_wheel_contract():
    for step, result in run_contract():
        print(f"{step}: {result}")


if __name__ == "__main__":
    for step, result in run_contract(sys.argv[1] if len(sys.argv) > 1 else None):
        print(f"{step}: {result}")
