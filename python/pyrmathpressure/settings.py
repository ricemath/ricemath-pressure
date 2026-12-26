"""`Settings`: the constants of the calculation. Python opens files and reads the environment; the
text goes to the parser of the C library. There is no YAML parser here."""

from __future__ import annotations

import ctypes
import os
from collections.abc import Mapping
from fractions import Fraction
from pathlib import Path
from typing import NamedTuple

from . import _ffi
from .errors import RicemathError, from_status

ENV_PREFIX = "RICEMATH_PRESSURE_"
_INT64 = 1 << 63


class Measured(NamedTuple):
    """A value with its standard deviation."""

    value: float
    std_dev: float


Value = float | int | Fraction | str | Measured | tuple


def _size_align() -> tuple[int, int]:
    size, align = ctypes.c_size_t(), ctypes.c_size_t()
    _ffi.lib.rm_pressure_settings_size(ctypes.byref(size))
    _ffi.lib.rm_pressure_settings_align(ctypes.byref(align))
    return size.value, align.value


_SIZE, _ALIGN = _size_align()


def _key(name: str) -> str:
    """Attribute name to key: `constants__speed_of_light` is `constants.speed_of_light`."""
    return name.replace("__", ".")


class Settings:
    """One settings block. Each key is an attribute: `s.constants__speed_of_light` (a float, or a
    `Measured` when the standard deviation is not 0). The key `k` is also set with `s.set("k", v)`;
    `k_sd` sets the standard deviation. A `str` selects a named set; a `Fraction` stays exact."""

    __slots__ = ("_block", "_raw")

    def __init__(self) -> None:
        self._raw = ctypes.create_string_buffer(_SIZE + _ALIGN)
        offset = (-ctypes.addressof(self._raw)) % _ALIGN
        self._block = ctypes.c_void_p(ctypes.addressof(self._raw) + offset)
        self._call("settings_default", _SIZE)

    # -- internals ---------------------------------------------------------------------------
    def _call(
        self,
        name: str,
        *args: object,
        config: bool = False,
        path: str | None = None,
        key: str = "",
    ) -> None:
        detail = _ffi.Detail()
        code = getattr(_ffi.lib, "rm_pressure_" + name)(
            self._block, *args, ctypes.byref(detail)
        )
        if code != 0:
            raise from_status(
                code,
                detail.line,
                detail.argument.decode("utf-8", "replace") or key,
                detail.reason.decode("utf-8", "replace"),
                config=config,
                path=path,
            )

    def _apply_text(self, fn: str, text: bytes, path: str | None) -> int:
        applied = ctypes.c_size_t()
        self._call(fn, text, len(text), ctypes.byref(applied), config=True, path=path)
        return applied.value

    # -- public ------------------------------------------------------------------------------
    @classmethod
    def from_file(cls, path: str | os.PathLike[str]) -> Settings:
        """The defaults, then the `.yml` file."""
        s = cls()
        s.apply_file(path)
        return s

    @classmethod
    def from_env(cls, environ: Mapping[str, str] | None = None) -> Settings:
        """The defaults, then the variables `RICEMATH_PRESSURE_*`."""
        s = cls()
        s.apply_env(environ)
        return s

    def apply_file(self, path: str | os.PathLike[str]) -> int:
        """Apply a `.yml` file. The settings stay unchanged on an error."""
        text = Path(path).read_bytes()
        return self._apply_text("settings_apply_yaml", text, os.fspath(path))

    def apply_yaml(self, text: str | bytes) -> int:
        """Apply `.yml` text."""
        data = text.encode("utf-8") if isinstance(text, str) else text
        return self._apply_text("settings_apply_yaml", data, None)

    def apply_env_text(self, text: str | bytes) -> int:
        """Apply the text of a `.env` file."""
        data = text.encode("utf-8") if isinstance(text, str) else text
        return self._apply_text("settings_apply_env_text", data, None)

    def apply_env(self, environ: Mapping[str, str] | None = None) -> int:
        """Apply each variable `RICEMATH_PRESSURE_*`, in the order of their names."""
        env = os.environ if environ is None else environ
        count = 0
        for name in sorted(n for n in env if n.startswith(ENV_PREFIX)):
            raw, value = name.encode(), env[name].encode()
            flag = ctypes.c_int32()
            self._call(
                "settings_apply_env_var",
                raw,
                len(raw),
                value,
                len(value),
                ctypes.byref(flag),
                config=True,
                key=name,
            )
            count += 1 if flag.value else 0
        return count

    def get(self, key: str) -> Measured:
        """Value and standard deviation of a key."""
        raw = key.encode()
        out = _ffi.Measured()
        self._call("settings_get", raw, len(raw), ctypes.byref(out), key=key)
        return Measured(out.value, out.std_dev)

    def set(self, key: str, value: Value) -> None:
        """Set a key. `value`: number, `Fraction`, `(value, std_dev)` or a set name."""
        raw = key.encode()
        if isinstance(value, str):
            name = value.encode()
            self._call("settings_set_named", raw, len(raw), name, len(name), key=key)
            return
        std_dev = 0.0
        if isinstance(value, tuple):
            value, std_dev = value
        if isinstance(value, Fraction):
            if not (-_INT64 <= value.numerator < _INT64 and value.denominator < _INT64):
                raise RicemathError(
                    "OutOfRange", key=key, reason="fraction does not fit in 64 bits"
                )
            self._call(
                "settings_set_fraction",
                raw,
                len(raw),
                value.numerator,
                value.denominator,
                key=key,
            )
            if std_dev:
                sd = (key + "_sd").encode()
                self._call(
                    "settings_set", sd, len(sd), float(std_dev), 0.0, key=key + "_sd"
                )
            return
        self._call("settings_set", raw, len(raw), float(value), float(std_dev), key=key)

    def yaml(self) -> str:
        """The settings as config text."""
        cap = 8192
        while True:
            buf = ctypes.create_string_buffer(cap)
            needed = ctypes.c_size_t()
            detail = _ffi.Detail()
            code = _ffi.lib.rm_pressure_settings_yaml(
                self._block, buf, cap, ctypes.byref(needed), ctypes.byref(detail)
            )
            if code == 0:
                return buf.value.decode("utf-8")
            if code != 102:
                raise RicemathError("Internal", reason=f"status {code}")
            cap = max(needed.value + 1, cap * 2)

    def fingerprint(self) -> int:
        """FNV-1a (64 bit) of the config text. It is not a security hash."""
        out = ctypes.c_uint64()
        self._call("settings_fingerprint", ctypes.byref(out))
        return out.value

    def copy(self) -> Settings:
        """An independent copy."""
        other = Settings()
        ctypes.memmove(other._block, self._block, _SIZE)
        return other

    def __eq__(self, other: object) -> bool:
        return isinstance(other, Settings) and self.yaml() == other.yaml()

    __hash__ = None  # type: ignore[assignment]

    def __repr__(self) -> str:
        return f"Settings(fingerprint={self.fingerprint():#018x})"

    def __getattr__(self, name: str) -> Measured | float:
        if name.startswith("_"):
            raise AttributeError(name)
        try:
            m = self.get(_key(name))
        except RicemathError as error:
            raise AttributeError(f"no setting {name!r}: {error.kind}") from error
        return m.value if m.std_dev == 0 else m

    def __setattr__(self, name: str, value: Value) -> None:
        if name in Settings.__slots__:
            object.__setattr__(self, name, value)
        else:
            self.set(_key(name), value)


def load_env_file(path: str | os.PathLike[str]) -> Settings:
    """The defaults, then a `.env` file. It does not change `os.environ`."""
    text = Path(path).read_bytes()
    s = Settings()
    s._apply_text("settings_apply_env_text", text, os.fspath(path))
    return s
