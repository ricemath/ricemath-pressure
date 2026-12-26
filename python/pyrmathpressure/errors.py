"""Errors of the package. Each is also a `ValueError`."""

from __future__ import annotations

# Status codes of the C library (capi/include/ricemath_pressure.h).
_KIND_BY_CODE = {
    1: "OutOfRange",
    2: "NotFinite",
    3: "BadSetting",
    10: "BadStdDev",
    11: "BadCorrelation",
    12: "Unavailable",
    13: "LengthMismatch",
    20: "UnknownKey",
    21: "UnknownSet",
    22: "BadNumber",
    23: "OutOfRange",
    24: "NegativeStdDev",
    25: "BadSyntax",
    26: "TooDeep",
    27: "DuplicateKey",
    28: "DuplicateSection",
    29: "NotSupported",
    100: "NullPointer",
    101: "Internal",
    102: "BufferTooSmall",
}


class RicemathError(ValueError):
    """Base class. Fields: kind, line, key, reason (and path when a file was read)."""

    def __init__(
        self,
        kind: str,
        line: int = 0,
        key: str = "",
        reason: str = "",
        path: str | None = None,
    ) -> None:
        self.kind = kind
        self.line = line
        self.key = key
        self.reason = reason
        self.path = path
        where = f"{path}: " if path else ""
        if line:
            where += f"line {line}: "
        text = f"{where}{kind}"
        if key:
            text += f" ({key})"
        if reason:
            text += f": {reason}"
        super().__init__(text)


class ConfigError(RicemathError):
    """Wrong config text (file, .env text or environment variable)."""


class SettingsError(RicemathError):
    """Wrong key or value in a call that sets or reads one setting."""


def _make(name: str) -> type:
    return type(
        name + "Error", (ConfigError,), {"__doc__": f"Config error kind {name}."}
    )


CONFIG_ERRORS = {
    name: _make(name)
    for name in (
        "UnknownKey",
        "UnknownSet",
        "BadNumber",
        "OutOfRange",
        "NegativeStdDev",
        "BadSyntax",
        "TooDeep",
        "DuplicateKey",
        "DuplicateSection",
        "NotSupported",
    )
}
globals().update({cls.__name__: cls for cls in CONFIG_ERRORS.values()})


def from_status(
    code: int,
    line: int,
    key: str,
    reason: str,
    *,
    config: bool,
    path: str | None = None,
) -> RicemathError:
    """Build the error for a non-zero status of the C library."""
    kind = _KIND_BY_CODE.get(code, f"Status{code}")
    if 20 <= code <= 29 or (config and kind in CONFIG_ERRORS):
        return CONFIG_ERRORS.get(kind, ConfigError)(kind, line, key, reason, path)
    if config:
        return ConfigError(kind, line, key, reason, path)
    return SettingsError(kind, line, key, reason, path)


class CallError(RicemathError):
    """A formula call failed: wrong input (kind OutOfRange, NotFinite), a wrong standard deviation or
    correlation, or no uncertain form. Field `key` names the argument."""


def call_error(code: int, key: str, reason: str) -> CallError:
    """Build the error for a non-zero status of a formula call."""
    return CallError(_KIND_BY_CODE.get(code, f"Status{code}"), 0, key, reason)
