"""Checks `describe()` and the `_batch` calls of the Python package, and runs the README examples and the wheel
contract. Run: python3 -I tools/check_python_user.py"""

import array
import contextlib
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "python"))
for var in [v for v in os.environ if v.startswith("RICEMATH_")]:
    del os.environ[var]

import pyrmathpressure as rm  # pyright: ignore[reportMissingImports]

FAILS = []


def check(cond, what):
    if not cond:
        FAILS.append(what)


def raises(fn, kind):
    try:
        fn()
    except rm.CallError as e:
        return e.kind == kind
    return False


def describe_cases():
    s = rm.Settings()
    d = s.describe(as_dict=True)
    check(len(d) == 6 and all(set(v) >= {"value", "std_dev", "unit", "citation", "source"} for v in d.values()), "keys")
    check(d["constants.speed_of_light"]["source"] == "default", "default source")
    check("CODATA 2022" in d["constants.speed_of_light"]["citation"], "default citation")
    check(d["constants.speed_of_light"]["unit"] == "m s^-1", "unit")
    check(d["constants.gravitational_constant"]["std_dev"] > 0, "std_dev")
    text = s.describe()
    check(isinstance(text, str) and "constants.planck_constant" in text and "from: default" in text, "text")
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "a.yml")
        with open(path, "w", encoding="utf-8") as f:
            f.write("other:\n  constants.speed_of_light: 1\npressure:\n  constants: codata2022\n  constants.speed_of_light: 3e8\n")
        s.apply_file(path)
        d = s.describe(as_dict=True)
        check(d["constants.speed_of_light"]["source"] == f"file {path} line 5", "file line: " + d["constants.speed_of_light"]["source"])
        check(d["constants.speed_of_light"]["citation"].startswith("none"), "direct value has no citation")
        check(d["constants.planck_constant"]["source"] == f"file {path} line 4", "named set line")
        check("CODATA" in d["constants.planck_constant"]["citation"], "named set citation")
        env = os.path.join(folder, "a.env")
        with open(env, "w", encoding="utf-8") as f:
            f.write("# x\nexport RICEMATH_PRESSURE_CONSTANTS__BOLTZMANN_CONSTANT=1e-23\n")
        e = rm.load_env_file(env).describe(as_dict=True)["constants.boltzmann_constant"]
        check(e["source"] == f"file {env} line 2" and e["value"] == 1e-23, "env file")
    s.apply_env({"RICEMATH_PRESSURE_CONSTANTS__PLANCK_CONSTANT": "1e-34"})
    check(s.describe(as_dict=True)["constants.planck_constant"]["source"] == "environment variable RICEMATH_PRESSURE_CONSTANTS__PLANCK_CONSTANT", "env var")
    s.set("constants.planck_constant", 2e-34)
    check(s.describe(as_dict=True)["constants.planck_constant"]["source"] == "program", "program")
    c = s.copy()
    s.set("constants.speed_of_light", 1.0)
    check(c.describe(as_dict=True)["constants.speed_of_light"]["source"].startswith("file"), "copy keeps the origin")
    check(rm.describe(rm.Settings(), as_dict=True)["constants.speed_of_light"]["value"] == 299792458.0, "module describe")
    bad = rm.Settings()
    try:
        bad.apply_yaml("pressure:\n  constants.nope: 1\n")
    except rm.ConfigError:
        pass
    check(bad.describe(as_dict=True)["constants.speed_of_light"]["source"] == "default", "an error changes no origin")


def batch_cases():
    f = rm.pipe_pressure_thickness_batch
    want = array.array("d", [rm.pipe_pressure_thickness(p, 0.1, 1e8) for p in (1e6, 2e6, 3e6)])
    got = f([1e6, 2e6, 3e6], array.array("d", [0.1] * 3), memoryview(array.array("d", [1e8] * 3)))
    check(isinstance(got, array.array) and got.typecode == "d" and got == want, "same bits as the plain call")
    check(f(array.array("f", [1e6]), [0.1], (1e8,)) == array.array("d", [want[0]]), "float32 and tuple")
    check(len(f([], [], [])) == 0, "empty")
    check(f(p=[1e6], d_o=[0.1], s=[1e8]) == array.array("d", [want[0]]), "keywords")
    check(raises(lambda: f([1e6], [0.1, 0.1], [1e8]), "LengthMismatch"), "length mismatch")
    try:
        f([1e6, -1.0, 1e6], [0.1] * 3, [1e8] * 3)
        check(False, "bad item")
    except rm.CallError as e:
        check(e.kind == "OutOfRange" and e.key == "p" and e.index == 1, "bad item index")
    check(raises(lambda: f([float("nan")], [0.1], [1e8]), "NotFinite") or raises(lambda: f([float("nan")], [0.1], [1e8]), "OutOfRange"), "nan")
    with contextlib.suppress(TypeError):
        f([1.0])
        check(False, "argument count")
    for name in rm._batch.__all__:
        check(callable(getattr(rm, name)) and name in rm.__all__, name)
    check(len(rm._batch.__all__) == 8, "eight batch functions")


def run(script):
    r = subprocess.run([sys.executable, "-I", os.path.join(ROOT, *script)], capture_output=True, text=True, check=False)
    check(r.returncode == 0, " ".join(script) + ": " + r.stdout[-1500:] + r.stderr[-1500:])
    return r.stdout


describe_cases()
batch_cases()
run(("tools", "check_python_readme.py"))
out = run(("python", "tests", "test_wheel_contract.py"))
check("ok" in out, "wheel contract: " + out)
if FAILS:
    sys.exit("check_python_user: " + "\n".join(FAILS))
print("check_python_user: ok")
for line in out.splitlines():
    print("  " + line)
