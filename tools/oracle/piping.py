"""Writes tests/data/piping.tsv: reference values and gradients for src/piping.rs (mpmath, 50 digits).

Run: python3 -I tools/oracle/piping.py
Written from the equations of the task text (hoop stress of Lame at the bore, stress state of axial,
bending and torsion stress, statics of a beam), not from the Rust code. Each pipe thickness is solved
from the stress equation and checked against it. Columns: function, case id, option (-), inputs (;),
output name, value, gradient (;). The derivatives are numerical derivatives at 50 digits (mpmath.diff).
"""
import operator
import sys
from pathlib import Path

import mpmath
from mpmath import mpf

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cylinder as _shared  # sets mp.dps = 50

_add = _shared._add
TOL = mpf(10) ** -40


def thick(p, d, s):
    """Wall from the Lame hoop stress at the bore: p (b^2 + a^2) / (b^2 - a^2) = s, b = d / 2."""
    b = d / 2
    a = b * mpmath.sqrt((s - p) / (s + p))
    if p > 0:
        assert abs(p * (b**2 + a**2) / (b**2 - a**2) - s) <= TOL * s
    return b - a


def pressure(t, d, s):
    b = d / 2
    a = b - t
    return s * (b**2 - a**2) / (b**2 + a**2)


def bend(mi, mo, ii, io, z):
    return mpmath.sqrt((ii * mi) ** 2 + (io * mo) ** 2) / z


def comb(sa, sb, st):
    return mpmath.sqrt((abs(sa) + sb) ** 2 + 4 * st**2)


def sustained(p, d, t, fa, mi, mo, mt, ii, io, area, z):
    di = d - 2 * t
    sa = (fa + p * mpmath.pi * di**2 / 4) / area
    return comb(sa, bend(mi, mo, ii, io, z), mt / (2 * z))


def moments(q, l, r, h, a):
    d = 1 + 4 * h / (3 * l)
    w = r**2 - h**2
    m2 = q * l / 4 * ((1 + 2 * w / l**2) / d - 4 * a / l)
    m1 = -q * a * (1 - (1 - a / l + w / (2 * a * l)) / d)
    return [m2, m1]


def beam(q, l, a):
    """Two overhangs, even load 2 q / l over the length l, supports at a and l - a (statics)."""
    w = 2 * q / l
    return [q * (l / 2 - a) - w * (l / 2) ** 2 / 2, -w * a**2 / 2]


def rows():
    out = []
    for tag, p in (("pipe", 5e6), ("small", 1e3), ("high", 100e6)):
        x = (p, 0.2191, 138e6)
        _add(out, "pipe_pressure_thickness", tag, "-", x, ["t"], thick)
        _add(out, "pipe_pressure_thickness_simple", tag, "-", x, ["t"], lambda p, d, s: p * d / (2 * s))
    for tag, t in (("t8", 8e-3), ("thin", 1e-5), ("thick", 0.09)):
        _add(out, "pipe_pressure_from_thickness", tag, "-", (t, 0.2191, 138e6), ["p"], pressure)
    _add(out, "pipe_thickness_with_allowances", "a", "-", (3.9e-3, 1.5e-3), ["t"], operator.add)
    _add(out, "pipe_order_thickness", "a", "-", (5e-3, 0.125), ["t"], lambda t, k: t / (1 - k))
    for tag, x in (("a", (3000.0, 4000.0, 1.0, 1.0, 1e-4)), ("b", (-2500.0, 1800.0, 1.9, 1.3, 2.2e-4))):
        _add(out, "pipe_bending_stress", tag, "-", x, ["s"], bend)
    _add(out, "pipe_torsion_stress", "a", "-", (2000.0, 1e-4), ["s"], lambda m, z: m / (2 * z))
    for tag, x in (("neg", (-1e7, 2e7, 2e7)), ("pos", (3e7, 1e7, -4e6))):
        _add(out, "pipe_displacement_stress", tag, "-", x, ["s"], comb)
    for tag, x in (("a", (5e6, 0.2191, 8e-3, 1e4, 3e3, 2e3, 1500.0, 1.9, 1.3, 5.2e-3, 2.4e-4)),
                   ("b", (0.0, 0.2, 0.01, -1e5, 800.0, 3e3, -2e3, 1.0, 1.0, 5.9e-3, 2.1e-4))):
        _add(out, "pipe_sustained_stress", tag, "-", x, ["s"], sustained)
    _add(out, "pipe_sustained_check", "a", "-", (90e6, 120e6), ["ratio", "margin"],
         lambda sl, sh: [sl / sh, sh - sl])
    for tag, x in (("task", (1e5, 10.0, 1.0, 0.5, 1.0)), ("b", (2.5e5, 12.0, 0.9, 0.3, 2.0))):
        _add(out, "saddle_bending_moments", tag, "-", x, ["midspan", "saddle"], moments)
    for tag, x in (("a", (137890.625, 1.0, 0.01, 1.0)), ("b", (-12109.375, 0.9, 0.006, 1.4))):
        _add(out, "saddle_longitudinal_stress", tag, "-", x, ["s"],
             lambda m, r, t, k: m / (k * mpmath.pi * r**2 * t))
    _add(out, "saddle_shear_stress", "a", "-", (5e4, 1.0, 0.01), ["s"], lambda v, r, t: v / (mpmath.pi * r * t))
    # The planner numbers and the limit of a beam with two overhangs.
    assert abs(thick(mpf(5e6), mpf(0.2191), mpf(138e6)) - mpf("3.89983402791e-3")) < mpf("1e-14")
    assert abs(moments(mpf(100000), mpf(10), mpf(1), mpf("0.5"), mpf(1))[0] - mpf("137890.625")) < mpf("1e-9")
    assert abs(moments(mpf(100000), mpf(10), mpf(1), mpf("0.5"), mpf(1))[1] - mpf("-12109.375")) < mpf("1e-9")
    b = beam(mpf(1e5), mpf(10), mpf(1))
    m = moments(mpf(1e5), mpf(10), mpf(0), mpf(0), mpf(1))
    assert all(abs(x - y) < mpf("1e-9") for x, y in zip(b, m))
    return out


def main():
    _shared.write("piping", rows())


if __name__ == "__main__":
    main()
