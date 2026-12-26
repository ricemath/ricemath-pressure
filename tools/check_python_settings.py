"""Checks the Python package settings: the cases of spec/config_cases.tsv, the order of the sources,
a wrong key, RICEMATH_CONFIG in a new process and 4 threads. Run: python3 -I tools/check_python_settings.py"""

import os
import subprocess
import sys
import tempfile
import threading
from contextlib import suppress
from fractions import Fraction
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "python"))
for var in [
    v for v in os.environ if v.startswith(("RICEMATH_PRESSURE_", "RICEMATH_CONFIG"))
]:
    del os.environ[var]

import pyrmathpressure as rm  # pyright: ignore[reportMissingImports]
from pyrmathpressure import (  # pyright: ignore[reportMissingImports]
    ConfigError,
    Settings,
    load_env_file,
)

FAILS = []


def check(cond, what):
    if not cond:
        FAILS.append(what)


def unescape(text):
    return text.replace("\\n", "\n").replace("\\r", "\r").replace("\\t", "\t")


def cases():
    text = Path(ROOT, "spec", "config_cases.tsv").read_text(encoding="utf-8")
    for line in text.splitlines():
        if line.strip() and not line.startswith("#"):
            yield line.split("\t")


def run_cases():
    n = 0
    for cid, form, text, expect, checks in cases():
        n += 1
        s = Settings()
        body = unescape(text)
        fn = s.apply_yaml if form == "yaml" else s.apply_env_text
        words = expect.split()
        try:
            applied = fn(body)
            got = ("ok", applied)
        except ConfigError as e:
            got = ("error", e.kind, e.line)
            check(e.key is not None and e.reason is not None, cid + " fields")
        want = (
            ("ok", int(words[1]))
            if words[0] == "ok"
            else ("error", words[1], int(words[2]))
        )
        check(got == want, f"{cid}: got {got} want {want}")
        for item in filter(None, checks.split(";")):
            key, rest = item.split("=")
            value, sd = rest.split()
            m = s.get(key)
            check(
                (m.value, m.std_dev) == (float(value), float(sd)),
                f"{cid}: {key} is {m}",
            )
    check(n >= 33, "case count")


def run_features():
    s = Settings()
    s.set("constants.gravitational_constant", Fraction(1, 3))
    check(s.get("constants.gravitational_constant").value == 1 / 3, "fraction")
    s.constants__speed_of_light = (3e8, 10.0)
    check(tuple(s.constants__speed_of_light) == (3e8, 10.0), "attribute with sd")
    c = s.copy()
    c.constants__speed_of_light = 2e8
    check(
        s.constants__speed_of_light != c.constants__speed_of_light,
        "copy is independent",
    )
    check(
        Settings().fingerprint() == Settings().fingerprint() != s.fingerprint(),
        "fingerprint",
    )
    again = Settings()
    again.apply_yaml(s.yaml())
    check(again == s, "yaml round trip")
    check(Settings.from_env({}) == Settings(), "from_env empty")
    try:
        s.set("constants.gravity", 1.0)
        check(False, "wrong key accepted")
    except ValueError as e:
        check(getattr(e, "kind", None) == "UnknownKey", "wrong key kind")
    with suppress(AttributeError):
        _ = s.constants__nope
        check(False, "attribute of wrong key")
    with tempfile.TemporaryDirectory() as d:
        env = os.path.join(d, ".env")
        Path(env).write_text("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=3e8\n")
        check(load_env_file(env).constants__speed_of_light == 3e8, "env file")
        check(
            "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT" not in os.environ,
            "env untouched",
        )
        yml = os.path.join(d, "ricemath.yml")
        Path(yml).write_text(
            "pressure:\n  constants.speed_of_light: 3e8\n  constants.speed_of_light: 4e8\n"
        )
        try:
            Settings.from_file(yml)
            check(False, "bad file accepted")
        except ConfigError as e:
            check(
                e.kind == "DuplicateKey" and e.line == 3 and yml in str(e),
                "bad file error",
            )


def run_order():
    with tempfile.TemporaryDirectory() as d:
        yml = os.path.join(d, "ricemath.yml")
        Path(yml).write_text(
            "pressure:\n  constants.speed_of_light: 3e8\n  constants.planck_constant: 7e-34\n"
        )
        env = {"RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT": "4e8"}
        s = Settings()
        s.apply_file(yml)
        s.apply_env(env)
        check(s.constants__speed_of_light == 4e8, "env beats file")
        check(s.constants__planck_constant == 7e-34, "file beats default")
        s.constants__speed_of_light = 5e8
        check(
            rm.effective(s).constants__speed_of_light == 5e8, "program value / argument"
        )
        # RICEMATH_CONFIG in a new process, and the error of a wrong file at import
        code = (
            "import pyrmathpressure as p; print(p.settings.constants__speed_of_light)"
        )
        base = os.environ | {"RICEMATH_CONFIG": yml}
        run = subprocess.run(
            [
                sys.executable,
                "-I",
                "-c",
                "import sys; sys.path.insert(0, sys.argv[1]);" + code,
                os.path.join(ROOT, "python"),
            ],
            env=base,
            capture_output=True,
            text=True,
            check=False,
        )
        check(
            run.stdout.strip() == "300000000.0",
            f"RICEMATH_CONFIG: {run.stdout} {run.stderr}",
        )
        run = subprocess.run(
            [
                sys.executable,
                "-I",
                "-c",
                "import sys; sys.path.insert(0, sys.argv[1]);" + code,
                os.path.join(ROOT, "python"),
            ],
            env=base | env,
            capture_output=True,
            text=True,
            check=False,
        )
        check(run.stdout.strip() == "400000000.0", "environment in a new process")
        Path(yml).write_text(Path(yml).read_text() + "  constants.gravity: 1\n")
        run = subprocess.run(
            [
                sys.executable,
                "-I",
                "-c",
                "import sys; sys.path.insert(0, sys.argv[1]);" + code,
                os.path.join(ROOT, "python"),
            ],
            env=base,
            capture_output=True,
            text=True,
            check=False,
        )
        check(
            run.returncode != 0 and yml in run.stderr and "line 4" in run.stderr,
            "import error names file and line",
        )


def run_threads():
    results = [None] * 4

    def work(i):
        s = Settings()
        for _ in range(200):
            s.constants__speed_of_light = 1e8 * (i + 1)
            s.apply_yaml(f"pressure:\n  constants.planck_constant: {i + 1}\n")
        results[i] = (s.constants__speed_of_light, s.constants__planck_constant)

    threads = [threading.Thread(target=work, args=(i,)) for i in range(4)]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    check(
        results == [(1e8 * (i + 1), float(i + 1)) for i in range(4)],
        f"threads {results}",
    )


for fn in (run_cases, run_features, run_order, run_threads):
    try:
        fn()
    except (AssertionError, ValueError, OSError, AttributeError, TypeError) as e:
        FAILS.append(f"{fn.__name__}: {type(e).__name__}: {e}")
if FAILS:
    sys.exit("FAILED:\n" + "\n".join(FAILS))
print("python settings: ok")
