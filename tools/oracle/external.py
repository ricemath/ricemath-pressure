"""Writes tests/data/external.tsv: reference values and gradients for src/external.rs and src/limit.rs
(mpmath, 50 digits).

Run: python3 -I tools/oracle/external.py
Written from the equations of the task (formula [A] and [9] of report 385, the Lame solution with a
yield criterion, the steady thermal stress) and not from the Rust code. Each case is checked against
the equations that define it (equilibrium, zero stress at the free face, zero force over the wall).
Columns: function, case id, option, inputs (;), output name, value, gradient (;). The derivatives are
numerical derivatives of the equations at 50 digits (mpmath.diff).
"""
import sys
from pathlib import Path

import mpmath
from mpmath import mp, mpf

mp.dps = 50
sys.path.insert(0, str(Path(__file__).resolve().parent))
import cylinder as _shared  # noqa: E402

_add = _shared._add
TOL = mpf(10) ** -40


def long_p(e, nu, t, d):
    return 2 * e / (1 - nu**2) * (t / d) ** 3


def fin_p(e, nu, t, d, length):
    x = t / d
    return mpf("2.42") * e * x ** mpf("2.5") / ((1 - nu**2) ** mpf("0.75") * (length / d - mpf("0.45") * mpmath.sqrt(x)))


def collapse_p(e, nu, t, d, length):
    return max(long_p(e, nu, t, d), fin_p(e, nu, t, d, length))


def strain(nu, d, t, length):
    return collapse_p(1, nu, t, d, length) * d / (2 * t)


def k_of(opt):
    return mpf(1) / 2 if opt == "tresca" else 1 / mpmath.sqrt(3)


def af_p(opt):
    def f(ri, ro, c, sy):
        return k_of(opt) * sy * (1 - c**2 / ro**2 + 2 * mpmath.log(c / ri))
    return f


def full_p(opt):
    def f(ri, ro, sy):
        return 2 * k_of(opt) * sy * mpmath.log(ro / ri)
    return f


def residual(opt):
    def f(ri, ro, c, sy, r):
        y = 2 * k_of(opt) * sy
        p = af_p(opt)(ri, ro, c, sy)
        q = y * (ro**2 - c**2) / (2 * ro**2)
        assert abs(p - q - y * mpmath.log(c / ri)) <= TOL * abs(p)
        if r <= c:
            sr = -p + y * mpmath.log(r / ri)
            st = sr + y
        else:
            a = q * c**2 / (ro**2 - c**2)
            sr = a * (1 - ro**2 / r**2)
            st = a * (1 + ro**2 / r**2)
        a = p * ri**2 / (ro**2 - ri**2)
        return [sr - a * (1 - ro**2 / r**2), st - a * (1 + ro**2 / r**2)]
    return f


def thermal(e, alpha, nu, ri, ro, dt, r):
    big = mpmath.log(ro / ri)
    k = e * alpha * dt / (2 * (1 - nu) * big)
    m = ri**2 / (ro**2 - ri**2)
    lr = mpmath.log(ro / r)
    sr = k * (-lr - m * (1 - ro**2 / r**2) * big)
    st = k * (1 - lr - m * (1 + ro**2 / r**2) * big)
    sz = k * (1 - 2 * lr - 2 * m * big)
    assert abs(st + sr - sz) <= TOL * (abs(sz) + abs(k))
    return [sr, st, sz]


def check_data():
    # the checks of the task text, at 50 digits
    assert abs(long_p(200e9, mpf("0.3"), mpf("0.01"), 1) - mpf("439560.43956")) < mpf("1e-4")
    assert abs(fin_p(200e9, mpf("0.3"), mpf("0.01"), 1, 1) - mpf("5439524.60811")) < mpf("1e-3")
    ri, ro, sy = mpf(1), mpf(2), mpf(1)
    assert abs(af_p("mises")(ri, ro, ri, sy) - mpf("0.433012701892")) < mpf("1e-11")
    assert abs(af_p("mises")(ri, ro, ro, sy) - full_p("mises")(ri, ro, sy)) < TOL
    for opt in ("tresca", "mises"):
        res = residual(opt)
        for c in (mpf("1.3"), mpf("1.7")):
            force = mpmath.quad(lambda r: res(ri, ro, c, sy, r)[1], [ri, c, ro])
            assert abs(force) < mpf("1e-30"), force
            assert abs(res(ri, ro, c, sy, ri)[0]) < TOL and abs(res(ri, ro, c, sy, ro)[0]) < TOL
    s = thermal(mpf(200e9), mpf("12e-6"), mpf("0.3"), mpf("0.1"), mpf("0.2"), mpf(50), mpf("0.15"))
    force = mpmath.quad(lambda r: thermal(mpf(200e9), mpf("12e-6"), mpf("0.3"), mpf("0.1"), mpf("0.2"), mpf(50), r)[2] * r,
                        [mpf("0.1"), mpf("0.2")])
    assert abs(force) < mpf("1e-20") * 200e9, force


def rows():
    check_data()
    out = []
    shells = [("a", (200e9, 0.3, 0.01, 1.0)), ("thin", (70e9, 0.33, 0.002, 0.5)), ("thick", (200e9, 0.3, 0.05, 0.5))]
    for tag, s in shells:
        _add(out, "external_collapse_long", tag, "-", s, ["p"], long_p)
        for ln in (1.0, 3.0, 20.0):
            _add(out, "external_collapse_finite", f"{tag}-{ln}", "-", s + (ln * s[3],), ["p"], fin_p)
    for tag, nu, d, t, ln in (("short", 0.3, 1.0, 0.01, 1.0), ("long", 0.3, 1.0, 0.01, 40.0), ("mid", 0.33, 0.5, 0.002, 2.0)):
        _add(out, "external_strain_factor", tag, "-", (nu, d, t, ln), ["strain"], strain)
    for opt in ("tresca", "mises"):
        for tag, c in (("bore", 1.0), ("mid", 1.4), ("full", 2.0)):
            _add(out, "autofrettage_pressure", tag, opt, (1.0, 2.0, c, 300e6), ["p"], af_p(opt))
        _add(out, "full_yield_pressure", "a", opt, (0.1, 0.25, 250e6), ["p"], full_p(opt))
        for tag, r in (("bore", 1.0), ("plastic", 1.2), ("elastic", 1.8), ("outer", 2.0)):
            _add(out, "autofrettage_residual_stresses", tag, opt, (1.0, 2.0, 1.5, 300e6, r), ["radial", "hoop"], residual(opt))
    for tag, r in (("bore", 0.1), ("mid", 0.15), ("outer", 0.2)):
        _add(out, "thick_cylinder_thermal_stress", tag, "-", (200e9, 12e-6, 0.3, 0.1, 0.2, 50.0, r),
             ["radial", "hoop", "axial"], thermal)
    return out


def main():
    _shared.write("external", rows())


if __name__ == "__main__":
    main()
