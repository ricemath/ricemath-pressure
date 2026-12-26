"""ctypes binding to the C library. Finds the library; it never reads a settings file."""

from __future__ import annotations

import ctypes
import sys
from pathlib import Path

_HERE = Path(__file__).resolve().parent


class Detail(ctypes.Structure):
    _fields_ = [
        ("kind", ctypes.c_int32),
        ("argument", ctypes.c_char * 48),
        ("reason", ctypes.c_char * 64),
        ("line", ctypes.c_uint32),
        ("start", ctypes.c_uint32),
        ("end", ctypes.c_uint32),
    ]


class Measured(ctypes.Structure):
    _fields_ = [("value", ctypes.c_double), ("std_dev", ctypes.c_double)]


def _names() -> list[str]:
    if sys.platform == "win32":
        return ["ricemath_pressure_capi.dll"]
    if sys.platform == "darwin":
        return ["libricemath_pressure_capi.dylib"]
    return ["libricemath_pressure_capi.so"]


def _candidates() -> list[Path]:
    root = _HERE.parents[1]  # the repository, for a build from source
    folders = [_HERE / "_lib", root / "target" / "release", root / "target" / "debug"]
    return [folder / name for folder in folders for name in _names()]


def _load() -> ctypes.CDLL:
    tried = []
    for path in _candidates():
        if path.is_file():
            return ctypes.CDLL(str(path))
        tried.append(str(path))
    raise ImportError(
        "C library of ricemath-pressure not found; tried: " + ", ".join(tried)
    )


lib = _load()

_P = ctypes.c_void_p
_S = ctypes.c_size_t
_C = ctypes.c_char_p
_D = ctypes.POINTER(Detail)


def _sig(name: str, *args: object) -> None:
    fn = getattr(lib, "rm_pressure_" + name)
    fn.argtypes = list(args)
    fn.restype = ctypes.c_int32


_sig("settings_size", ctypes.POINTER(_S))
_sig("settings_align", ctypes.POINTER(_S))
_sig("settings_default", _P, _S, _D)
_sig("settings_get", _P, _C, _S, ctypes.POINTER(Measured), _D)
_sig("settings_set", _P, _C, _S, ctypes.c_double, ctypes.c_double, _D)
_sig("settings_set_fraction", _P, _C, _S, ctypes.c_int64, ctypes.c_int64, _D)
_sig("settings_set_named", _P, _C, _S, _C, _S, _D)
_sig("settings_apply_yaml", _P, _C, _S, ctypes.POINTER(_S), _D)
_sig("settings_apply_env_text", _P, _C, _S, ctypes.POINTER(_S), _D)
_sig("settings_apply_env_var", _P, _C, _S, _C, _S, ctypes.POINTER(ctypes.c_int32), _D)
_sig("settings_yaml", _P, ctypes.c_char_p, _S, ctypes.POINTER(_S), _D)
_sig("settings_fingerprint", _P, ctypes.POINTER(ctypes.c_uint64), _D)
_sig("settings_validate", _P, _D)
_sig("settings_info_count", ctypes.POINTER(_S))
_sig("settings_info", _S, ctypes.c_int32, ctypes.c_char_p, _S, ctypes.POINTER(_S), _D)
for _name, _index in ("settings_yaml", 1), ("settings_info", 2):
    _argtypes = list(getattr(lib, "rm_pressure_" + _name).argtypes or [])
    _argtypes[_index] = ctypes.c_void_p
    getattr(lib, "rm_pressure_" + _name).argtypes = _argtypes
