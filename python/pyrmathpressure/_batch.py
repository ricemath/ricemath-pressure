"""Batch calls: each argument is a list, an `array.array` or any object with the buffer protocol (a NumPy
array works; NumPy is no dependency). The result is an `array.array` of `float`. Hand-written; no formula here."""

from __future__ import annotations

import array
import ctypes
from collections.abc import Callable
from typing import Any

from . import _ffi
from .errors import call_error

# name -> (argument names, unit text); the order is the order of the C header.
_TABLE: dict[str, tuple[tuple[str, ...], str]] = {
    "pipe_pressure_thickness": (("p", "d_o", "s"), "p Pa, d_o m, s Pa -> m"),
    "pipe_pressure_thickness_simple": (("p", "d_o", "s"), "p Pa, d_o m, s Pa -> m"),
    "pipe_bending_stress": (
        ("m_in", "m_out", "i_in", "i_out", "z"),
        "m_in N m, m_out N m, i_in factor, i_out factor, z m^3 -> Pa",
    ),
    "pipe_displacement_stress": (("s_a", "s_b", "s_t"), "s_a Pa, s_b Pa, s_t Pa -> Pa"),
    "saddle_shear_stress": (("v", "r", "t"), "v N, r m, t m -> Pa"),
    "saddle_longitudinal_stress": (
        ("m", "r", "t", "k1"),
        "m N m, r m, t m, k1 factor -> Pa",
    ),
    "cylinder_thickness_hoop": (("p", "r", "s", "e"), "p Pa, r m, s Pa, e joint factor -> m"),
    "cylinder_pressure_hoop": (("t", "r", "s", "e"), "t m, r m, s Pa, e joint factor -> Pa"),
}
_D = ctypes.POINTER(_ffi.Detail)
_DP = ctypes.POINTER(ctypes.c_double)
for _n, (_args, _u) in _TABLE.items():
    _fn = getattr(_ffi.lib, f"rm_pressure_{_n}_batch")
    _fn.argtypes = [_DP] * len(_args) + [
        ctypes.c_size_t,
        _DP,
        ctypes.POINTER(ctypes.c_size_t),
        _D,
    ]
    _fn.restype = ctypes.c_int32


def as_doubles(values: Any, name: str) -> array.array[float]:
    """`values` as `array.array('d')`: no copy for an `array.array('d')`.

    Units: values keep the unit of the caller; the result is floats with no unit"""
    if isinstance(values, array.array) and values.typecode == "d":
        return values
    try:
        view = memoryview(values)
    except TypeError:
        return array.array("d", (float(v) for v in values))
    if view.ndim != 1:
        raise call_error(11, name, "need a one-dimensional sequence")
    if view.format == "d":
        return array.array("d", bytes(view))
    return array.array("d", (float(v) for v in view.tolist()))


def _address(a: array.array[float]) -> Any:
    return ctypes.cast(a.buffer_info()[0], _DP)


def _make(name: str, args: tuple[str, ...], units: str) -> Callable[..., array.array[float]]:
    c_fn = getattr(_ffi.lib, f"rm_pressure_{name}_batch")

    def batch(*values: Any, **named: Any) -> array.array[float]:
        if named:
            values = values + tuple(named.pop(a) for a in args[len(values) :])
            if named:
                raise TypeError(f"{name}_batch: unknown argument {min(named)!r}")
        if len(values) != len(args):
            raise TypeError(f"{name}_batch takes {len(args)} arguments ({', '.join(args)})")
        arrays = list(map(as_doubles, values, args))
        n = len(arrays[0])
        for a, arr in zip(args, arrays):
            if len(arr) != n:
                raise call_error(13, a, f"length {len(arr)}, need {n}")
        out = array.array("d", bytes(8 * n))
        bad = ctypes.c_size_t()
        detail = _ffi.Detail()
        code = c_fn(
            *[_address(a) for a in arrays],
            n,
            _address(out),
            ctypes.byref(bad),
            ctypes.byref(detail),
        )
        if code != 0:
            error = call_error(
                code,
                detail.argument.decode("utf-8", "replace"),
                detail.reason.decode("utf-8", "replace"),
            )
            error.index = bad.value  # type: ignore[attr-defined]
            raise error
        return out

    batch.__name__ = f"{name}_batch"
    batch.__doc__ = f"Batch of `{name}` ({units}). Lists, array.array or buffers in; array.array out."
    return batch


pipe_pressure_thickness_batch: Callable[..., array.array[float]] = _make("pipe_pressure_thickness", *_TABLE["pipe_pressure_thickness"])
pipe_pressure_thickness_simple_batch: Callable[..., array.array[float]] = _make("pipe_pressure_thickness_simple", *_TABLE["pipe_pressure_thickness_simple"])
pipe_bending_stress_batch: Callable[..., array.array[float]] = _make("pipe_bending_stress", *_TABLE["pipe_bending_stress"])
pipe_displacement_stress_batch: Callable[..., array.array[float]] = _make("pipe_displacement_stress", *_TABLE["pipe_displacement_stress"])
saddle_shear_stress_batch: Callable[..., array.array[float]] = _make("saddle_shear_stress", *_TABLE["saddle_shear_stress"])
saddle_longitudinal_stress_batch: Callable[..., array.array[float]] = _make("saddle_longitudinal_stress", *_TABLE["saddle_longitudinal_stress"])
cylinder_thickness_hoop_batch: Callable[..., array.array[float]] = _make("cylinder_thickness_hoop", *_TABLE["cylinder_thickness_hoop"])
cylinder_pressure_hoop_batch: Callable[..., array.array[float]] = _make("cylinder_pressure_hoop", *_TABLE["cylinder_pressure_hoop"])

__all__ = [
    "cylinder_pressure_hoop_batch",
    "cylinder_thickness_hoop_batch",
    "pipe_bending_stress_batch",
    "pipe_displacement_stress_batch",
    "pipe_pressure_thickness_batch",
    "pipe_pressure_thickness_simple_batch",
    "saddle_longitudinal_stress_batch",
    "saddle_shear_stress_batch",
]
