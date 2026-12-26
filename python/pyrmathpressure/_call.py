"""Call helpers for the generated wrappers in `_functions.py`. Hand-written; no formula is here."""

from __future__ import annotations

import ctypes
import enum
from typing import Any, NamedTuple, Sequence

from . import _ffi
from .errors import call_error
from .settings import Measured, Settings

_WARN_KINDS = {0: None, 1: "near_limit", 2: "outside_calibration"}


class Warning(NamedTuple):  # noqa: A001 - the name of the C library
    """A warning of an uncertain result: its kind and the input that caused it."""

    kind: str
    input: str


class Uncertain(NamedTuple):
    """An uncertain result: value, standard deviation and an optional warning."""

    value: float
    std_dev: float
    warning: Warning | None = None


class _CUncertain(ctypes.Structure):
    _fields_ = [
        ("value", ctypes.c_double),
        ("std_dev", ctypes.c_double),
        ("warning_kind", ctypes.c_int32),
        ("warning_input", ctypes.c_char * 48),
    ]


class _CField(ctypes.Structure):
    _fields_ = [("status", ctypes.c_int32), *_CUncertain._fields_]


class Record(NamedTuple):
    """Description of a result with several outputs (written by tools/gen_python_functions.py)."""

    cls: type
    ucls: type
    fields: tuple[tuple[str, str, Any], ...]  # name, "d" or "i", enum class or None
    unc_names: tuple[str, ...]


def _warning(kind: int, text: bytes) -> Warning | None:
    name = _WARN_KINDS.get(kind, f"kind_{kind}")
    return None if name is None else Warning(name, text.decode("utf-8", "replace"))


def _fail(code: int, detail: _ffi.Detail) -> Exception:
    return call_error(
        code,
        detail.argument.decode("utf-8", "replace"),
        detail.reason.decode("utf-8", "replace"),
    )


def _check_settings(settings: Settings | None) -> None:
    """No formula reads a setting yet (spec/functions: `settings: none`), but a wrong type is an error."""
    if settings is not None and not isinstance(settings, Settings):
        raise TypeError("settings= must be a Settings object")


def enum_value(kind: type[enum.IntEnum], value: Any) -> enum.IntEnum:
    """An enum member, or the lower-case name of a member."""
    if isinstance(value, kind):
        return value
    if isinstance(value, str):
        try:
            return kind[value.upper()]
        except KeyError:
            pass
    raise ValueError(f"{value!r} is not a {kind.__name__}")


def _is_unc(x: Any) -> bool:
    return hasattr(x, "std_dev") and hasattr(x, "value")


def _flat(correlation: Any, n: int) -> Any:
    if correlation is None:
        return None
    rows = [float(v) for row in correlation for v in (row if hasattr(row, "__iter__") else [row])]
    if len(rows) != n * n:
        raise call_error(11, "correlation", f"need {n} x {n} values")
    return (ctypes.c_double * (n * n))(*rows)


def _plain(name: str, args: Sequence[Any], out: Any) -> Any:
    detail = _ffi.Detail()
    c_args = [
        ctypes.c_int32(int(a)) if isinstance(a, enum.IntEnum) else ctypes.c_double(float(a))
        for a in args
    ]
    code = getattr(_ffi.lib, "rm_pressure_" + name)(
        *c_args, ctypes.byref(out), ctypes.byref(detail)
    )
    if code != 0:
        raise _fail(code, detail)
    return out


def _propagate(name: str, args: Sequence[Any], correlation: Any, outs: Any, rows: int) -> None:
    fn = getattr(_ffi.lib, "rm_pressure_" + name + "_propagate", None)
    if fn is None:
        raise call_error(12, name, "no uncertain form")
    nums = [a for a in args if not isinstance(a, enum.IntEnum)]
    ints = [ctypes.c_int32(int(a)) for a in args if isinstance(a, enum.IntEnum)]
    n = len(nums)
    values = (ctypes.c_double * n)(*[float(a.value if _is_unc(a) else a) for a in nums])
    sds = (ctypes.c_double * n)(*[float(a.std_dev) if _is_unc(a) else 0.0 for a in nums])
    gradient = (ctypes.c_double * (n * rows))()
    detail = _ffi.Detail()
    code = fn(values, sds, _flat(correlation, n), *ints, outs, gradient, ctypes.byref(detail))
    if code != 0:
        raise _fail(code, detail)


def scalar(name: str, args: Sequence[Any], correlation: Any, settings: Settings | None) -> Any:
    """A function with one number as result: float, or Uncertain when an argument is uncertain."""
    _check_settings(settings)
    if any(_is_unc(a) for a in args):
        out = _CUncertain()
        _propagate(name, args, correlation, ctypes.byref(out), 1)
        return Uncertain(out.value, out.std_dev, _warning(out.warning_kind, out.warning_input))
    if correlation is not None:
        raise call_error(11, "correlation", "no uncertain argument")
    return _plain(name, args, ctypes.c_double()).value


def _struct(rec: Record) -> type:
    cache = _STRUCTS.get(rec.cls)
    if cache is None:
        cache = type(
            "C" + rec.cls.__name__,
            (ctypes.Structure,),
            {"_fields_": [(f, ctypes.c_double if k == "d" else ctypes.c_int32) for f, k, _ in rec.fields]},
        )
        _STRUCTS[rec.cls] = cache
    return cache


_STRUCTS: dict[type, type] = {}


def record(
    name: str, args: Sequence[Any], correlation: Any, settings: Settings | None, rec: Record
) -> Any:
    """A function with several outputs: a named tuple of floats, or of Uncertain."""
    _check_settings(settings)
    if any(_is_unc(a) for a in args):
        k = len(rec.unc_names)
        outs = (_CField * k)()
        _propagate(name, args, correlation, outs, k)
        for field in outs:
            if field.status != 0:
                raise call_error(field.status, name, "an output failed")
        return rec.ucls(
            *[
                Uncertain(f.value, f.std_dev, _warning(f.warning_kind, f.warning_input))
                for f in outs
            ]
        )
    if correlation is not None:
        raise call_error(11, "correlation", "no uncertain argument")
    out = _plain(name, args, _struct(rec)())
    values = []
    for field, kind, enum_cls in rec.fields:
        v = getattr(out, field)
        values.append(float(v) if kind == "d" else (enum_cls(v) if enum_cls else bool(v)))
    return rec.cls(*values)
