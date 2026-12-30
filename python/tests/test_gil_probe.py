"""The import of the package does not switch the GIL back on.

Run: python3 -I python/tests/test_gil_probe.py (pytest also runs the functions).
"""

import json
import subprocess
import sys
import sysconfig
from pathlib import Path

PROBE = Path(__file__).resolve().parent / "gil_probe.py"
ROOT = Path(__file__).resolve().parents[2]
LIBRARY = "libricemath_pressure_capi.so"


def compare(state: dict[str, bool], *, free_threaded: bool) -> list[str]:
    """Return the faults of a pair of GIL states."""
    out = []
    if state["before"] != state["after"]:
        out.append("the import changed the GIL state")
    if free_threaded and (state["before"] or state["after"]):
        out.append("a free-threaded Python has the GIL on")
    return out


def test_compare_wrong_pairs() -> None:
    """A changed pair, and a lock on a free-threaded Python, are faults."""
    assert compare({"before": False, "after": True}, free_threaded=False)
    assert compare({"before": True, "after": False}, free_threaded=False)
    assert compare({"before": True, "after": True}, free_threaded=True)
    assert compare({"before": True, "after": True}, free_threaded=False) == []
    assert compare({"before": False, "after": False}, free_threaded=True) == []


def test_gil_probe() -> None:
    """In a fresh process the import leaves the GIL as it was."""
    found = [ROOT / "target" / d / LIBRARY for d in ("release", "debug")]
    found.append(ROOT / "python/pyrmathpressure/_lib" / LIBRARY)
    if sys.platform == "linux" and not any(p.is_file() for p in found):
        print("skip: no C library built")
        return
    done = subprocess.run(  # noqa: S603
        [sys.executable, "-I", str(PROBE)], capture_output=True, text=True, check=True
    )
    free = bool(sysconfig.get_config_var("Py_GIL_DISABLED"))
    assert compare(json.loads(done.stdout), free_threaded=free) == []


if __name__ == "__main__":
    test_compare_wrong_pairs()
    test_gil_probe()
    print("gil probe: ok")
