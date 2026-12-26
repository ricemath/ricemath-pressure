"""Checks the Python wrappers: replays tests/data/*.tsv against the C call (the same bits), an exact input
gives the plain value, an uncertain input gives an uncertain result, one invalid input for each function.
Run: python3 -I tools/check_python_functions.py"""

import contextlib
import ctypes
import glob
import inspect
import math
import os
import re
import struct
import sys
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "python"))
for var in [v for v in os.environ if v.startswith(("RICEMATH_PRESSURE_", "RICEMATH_CONFIG"))]:
    del os.environ[var]

import pyrmathpressure as rm  # pyright: ignore[reportMissingImports]
from pyrmathpressure import _ffi  # pyright: ignore[reportMissingImports]

FAILS = []
ENUMS = {n: getattr(rm, n) for n in ("Shape", "Ends", "CoverEdge", "Criterion")}


def check(cond, what):
    if not cond:
        FAILS.append(what)


def bits(x):
    return struct.pack("<d", x)


def rows():
    for path in sorted(glob.glob(os.path.join(ROOT, "tests", "data", "*.tsv"))):
        text = Path(path).read_text(encoding="utf-8")
        for line in text.split("\n")[1:]:
            c = line.split("\t")
            if len(c) >= 6 and hasattr(rm, c[0]):
                yield c


def build_args(fn, option, inputs):
    """Arguments in the order of the signature; enum arguments from the option text."""
    opts = [] if option == "-" else option.split(":")
    values = [float(v) for v in inputs.split(";")]
    args = []
    for param in inspect.signature(fn).parameters.values():
        if param.kind is param.KEYWORD_ONLY:
            continue
        ann = str(param.annotation).split(" | ")[0]
        if ann in ENUMS:
            word = opts.pop(0)
            members = [m for m in ENUMS[ann] if word == m.name.lower() or word in m.name.lower()]
            args.append(members[0])
        else:
            args.append(values.pop(0))
    return args


def direct_c(name, args):
    """The C call without the wrapper: only for a function with one number as result."""
    out, detail = ctypes.c_double(), _ffi.Detail()
    c_args = [ctypes.c_int32(int(a)) if isinstance(a, int) else ctypes.c_double(a) for a in args]
    code = getattr(_ffi.lib, "rm_pressure_" + name)(*c_args, ctypes.byref(out), ctypes.byref(detail))
    return code, out.value


def replay():
    seen = {}
    for name, case, option, inputs, output, value, _ in (c[:7] for c in rows()):
        fn = getattr(rm, name)
        args = build_args(fn, option, inputs)
        res = fn(*args)
        tag = f"{name}/{case}/{option}/{output}"
        got = res if isinstance(res, float) else getattr(res, output)
        want = float(value)
        check(math.isclose(got, want, rel_tol=1e-9, abs_tol=1e-12 * max(abs(float(v)) for v in inputs.split(";"))), f"{tag}: {got} != {want}")
        if isinstance(res, float):
            code, c_value = direct_c(name, args)
            check(code == 0 and bits(c_value) == bits(got), f"{tag}: bits differ from the C call")
        # an exact input (standard deviation 0) gives the plain value
        exact = [rm.Measured(a, 0.0) if isinstance(a, float) else a for a in args]
        try:
            u = fn(*exact)
        except rm.CallError:
            check(name in ("external_collapse", "largest_unsupported_length"), f"{tag}: no uncertain form")
        else:
            ug = u if isinstance(u, rm.Uncertain) else getattr(u, output, None)
            if ug is not None:
                check(bits(ug.value) == bits(got) and ug.std_dev == 0.0, f"{tag}: exact input differs")
        if name not in seen:
            seen[name] = (fn, args)
    return seen


