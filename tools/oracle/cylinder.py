"""Writes tests/data/cylinder.tsv: reference values and gradients for src/cylinder.rs (mpmath, 50 digits).

Run: python3 -I tools/oracle/cylinder.py
Written from the equations of the Lame solution (equilibrium and compatibility of a thick ring), not from
the Rust code. Columns: function, case id, option (shape or end condition, or -), inputs (;), output name,
value, gradient (;). The inputs are the f64 values that the Rust test reads. The derivatives are
numerical derivatives of the equations at 50 digits (mpmath.diff), so they share no formula with the crate.
"""
from pathlib import Path

import mpmath
from mpmath import mp, mpf

mp.prec = 169
ROOT = Path(__file__).resolve().parent.parent.parent


def lame(m, pi, po, a, b, r):
    """Radial and hoop stress of a thick cylinder (m = 2) or sphere (m = 3)."""
    d = b**m - a**m
    n0 = pi * a**m - po * b**m
    k = (pi - po) * a**m * b**m / r**m
    c = 1 if m == 2 else mpf(1) / 2
    return (n0 - k) / d, (n0 + c * k) / d


def axial(ends, pi, po, a, b, nu):
    if ends == "open":
        return mpf(0)
    if ends == "closed":
        return (pi * a**2 - po * b**2) / (b**2 - a**2)
    sr, st = lame(2, pi, po, a, b, (a + b) / 2)
    return nu * (sr + st)


def membrane(shape, ends, p, r, t):
    if shape == "sphere":
        return [p * r / (2 * t), p * r / (2 * t), -p / 2]
    return [p * r / t, p * r / (2 * t) if ends == "closed" else mpf(0), -p / 2]


def displacement(ends, pi, po, a, b, r, e, nu):
    sr, st = lame(2, pi, po, a, b, r)
    sz = axial(ends, pi, po, a, b, nu)
    return r * (st - nu * (sr + sz)) / e


def bore(ends, pi, po, a, b, nu, sy):
    sr, st = lame(2, pi, po, a, b, a)
    sz = axial(ends, pi, po, a, b, nu)
    vm = mpmath.sqrt(((sr - st) ** 2 + (st - sz) ** 2 + (sz - sr) ** 2) / 2)
    tr = max(sr, st, sz) - min(sr, st, sz)
    return [sr, st, sz, vm, tr, sy / vm]


def fit_pressure(delta, ri, rc, ro, ei, nui, eo, nuo):
    """Contact pressure p from the compatibility u_outer(rc) - u_inner(rc) = delta (open ends)."""
    u_in = displacement("open", mpf(0), mpf(1), ri, rc, rc, ei, nui)  # inner part, unit outer pressure
    u_out = displacement("open", mpf(1), mpf(0), rc, ro, rc, eo, nuo)  # outer part, unit inner pressure
    return delta / (u_out - u_in)


def compound(delta, pi, po, ri, rc, ro, ei, nui, eo, nuo, r):
    pc = fit_pressure(delta, ri, rc, ro, ei, nui, eo, nuo)
    whole = lame(2, pi, po, ri, ro, r)
    fit = lame(2, mpf(0), pc, ri, rc, r) if r <= rc else lame(2, pc, mpf(0), rc, ro, r)
    return [whole[0] + fit[0], whole[1] + fit[1]]


def thickness(shape, p, r, s, eff):
    return p * r / (eff * s) if shape == "cylinder" else p * r / (2 * eff * s)


def _num(v):
    return str(mpmath.nstr(v, 40))


def _as_list(v):
    return v if isinstance(v, list) else [v]


def _grad(f, xs, k):
    """Partial derivatives of output k of f at xs (mpmath.diff, 50 digits)."""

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


def _rows_walls(out):
    walls = [("a", (50e6, 0.0, 0.05, 0.1)), ("b", (30e6, 10e6, 0.05, 0.1)), ("c", (-20e6, 5e6, 0.2, 0.25)),
             ("thin", (1e6, 0.0, 0.5, 0.5005))]
    for tag, (pi, po, a, b) in walls:
        for rr in (a, (a + b) / 2, b):
            c = f"{tag}-{rr:.6g}"
            _add(out, "lame_radial_stress", c, "-", (pi, po, a, b, rr), ["radial"], lambda *y: lame(2, *y)[0])
            _add(out, "lame_hoop_stress", c, "-", (pi, po, a, b, rr), ["hoop"], lambda *y: lame(2, *y)[1])
            _add(out, "thick_sphere_stresses", c, "-", (pi, po, a, b, rr), ["radial", "hoop"],
                 lambda *y: list(lame(3, *y)))
    for ends in ("open", "closed", "plane_strain"):
        for tag, (pi, po, a, b) in walls:
            _add(out, "thick_cylinder_axial_stress", tag, ends, (pi, po, a, b, 0.3), ["axial"],
                 lambda *y, e=ends: axial(e, *y))
            _add(out, "lame_radial_displacement", tag, ends, (pi, po, a, b, (a + b) / 2, 200e9, 0.3), ["u"],
                 lambda *y, e=ends: displacement(e, *y))
            _add(out, "thick_cylinder_bore_check", tag, ends, (pi, po, a, b, 0.3, 400e6),
                 ["radial", "hoop", "axial", "von_mises", "tresca", "safety_factor"],
                 lambda *y, e=ends: bore(e, *y))


def _rows_thin(out):
    for shape in ("cylinder", "sphere"):
        for ends in ("open", "closed"):
            _add(out, "thin_wall_membrane_stresses", "m", f"{shape}:{ends}", (2e6, 0.4, 0.008),
                 ["hoop", "axial", "radial"], lambda *y, s=shape, e=ends: membrane(s, e, *y))
        _add(out, "thin_wall_required_thickness", "t", shape, (2e6, 0.4, 138e6, 0.85), ["t"],
             lambda *y, s=shape: thickness(s, *y))


def _rows_compound(out):
    fits = [("steel", (5e-5, 0.02, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3)),
            ("mixed", (8e-5, 0.03, 0.06, 0.12, 200e9, 0.29, 70e9, 0.33))]
    for tag, v in fits:
        _add(out, "compound_cylinder_interface_pressure", tag, "-", v, ["pc"], fit_pressure)
    delta, ri, rc, ro, e, nu = 5e-5, 0.02, 0.05, 0.1, 200e9, 0.3
    for rr in (0.03, 0.0499, 0.0501, 0.08):
        _add(out, "compound_cylinder_stresses", f"loaded-{rr}", "-",
             (delta, 30e6, 2e6, ri, rc, ro, e, nu, e, nu, rr), ["radial", "hoop"], compound)
    _add(out, "compound_cylinder_stresses", "mixed-fit", "-",
         (8e-5, 0.0, 0.0, 0.03, 0.06, 0.12, 200e9, 0.29, 70e9, 0.33, 0.09), ["radial", "hoop"], compound)


def rows():
    out = []
    _rows_walls(out)
    _rows_thin(out)
    _rows_compound(out)
    return out


def write(name, table):
    """Write tests/data/<name>.tsv from the rows."""
    lines = ["function\tcase\toption\tinputs\toutput\tvalue\tgradient"] + table
    (ROOT / f"tests/data/{name}.tsv").write_text("\n".join(lines) + "\n")


def main():
    write("cylinder", rows())


if __name__ == "__main__":
    main()
