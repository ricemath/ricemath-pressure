"""Writes tests/fixtures/exact_numbers.tsv: reference bits of fractions (spec/exact.md).

Run: python3 -I tools/oracle/exact_numbers.py
Columns: id, numerator, denominator, the 16 hexadecimal digits of the f64 (made with fractions.Fraction).
The line `stefan_boltzmann_constant` is 2 pi^5 k^4 / (15 h^3 c^2) in mpmath with 60 digits, from the
exact values of spec/constants.tsv (numerator and denominator are `-`).
"""
import struct
from fractions import Fraction
from pathlib import Path

import mpmath

ROOT = Path(__file__).resolve().parent.parent.parent
TWO53 = 2**53
FRACTIONS = [
    ("1/3", 1, 3), ("2/3", 2, 3), ("-1/5", -1, 5), ("1/10", 1, 10), ("4/405", 4, 405),
    ("743/336", 743, 336), ("46/25515", 46, 25515), ("2^53/1", TWO53, 1),
    ("1/2^53", 1, TWO53), ("(2^53-1)/2^53", TWO53 - 1, TWO53),
    ("large1", 8106479329266893, 6004799503160661),
    ("large2", -9007199254740991, 7),
    ("large3", 1234567890123457, 9007199254740989),
    ("large4", 6369051672525773, 4503599627370497),
]


def bits(x: float) -> str:
    return struct.pack(">d", x).hex()


def constants() -> dict:
    out = {}
    for line in (ROOT / "spec/constants.tsv").read_text().splitlines()[1:]:
        cell = line.split("\t")
        out[cell[1]] = mpmath.mpf(cell[2])
    return out


def main() -> None:
    with mpmath.workdps(60):
        _write()


def _write() -> None:
    with mpmath.workdps(60):
        _write()


def _write() -> None:
    rows = [(i, str(p), str(q), bits(float(Fraction(p, q)))) for i, p, q in FRACTIONS]
    c = constants()
    k, h, sc = c["boltzmann_constant"], c["planck_constant"], c["speed_of_light"]
    sb = 2 * mpmath.pi**5 * k**4 / (15 * h**3 * sc**2)
    rows.append(("stefan_boltzmann_constant", "-", "-", bits(float(sb))))
    path = ROOT / "tests/fixtures/exact_numbers.tsv"
    path.write_text("id\tnumerator\tdenominator\tbits\n" + "".join("\t".join(r) + "\n" for r in rows))


if __name__ == "__main__":
    main()