def check_uncertain(seen):
    """An uncertain input gives a standard deviation; a correlation matrix is accepted."""
    fn, args = seen["sphere_thickness"]
    unc = [rm.Measured(a, 0.01 * abs(a)) if isinstance(a, float) else a for a in args]
    r0 = fn(*unc)
    check(isinstance(r0, rm.Uncertain) and r0.std_dev > 0 and r0.warning is None, "uncertain sphere_thickness")
    n = len(unc)
    ident = [[1.0 if i == j else 0.0 for j in range(n)] for i in range(n)]
    check(fn(*unc, correlation=ident).std_dev == r0.std_dev, "identity correlation changes the result")
    full = [[1.0] * n for _ in range(n)]
    check(fn(*unc, correlation=full).std_dev != r0.std_dev, "full correlation gives the same result")
    try:
        fn(*unc, correlation=[[1.0]])
        check(False, "wrong correlation size accepted")
    except rm.CallError as e:
        check(e.kind == "BadCorrelation", f"correlation error kind {e.kind}")


def check_invalid(seen):
    """One invalid input for each function (the first number is not finite)."""
    for name, (fn, args) in seen.items():
        bad = list(args)
        k = next(i for i, a in enumerate(bad) if isinstance(a, float))
        bad[k] = float("nan")
        try:
            fn(*bad)
            check(False, f"{name}: invalid input accepted")
        except rm.CallError as e:
            check(e.kind in ("NotFinite", "OutOfRange"), f"{name}: error kind {e.kind}")


def check_no_row():
    """The two functions without a reference row: an invalid input, and no uncertain form."""
    nan = float("nan")
    for fn, args in (
        (rm.external_collapse, (nan, 0.3, 0.01, 0.5, 3.0)),
        (rm.largest_unsupported_length, (1e6, nan, 0.3, 0.01, 0.5, 3.0)),
    ):
        try:
            fn(*args)
            check(False, f"{fn.__name__}: invalid input accepted")
        except rm.CallError as e:
            check(e.kind in ("NotFinite", "OutOfRange"), f"{fn.__name__}: error kind {e.kind}")
        try:
            fn(*[rm.Measured(a, 0.0) if not math.isnan(a) else a for a in args])
        except rm.CallError as e:
            check(e.kind in ("Unavailable", "NotFinite", "OutOfRange"), f"{fn.__name__}: kind {e.kind}")


def check_api(seen):
    exported = {n for n in dir(rm) if not n.startswith("_") and callable(getattr(rm, n))}
    functions = {line.split()[1][len("rm_pressure_"):] for line in header_functions()}
    check(not (functions - exported), f"not exported: {sorted(functions - exported)}")
    check(len(seen) >= 40, f"only {len(seen)} functions have a reference row")
    # enums, calibrations, settings=
    check(rm.Shape.SPHERE == 1 and rm.Ends["PLANE_STRAIN"] == 2, "enum values")
    check(rm.calibrations() == {}, "calibrations() lists the shipped sets")
    check(rm.sphere_thickness(1e6, 1.0, 1e8, 1.0, settings=rm.Settings()) == rm.sphere_thickness(1e6, 1.0, 1e8, 1.0), "settings=")
    with contextlib.suppress(TypeError):
        rm.sphere_thickness(1e6, 1.0, 1e8, 1.0, settings=3)
        check(False, "settings= of a wrong type accepted")
    with contextlib.suppress(ValueError):
        rm.thin_wall_required_thickness(1e6, 1.0, 1e8, 1.0, "cube")
        check(False, "wrong enum name accepted")


def main():
    seen = replay()
    check_uncertain(seen)
    check_invalid(seen)
    check_no_row()
    check_api(seen)
    if FAILS:
        sys.exit("check_python_functions: " + "; ".join(FAILS[:20]) + f" ({len(FAILS)} failures)")
    print(f"check_python_functions: {len(seen)} functions ok")


def header_functions():
    text = Path(ROOT, "capi", "include", "ricemath_pressure.h").read_text(encoding="utf-8")
    for m in re.finditer(r"^int32_t (rm_pressure_(\w+))\(", text, re.MULTILINE):
        n = m.group(2)
        if not n.startswith("settings_") and not n.endswith(("_u", "_propagate", "_batch")):
            yield "x " + m.group(1)


main()
