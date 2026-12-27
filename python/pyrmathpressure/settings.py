"""`Settings`: the constants of the calculation. Python opens files and reads the environment; the
text goes to the parser of the C library. There is no YAML parser here."""

from __future__ import annotations

import ctypes
import os
from collections.abc import Mapping
from fractions import Fraction
from pathlib import Path
from typing import ClassVar, NamedTuple

from . import _describe_data, _ffi
from .errors import RicemathError, from_status

ENV_PREFIX = "RICEMATH_PRESSURE_"
_INT64 = 1 << 63


class Measured(NamedTuple):
    """A value with its standard deviation."""

    value: float
    std_dev: float


Value = float | int | Fraction | str | Measured | tuple[float, float]


def _size_align() -> tuple[int, int]:
    size, align = ctypes.c_size_t(), ctypes.c_size_t()
    _ffi.lib.rm_pressure_settings_size(ctypes.byref(size))
    _ffi.lib.rm_pressure_settings_align(ctypes.byref(align))
    return size.value, align.value


_SIZE, _ALIGN = _size_align()
_DEFAULT_SET = "codata2022"
_KEYS = tuple(_describe_data.SETS[_DEFAULT_SET])
_GROUPS = frozenset(k.split(".")[0] for k in _KEYS)
_NO_CITATION = "none: the value was set directly"


def _unquote(raw: str) -> str:
    raw = raw.strip()
    if len(raw) >= 2 and raw[0] == raw[-1] and raw[0] in "'\"":
        return raw[1:-1]
    return raw


def _yaml_assignments(text: str) -> list[tuple[int, str, str]]:
    """(line, key, raw value) of each `key: value` line in the section `pressure`. A light scan for the
    origin of a value only; the C library parses the text."""
    found: list[tuple[int, str, str]] = []
    stack: list[tuple[int, str]] = []
    for number, line in enumerate(text.splitlines(), 1):
        body = line.split("#", 1)[0].rstrip()
        if not body.strip() or ":" not in body:
            continue
        indent = len(body) - len(body.lstrip())
        name, _, raw = body.strip().partition(":")
        while stack and stack[-1][0] >= indent:
            stack.pop()
        path = [n for _, n in stack]
        if not path:
            if indent == 0:
                stack.append((indent, name.strip()))
            continue
        if path[0] != "pressure":
            continue
        parent = ".".join(path[1:])
        key = parent if name.strip() == "set" and parent else ".".join([*path[1:], name.strip()])
        if raw.strip():
            found.append((number, key, raw.strip()))
        else:
            stack.append((indent, name.strip()))
    return found


def _env_assignments(text: str) -> list[tuple[int, str, str, str]]:
    """(line, key, raw value, variable name) of each `RICEMATH_PRESSURE_*=value` line."""
    found = []
    for number, line in enumerate(text.splitlines(), 1):
        body = line.strip()
        if body.startswith("export "):
            body = body[7:].strip()
        name, eq, raw = body.partition("=")
        name = name.strip()
        if eq and name.startswith(ENV_PREFIX):
            found.append((number, _env_key(name), raw.strip(), name))
    return found


def _env_key(name: str) -> str:
    return name[len(ENV_PREFIX) :].lower().replace("__", ".")


def _key(name: str) -> str:
    """Attribute name to key: `constants__speed_of_light` is `constants.speed_of_light`."""
    return name.replace("__", ".")


