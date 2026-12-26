"""pyrmathpressure: Python package for ricemath-pressure.

At import the package reads the file that `RICEMATH_CONFIG` names, then the variables
`RICEMATH_PRESSURE_*`. It never searches a folder for a file. Order: defaults, file, environment,
values that the program sets on `settings`, the argument `settings=` of one call (see `effective`).
"""

from __future__ import annotations

import os

from .errors import (ConfigError, RicemathError, SettingsError)
from .errors import *  # noqa: F401,F403  (the error classes of each kind)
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


__all__ = ["ConfigError", "Measured", "RicemathError", "Settings", "SettingsError", "effective",
           "load_env_file", "settings"]
