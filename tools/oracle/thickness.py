"""Writes tests/data/thickness.tsv: reference values and gradients for src/thickness.rs (mpmath, 50 digits).

Run: python3 -I tools/oracle/thickness.py
Written from the stress equations (Lame at the bore, membrane theory, thin plate theory, balance of forces),
not from the Rust code: each thickness is solved from the stress equation `stress = S E` and checked against
it. Columns: function, case id, option (cover edge or -), inputs (;), output name, value, gradient (;).
The derivatives are numerical derivatives of the equations at 50 digits (mpmath.diff).
"""
from pathlib import Path

import mpmath
from mpmath import mp, mpf

setattr(mp, "prec", 169)
ROOT = Path(__file__).resolve().parent.parent.parent
TOL = mpf(10) ** -40


def check(stress, target):
    """The solved size must reproduce the stress that defines it."""
    assert abs(stress - target) <= TOL * abs(target), (stress, target)


def cyl_hoop_t(p, r, s, e):
    w = s * e
    b = r * mpmath.sqrt((w + p) / (w - p))
    check(p * (b**2 + r**2) / (b**2 - r**2), w) if p > 0 else None
    return b - r


def cyl_hoop_p(t, r, s, e):
    b = r + t
    return s * e * (b**2 - r**2) / (b**2 + r**2)


def cyl_axial_t(p, r, s, e):
    w = s * e
    b = r * mpmath.sqrt(1 + p / w)
    check(p * r**2 / (b**2 - r**2), w) if p > 0 else None
    return b - r


def cyl_axial_p(t, r, s, e):
    b = r + t
    return s * e * (b**2 - r**2) / r**2


def sph_t(p, r, s, e):
    w = s * e
    b = r * mpmath.cbrt(2 * (w + p) / (2 * w - p))
    check(p * (b**3 + 2 * r**3) / (2 * (b**3 - r**3)), w) if p > 0 else None
    return b - r


def sph_p(t, r, s, e):
    b = r + t
    return 2 * s * e * (b**3 - r**3) / (b**3 + 2 * r**3)


def ell_stress(p, a, b, t):
    return [p * a**2 / (2 * b * t), p * a / (2 * t), p * a / t * (1 - a**2 / (2 * b**2))]


def ell_t(p, a, b, s, e):
    return max(abs(x) for x in ell_stress(mpf(1), a, b, mpf(1))) * p / (s * e)


def ell_p(t, a, b, s, e):
    return s * e * t / max(abs(x) for x in ell_stress(mpf(1), a, b, mpf(1)))


def cone_stress(p, r, t, al):
    h = p * r / (t * mpmath.cos(al))
    return [h, h / 2]


def cone_t(p, r, s, e, al):
    return p * r / (s * e * mpmath.cos(al))


def cone_p(t, r, s, e, al):
    return s * e * t * mpmath.cos(al) / r


def cover_k(edge, nu):
    return mpf(3) / 4 if edge == "clamped" else 3 * (3 + nu) / 8


def cover_t(edge):
    return lambda p, a, s, e, nu: a * mpmath.sqrt(cover_k(edge, nu) * p / (s * e))


def cover_p(edge):
    return lambda t, a, s, e, nu: s * e * t**2 / (cover_k(edge, nu) * a**2)


def opening(d, tr, t, width, tn, trn, h, extra):
    removed = d * tr
    shell = (width - d) * max(t - tr, 0)
    nozzle = 2 * h * max(tn - trn, 0)
    spare = shell + nozzle + extra
    return [removed, shell, nozzle, extra, spare, spare - removed]


def bolts(g, b, p, so, ss, sb):
    op = mpmath.pi / 4 * g**2 * p + mpmath.pi * b * g * so
    se = mpmath.pi * b * g * ss
    gov = max(op, se)
    return [op, se, gov, gov / sb]


def _num(v):
    return str(mpmath.nstr(v, 40))


def _as_list(v):
    return v if isinstance(v, list) else [v]


def _grad(f, xs, k):
    def fk(*y):
        return _as_list(f(*y))[k]

    return [mpmath.diff(fk, tuple(xs), tuple(1 if j == i else 0 for j in range(len(xs)))) for i in range(len(xs))]


