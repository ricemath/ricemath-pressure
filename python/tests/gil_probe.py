"""Print the state of the GIL before and after the import of the package, as JSON.

Run it in a fresh process: python3 -I python/tests/gil_probe.py
"""

import json
import sys
from pathlib import Path


def gil_state() -> bool:
    """Return True when the interpreter lock is on."""
    check = getattr(sys, "_is_gil_enabled", None)
    return True if check is None else bool(check())


def main() -> None:
    """Read the state, import the package, read the state again."""
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    before = gil_state()
    import pyrmathpressure  # noqa: F401, PLC0415

    print(json.dumps({"before": before, "after": gil_state()}))


if __name__ == "__main__":
    main()
