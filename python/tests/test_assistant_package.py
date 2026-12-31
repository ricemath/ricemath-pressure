"""The package `pyrmathpressure` holds assistant.json, equal to docs/assistant/functions.json.

Run: PYTHONPATH=python python3 -I python/tests/test_assistant_package.py
It is also a pytest-style function `test_assistant_package` (pytest is not needed).
"""

import importlib.resources
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_assistant_package() -> None:
    """The file opens through importlib.resources and has the same bytes as the source."""
    text = importlib.resources.files("pyrmathpressure").joinpath("assistant.json").read_bytes()
    assert text == (ROOT / "docs/assistant/functions.json").read_bytes()
    assert json.loads(text)["library"] == "ricemath-pressure"


if __name__ == "__main__":
    test_assistant_package()
    print("assistant package: good")