class Settings:
    """One settings block. Each key is an attribute: `s.constants__speed_of_light` (a float, or a
    `Measured` when the standard deviation is not 0). The key `k` is also set with `s.set("k", v)`;
    `k_sd` sets the standard deviation. A `str` selects a named set; a `Fraction` stays exact."""

    __slots__ = ("_block", "_origin", "_raw")

    def __init__(self) -> None:
        self._origin: dict[str, tuple[str, str | None]] = dict.fromkeys(
            _KEYS, ("default", _DEFAULT_SET)
        )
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

    def _track(self, items: list[tuple[str, str, str]]) -> None:
        """Record the origin of each assignment (label, key, raw value) that the C library accepted.
        A named set goes first, then the single keys, as the C library applies them."""
        for label, key, raw in items:
            if key in _GROUPS:
                for k in _KEYS:
                    if k.startswith(key + "."):
                        self._origin[k] = (label, _unquote(raw))
        touched: set[str] = set()
        for label, key, _raw in sorted(items, key=lambda i: i[1].endswith("_sd")):
            base = key.removesuffix("_sd")
            if base in self._origin and base not in touched:
                self._origin[base] = (label, None)
                touched.add(base)

    def _track_yaml(self, text: bytes, where: str) -> None:
        body = text.decode("utf-8", "replace")
        self._track([(f"{where} line {n}", k, r) for n, k, r in _yaml_assignments(body)])

    def _track_env_text(self, text: bytes, where: str) -> None:
        body = text.decode("utf-8", "replace")
        self._track([(f"{where} line {n}", k, r) for n, k, r, _ in _env_assignments(body)])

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
        count = self._apply_text("settings_apply_yaml", text, os.fspath(path))
        self._track_yaml(text, f"file {os.fspath(path)}")
        return count

    def apply_yaml(self, text: str | bytes) -> int:
        """Apply `.yml` text."""
        data = text.encode("utf-8") if isinstance(text, str) else text
        count = self._apply_text("settings_apply_yaml", data, None)
        self._track_yaml(data, "yaml text")
        return count

    def apply_env_text(self, text: str | bytes) -> int:
        """Apply the text of a `.env` file."""
        data = text.encode("utf-8") if isinstance(text, str) else text
        count = self._apply_text("settings_apply_env_text", data, None)
        self._track_env_text(data, "env text")
        return count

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
            if flag.value:
                count += 1
                self._track([(f"environment variable {name}", _env_key(name), env[name])])
        return count

    def get(self, key: str) -> Measured:
        """Value and standard deviation of a key."""
        raw = key.encode()
        out = _ffi.Measured()
        self._call("settings_get", raw, len(raw), ctypes.byref(out), key=key)
        return Measured(out.value, out.std_dev)

    def set(self, key: str, value: Value) -> None:
        """Set a key. `value`: number, `Fraction`, `(value, std_dev)` or a set name."""
        self._set(key, value)
        self._track([("program", key, value if isinstance(value, str) else "")])
        if isinstance(value, str) and key in _GROUPS:
            for k in _KEYS:
                if k.startswith(key + "."):
                    self._origin[k] = ("program", value)

    def _set(self, key: str, value: Value) -> None:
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
        other._origin = self._origin.copy()
        return other

    def describe(self, as_dict: bool = False) -> str | dict[str, dict[str, object]]:
        """Which numbers are used: for each key the value, the standard deviation, the unit, the citation
        and the source of the value (default, file with its line, environment variable, program). Text,
        or with `as_dict=True` a dictionary of key to a dictionary."""
        table: dict[str, dict[str, object]] = {}
        for key in _KEYS:
            measured = self.get(key)
            origin, set_name = self._origin[key]
            unit, citation = "", _NO_CITATION
            if set_name in _describe_data.SETS:
                unit, citation = _describe_data.SETS[set_name][key]
            else:
                unit = _describe_data.SETS[_DEFAULT_SET][key][0]
            entry: dict[str, object] = {
                "value": measured.value,
                "std_dev": measured.std_dev,
                "unit": unit,
                "citation": citation,
                "source": origin,
            }
            if set_name:
                entry["set"] = set_name
            table[key] = entry
        if as_dict:
            return table
        lines = []
        for key, e in table.items():
            lines.extend((
                f"{key} = {e['value']!r} (standard deviation {e['std_dev']!r}) {e['unit']}",
                f"  citation: {e['citation']}",
                f"  from: {e['source']}",
            ))
        return "\n".join(lines) + "\n"

    def __eq__(self, other: object) -> bool:
        return isinstance(other, Settings) and self.yaml() == other.yaml()

    __hash__: ClassVar[None] = None  # type: ignore[assignment]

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
    s._track_env_text(text, f"file {os.fspath(path)}")
    return s