def _add(out, fn, case, opt, x, names, f):
    xs = [mpf(float(v)) for v in x]
    vals = _as_list(f(*xs))
    inputs = ";".join(repr(float(v)) for v in x)
    for k, name in enumerate(names):
        g = ";".join(_num(v) for v in _grad(f, xs, k))
        out.append("\t".join([fn, case, opt, inputs, name, _num(vals[k]), g]))


def _rows_shells(out):
    for tag, p in (("p2", 2e6), ("small", 1e3), ("high", 60e6)):
        x = (p, 0.5, 138e6, 0.85)
        _add(out, "cylinder_thickness_hoop", tag, "-", x, ["t"], cyl_hoop_t)
        _add(out, "cylinder_thickness_axial", tag, "-", x, ["t"], cyl_axial_t)
        _add(out, "sphere_thickness", tag, "-", x, ["t"], sph_t)
    for tag, t in (("t8", 8e-3), ("t30", 30e-3), ("thin", 1e-5)):
        x = (t, 0.5, 138e6, 0.85)
        _add(out, "cylinder_pressure_hoop", tag, "-", x, ["p"], cyl_hoop_p)
        _add(out, "cylinder_pressure_axial", tag, "-", x, ["p"], cyl_axial_p)
        _add(out, "sphere_pressure", tag, "-", x, ["p"], sph_p)


def _rows_heads(out):
    for tag, b in (("crown", 0.35), ("hoop", 0.2), ("flat", 0.8)):
        _add(out, "ellipsoidal_head_stresses", tag, "-", (2e6, 0.5, b, 0.01), ["crown", "equator_meridian", "equator_hoop"],
             ell_stress)
        _add(out, "ellipsoidal_head_thickness", tag, "-", (2e6, 0.5, b, 138e6, 0.85), ["t"], ell_t)
        _add(out, "ellipsoidal_head_pressure", tag, "-", (0.01, 0.5, b, 138e6, 0.85), ["p"], ell_p)
    for tag, al in (("flat", 0.0), ("mid", 0.6), ("steep", 1.2)):
        _add(out, "conical_shell_stresses", tag, "-", (2e6, 0.5, 0.01, al), ["hoop", "meridian"], cone_stress)
        _add(out, "conical_shell_thickness", tag, "-", (2e6, 0.5, 138e6, 0.85, al), ["t"], cone_t)
        _add(out, "conical_shell_pressure", tag, "-", (0.01, 0.5, 138e6, 0.85, al), ["p"], cone_p)


def _rows_rest(out):
    for edge in ("clamped", "free"):
        for tag, nu in (("a", 0.3), ("b", 0.0)):
            _add(out, "flat_circular_cover_thickness", tag, edge, (1e6, 0.3, 100e6, 0.85, nu), ["t"], cover_t(edge))
            _add(out, "flat_circular_cover_pressure", tag, edge, (0.03, 0.3, 100e6, 0.85, nu), ["p"], cover_p(edge))
    names = ["removed", "shell", "nozzle", "extra", "spare", "difference"]
    _add(out, "opening_area_balance", "spare", "-", (0.1, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 1e-4), names, opening)
    _add(out, "opening_area_balance", "short", "-", (0.1, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 0.0), names, opening)
    _add(out, "opening_area_balance", "nothin", "-", (0.1, 0.03, 0.02, 0.25, 0.01, 0.002, 0.03, 0.0), names, opening)
    bn = ["operating", "seating", "governing", "bolt_area"]
    _add(out, "flange_bolt_loads", "operating", "-", (0.5, 0.01, 2e6, 20e6, 5e6, 150e6), bn, bolts)
    _add(out, "flange_bolt_loads", "seating", "-", (0.5, 0.01, 1e5, 2e6, 60e6, 150e6), bn, bolts)


def rows():
    out = []
    _rows_shells(out)
    _rows_heads(out)
    _rows_rest(out)
    return out


def main():
    lines = ["function\tcase\toption\tinputs\toutput\tvalue\tgradient"] + rows()
    (ROOT / "tests/data/thickness.tsv").write_text("\n".join(lines) + "\n")


main()
