"""pyrmathpressure: Python package for ricemath-pressure.

At import the package reads the file that `RICEMATH_CONFIG` names, then the variables
`RICEMATH_PRESSURE_*`. It never searches a folder for a file. Order: defaults, file, environment,
values that the program sets on `settings`, the argument `settings=` of one call (see `effective`).
"""

from __future__ import annotations

import os

from . import _batch, _functions
from ._batch import *
from ._call import Uncertain, Warning
from ._functions import *
from .errors import CallError, ConfigError, RicemathError, SettingsError
from .settings import Measured, Settings, load_env_file

__version__ = "0.1.0"


def _initial() -> Settings:
    s = Settings()
    path = os.environ.get("RICEMATH_CONFIG")
    if path:
        s.apply_file(path)
    s.apply_env()
    return s


settings: Settings = _initial()


def effective(settings: Settings | None = None) -> Settings:
    """The `Settings` for one call: the argument `settings=` when given, else the module object."""
    return globals()["settings"] if settings is None else settings


def describe(settings: Settings | None = None, as_dict: bool = False) -> str | dict[str, dict[str, object]]:
    """`Settings.describe` of the `Settings` for one call (see `effective`)."""
    return effective(settings).describe(as_dict=as_dict)


__all__ = [
    "CallError",
    "ConfigError",
    "Measured",
    "RicemathError",
    "Settings",
    "SettingsError",
    "Uncertain",
    "Warning",
    "describe",
    "effective",
    "load_env_file",
    "settings",
]
__all__ += _functions.__all__
__all__ += _batch.__all__
