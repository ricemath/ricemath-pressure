"""Wrappers of every formula. Written by tools/gen_python_functions.py from the C header: do not edit."""

from __future__ import annotations

import enum
from typing import NamedTuple

from . import _call
from ._call import Record, Uncertain, enum_value
from .settings import Measured, Settings

Number = float | Measured | Uncertain


class WarningKind(enum.IntEnum):
    """Enum of the C library: WarningKind."""

    NONE = 0  # noqa
    NEAR_LIMIT = 1  # noqa
    OUTSIDE_CALIBRATION = 2  # noqa

class Shape(enum.IntEnum):
    """Enum of the C library: Shape."""

    CYLINDER = 0  # noqa
    SPHERE = 1  # noqa

class Ends(enum.IntEnum):
    """Enum of the C library: Ends."""

    OPEN = 0  # noqa
    CLOSED = 1  # noqa
    PLANE_STRAIN = 2  # noqa

class CoverEdge(enum.IntEnum):
    """Enum of the C library: CoverEdge."""

    CLAMPED = 0  # noqa
    FREE_TURNING = 1  # noqa

class CollapseFormula(enum.IntEnum):
    """Enum of the C library: CollapseFormula."""

    LONG_TUBE = 0  # noqa
    FINITE_LENGTH = 1  # noqa

class Criterion(enum.IntEnum):
    """Enum of the C library: Criterion."""

    TRESCA = 0  # noqa
    VON_MISES_CLOSED_ENDS = 1  # noqa

class LengthLimitKind(enum.IntEnum):
    """Enum of the C library: LengthLimitKind."""

    ANY = 0  # noqa
    LIMITED = 1  # noqa


class Membrane(NamedTuple):
    """Result with several outputs: membrane."""

    hoop: float  # noqa
    axial: float  # noqa
    radial: float  # noqa


class MembraneUncertain(NamedTuple):
    """Uncertain form of `Membrane`: each output is an `Uncertain`."""

    hoop: Uncertain  # noqa
    axial: Uncertain  # noqa
    radial: Uncertain  # noqa


_REC_MEMBRANE = Record(Membrane, MembraneUncertain, (("hoop", "d", None), ("axial", "d", None), ("radial", "d", None),), ('hoop', 'axial', 'radial',))


class ThickSphere(NamedTuple):
    """Result with several outputs: thick_sphere."""

    radial: float  # noqa
    hoop: float  # noqa


class ThickSphereUncertain(NamedTuple):
    """Uncertain form of `ThickSphere`: each output is an `Uncertain`."""

    radial: Uncertain  # noqa
    hoop: Uncertain  # noqa


_REC_THICK_SPHERE = Record(ThickSphere, ThickSphereUncertain, (("radial", "d", None), ("hoop", "d", None),), ('radial', 'hoop',))


class BoreCheck(NamedTuple):
    """Result with several outputs: bore_check."""

    radial: float  # noqa
    hoop: float  # noqa
    axial: float  # noqa
    von_mises: float  # noqa
    tresca: float  # noqa
    safety_factor: float  # noqa


class BoreCheckUncertain(NamedTuple):
    """Uncertain form of `BoreCheck`: each output is an `Uncertain`."""

    radial: Uncertain  # noqa
    hoop: Uncertain  # noqa
    axial: Uncertain  # noqa
    von_mises: Uncertain  # noqa
    tresca: Uncertain  # noqa
    safety_factor: Uncertain  # noqa


_REC_BORE_CHECK = Record(BoreCheck, BoreCheckUncertain, (("radial", "d", None), ("hoop", "d", None), ("axial", "d", None), ("von_mises", "d", None), ("tresca", "d", None), ("safety_factor", "d", None),), ('radial', 'hoop', 'axial', 'von_mises', 'tresca', 'safety_factor',))


class CompoundStresses(NamedTuple):
    """Result with several outputs: compound_stresses."""

    radial: float  # noqa
    hoop: float  # noqa


class CompoundStressesUncertain(NamedTuple):
    """Uncertain form of `CompoundStresses`: each output is an `Uncertain`."""

    radial: Uncertain  # noqa
    hoop: Uncertain  # noqa


_REC_COMPOUND_STRESSES = Record(CompoundStresses, CompoundStressesUncertain, (("radial", "d", None), ("hoop", "d", None),), ('radial', 'hoop',))


class HeadStresses(NamedTuple):
    """Result with several outputs: head_stresses."""

    crown: float  # noqa
    equator_meridian: float  # noqa
    equator_hoop: float  # noqa


class HeadStressesUncertain(NamedTuple):
    """Uncertain form of `HeadStresses`: each output is an `Uncertain`."""

    crown: Uncertain  # noqa
    equator_meridian: Uncertain  # noqa
    equator_hoop: Uncertain  # noqa


_REC_HEAD_STRESSES = Record(HeadStresses, HeadStressesUncertain, (("crown", "d", None), ("equator_meridian", "d", None), ("equator_hoop", "d", None),), ('crown', 'equator_meridian', 'equator_hoop',))


class ConeStresses(NamedTuple):
    """Result with several outputs: cone_stresses."""

    hoop: float  # noqa
    meridian: float  # noqa


class ConeStressesUncertain(NamedTuple):
    """Uncertain form of `ConeStresses`: each output is an `Uncertain`."""

    hoop: Uncertain  # noqa
    meridian: Uncertain  # noqa


_REC_CONE_STRESSES = Record(ConeStresses, ConeStressesUncertain, (("hoop", "d", None), ("meridian", "d", None),), ('hoop', 'meridian',))


class OpeningBalance(NamedTuple):
    """Result with several outputs: opening_balance."""

    removed: float  # noqa
    shell: float  # noqa
    nozzle: float  # noqa
    extra: float  # noqa
    spare: float  # noqa
    difference: float  # noqa


class OpeningBalanceUncertain(NamedTuple):
    """Uncertain form of `OpeningBalance`: each output is an `Uncertain`."""

    removed: Uncertain  # noqa
    shell: Uncertain  # noqa
    nozzle: Uncertain  # noqa
    extra: Uncertain  # noqa
    spare: Uncertain  # noqa
    difference: Uncertain  # noqa


_REC_OPENING_BALANCE = Record(OpeningBalance, OpeningBalanceUncertain, (("removed", "d", None), ("shell", "d", None), ("nozzle", "d", None), ("extra", "d", None), ("spare", "d", None), ("difference", "d", None),), ('removed', 'shell', 'nozzle', 'extra', 'spare', 'difference',))


class BoltLoads(NamedTuple):
    """Result with several outputs: bolt_loads."""

    operating: float  # noqa
    seating: float  # noqa
    governing: float  # noqa
    bolt_area: float  # noqa


class BoltLoadsUncertain(NamedTuple):
    """Uncertain form of `BoltLoads`: each output is an `Uncertain`."""

    operating: Uncertain  # noqa
    seating: Uncertain  # noqa
    governing: Uncertain  # noqa
    bolt_area: Uncertain  # noqa


_REC_BOLT_LOADS = Record(BoltLoads, BoltLoadsUncertain, (("operating", "d", None), ("seating", "d", None), ("governing", "d", None), ("bolt_area", "d", None),), ('operating', 'seating', 'governing', 'bolt_area',))


class CollapseResult(NamedTuple):
    """Result with several outputs: collapse_result."""

    pressure: float  # noqa
    governing: CollapseFormula  # noqa


class CollapseResultUncertain(NamedTuple):
    """Uncertain form of `CollapseResult`: each output is an `Uncertain`."""

    pressure: Uncertain  # noqa


_REC_COLLAPSE_RESULT = Record(CollapseResult, CollapseResultUncertain, (("pressure", "d", None), ("governing", "i", CollapseFormula),), ('pressure',))


class LengthLimit(NamedTuple):
    """Result with several outputs: length_limit."""

    kind: LengthLimitKind  # noqa
    length: float  # noqa


class LengthLimitUncertain(NamedTuple):
    """Uncertain form of `LengthLimit`: each output is an `Uncertain`."""

    length: Uncertain  # noqa


_REC_LENGTH_LIMIT = Record(LengthLimit, LengthLimitUncertain, (("kind", "i", LengthLimitKind), ("length", "d", None),), ('length',))


class AutofrettageResidual(NamedTuple):
    """Result with several outputs: autofrettage_residual."""

    radial: float  # noqa
    hoop: float  # noqa
    bore_reyields: bool  # noqa


class AutofrettageResidualUncertain(NamedTuple):
    """Uncertain form of `AutofrettageResidual`: each output is an `Uncertain`."""

    radial: Uncertain  # noqa
    hoop: Uncertain  # noqa


_REC_AUTOFRETTAGE_RESIDUAL = Record(AutofrettageResidual, AutofrettageResidualUncertain, (("radial", "d", None), ("hoop", "d", None), ("bore_reyields", "i", None),), ('radial', 'hoop',))


class ThermalStresses(NamedTuple):
    """Result with several outputs: thermal_stresses."""

    radial: float  # noqa
    hoop: float  # noqa
    axial: float  # noqa


class ThermalStressesUncertain(NamedTuple):
    """Uncertain form of `ThermalStresses`: each output is an `Uncertain`."""

    radial: Uncertain  # noqa
    hoop: Uncertain  # noqa
    axial: Uncertain  # noqa


_REC_THERMAL_STRESSES = Record(ThermalStresses, ThermalStressesUncertain, (("radial", "d", None), ("hoop", "d", None), ("axial", "d", None),), ('radial', 'hoop', 'axial',))


class SustainedCheck(NamedTuple):
    """Result with several outputs: sustained_check."""

    ratio: float  # noqa
    margin: float  # noqa


class SustainedCheckUncertain(NamedTuple):
    """Uncertain form of `SustainedCheck`: each output is an `Uncertain`."""

    ratio: Uncertain  # noqa
    margin: Uncertain  # noqa


_REC_SUSTAINED_CHECK = Record(SustainedCheck, SustainedCheckUncertain, (("ratio", "d", None), ("margin", "d", None),), ('ratio', 'margin',))


class SaddleMoments(NamedTuple):
    """Result with several outputs: saddle_moments."""

    midspan: float  # noqa
    saddle: float  # noqa


class SaddleMomentsUncertain(NamedTuple):
    """Uncertain form of `SaddleMoments`: each output is an `Uncertain`."""

    midspan: Uncertain  # noqa
    saddle: Uncertain  # noqa


_REC_SADDLE_MOMENTS = Record(SaddleMoments, SaddleMomentsUncertain, (("midspan", "d", None), ("saddle", "d", None),), ('midspan', 'saddle',))


def thin_wall_membrane_stresses(
    p: Number, r: Number, t: Number, shape: Shape | str, ends: Ends | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> Membrane | MembraneUncertain:
    """Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: cylinder hoop = p r / t; axial = p r / (2 t) (closed) or 0 (open); sphere hoop = axial = p r / (2 t); radial = -p / 2
    Units: p Pa; r, t m; stresses Pa
    Range: r > 0, t > 0; cylinder with plane strain is refused
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{thin_wall_membrane_stresses(2000000.0, 0.4, 0.008, Shape.CYLINDER, Ends.OPEN).hoop:.12g}"
        '100000000'
    """
    return _call.record("thin_wall_membrane_stresses", (p, r, t, enum_value(Shape, shape), enum_value(Ends, ends)), correlation, settings, _REC_MEMBRANE)


def thin_wall_required_thickness(
    p: Number, r: Number, sigma_allow: Number, joint_efficiency: Number, shape: Shape | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: cylinder t = p r / (eff s); sphere t = p r / (2 eff s)
    Units: p, s Pa; r, t m
    Range: p >= 0, r > 0, s > 0, 0 < eff <= 1
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{thin_wall_required_thickness(2000000.0, 0.4, 138000000.0, 0.85, Shape.CYLINDER):.12g}"
        '0.00682011935209'
    """
    return _call.scalar("thin_wall_required_thickness", (p, r, sigma_allow, joint_efficiency, enum_value(Shape, shape)), correlation, settings)


def lame_radial_stress(
    p_i: Number, p_o: Number, r_i: Number, r_o: Number, r: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Lame radial stress in Pa at radius `r` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: s_r = (p_i r_i^2 - p_o r_o^2 - (p_i - p_o) r_i^2 r_o^2 / r^2) / ((r_o - r_i)(r_o + r_i))
    Units: p Pa; radii m; result Pa
    Range: 0 < r_i < r_o, r_i <= r <= r_o
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{lame_radial_stress(50000000.0, 0.0, 0.05, 0.1, 0.05):.12g}"
        '-50000000'
    """
    return _call.scalar("lame_radial_stress", (p_i, p_o, r_i, r_o, r), correlation, settings)


def lame_hoop_stress(
    p_i: Number, p_o: Number, r_i: Number, r_o: Number, r: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Lame hoop stress in Pa at radius `r` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: s_t = (p_i r_i^2 - p_o r_o^2 + (p_i - p_o) r_i^2 r_o^2 / r^2) / ((r_o - r_i)(r_o + r_i))
    Units: p Pa; radii m; result Pa
    Range: 0 < r_i < r_o, r_i <= r <= r_o
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{lame_hoop_stress(50000000.0, 0.0, 0.05, 0.1, 0.05):.12g}"
        '83333333.3333'
    """
    return _call.scalar("lame_hoop_stress", (p_i, p_o, r_i, r_o, r), correlation, settings)


def thick_cylinder_axial_stress(
    p_i: Number, p_o: Number, r_i: Number, r_o: Number, nu: Number, ends: Ends | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Axial stress of a thick cylinder in Pa.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: closed: (p_i r_i^2 - p_o r_o^2) / (r_o^2 - r_i^2); open: 0; plane strain: nu (s_r + s_t) = 2 nu (p_i r_i^2 - p_o r_o^2) / (r_o^2 - r_i^2)
    Units: p Pa; radii m; result Pa
    Range: 0 < r_i < r_o; nu in [-1, 1/2]
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{thick_cylinder_axial_stress(50000000.0, 0.0, 0.05, 0.1, 0.3, Ends.OPEN):.12g}"
        '0'
    """
    return _call.scalar("thick_cylinder_axial_stress", (p_i, p_o, r_i, r_o, nu, enum_value(Ends, ends)), correlation, settings)


def lame_radial_displacement(
    p_i: Number, p_o: Number, r_i: Number, r_o: Number, r: Number, e_modulus: Number, nu: Number, ends: Ends | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Radial movement in m at radius `r`; `e_modulus` in Pa.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: u = r (s_t - nu (s_r + s_z)) / E; s_z of the end condition
    Units: p, E Pa; radii m; u m
    Range: 0 < r_i < r_o, r_i <= r <= r_o, E > 0, nu in [-1, 1/2]
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{lame_radial_displacement(50000000.0, 0.0, 0.05, 0.1, 0.07500000000000001, 200000000000.0, 0.3, Ends.OPEN):.12g}"
        '1.88194444444e-05'
    """
    return _call.scalar("lame_radial_displacement", (p_i, p_o, r_i, r_o, r, e_modulus, nu, enum_value(Ends, ends)), correlation, settings)


def thick_cylinder_bore_check(
    p_i: Number, p_o: Number, r_i: Number, r_o: Number, nu: Number, sy: Number, ends: Ends | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> BoreCheck | BoreCheckUncertain:
    """Stresses at the bore of a thick cylinder; `sy` in Pa.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: s_r = -p_i; s_t = (p_i (r_i^2 + r_o^2) - 2 p_o r_o^2) / (r_o^2 - r_i^2); s_z by end condition; von Mises = sqrt(((s_r-s_t)^2 + (s_t-s_z)^2 + (s_z-s_r)^2)/2); Tresca = max - min of the three; n = Sy / von Mises
    Units: p, Sy Pa; radii m; stresses Pa; n no unit
    Range: 0 < r_i < r_o; nu in [-1, 1/2]; Sy > 0
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{thick_cylinder_bore_check(50000000.0, 0.0, 0.05, 0.1, 0.3, 400000000.0, Ends.OPEN).radial:.12g}"
        '-50000000'
    """
    return _call.record("thick_cylinder_bore_check", (p_i, p_o, r_i, r_o, nu, sy, enum_value(Ends, ends)), correlation, settings, _REC_BORE_CHECK)


def thick_sphere_stresses(
    p_i: Number, p_o: Number, r_i: Number, r_o: Number, r: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> ThickSphere | ThickSphereUncertain:
    """Stresses of a thick sphere at radius `r` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: s_r = (p_i r_i^3 - p_o r_o^3 - (p_i - p_o) r_i^3 r_o^3 / r^3) / (r_o^3 - r_i^3); s_t = (p_i r_i^3 - p_o r_o^3 + (p_i - p_o) r_i^3 r_o^3 / (2 r^3)) / (r_o^3 - r_i^3)
    Units: p Pa; radii m; result Pa
    Range: 0 < r_i < r_o, r_i <= r <= r_o
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{thick_sphere_stresses(50000000.0, 0.0, 0.05, 0.1, 0.05).radial:.12g}"
        '-50000000'
    """
    return _call.record("thick_sphere_stresses", (p_i, p_o, r_i, r_o, r), correlation, settings, _REC_THICK_SPHERE)


def compound_cylinder_interface_pressure(
    delta: Number, r_i: Number, r_c: Number, r_o: Number, e_inner: Number, nu_inner: Number, e_outer: Number, nu_outer: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: delta = p r_c [ ((r_o^2 + r_c^2)/(r_o^2 - r_c^2) + nu_o)/E_o + ((r_c^2 + r_i^2)/(r_c^2 - r_i^2) - nu_i)/E_i ] (open ends)
    Units: delta, radii m; E, p Pa
    Range: delta >= 0, 0 < r_i < r_c < r_o, E > 0, nu in [-1, 1/2]
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{compound_cylinder_interface_pressure(5e-05, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3):.12g}"
        '65625000'
    """
    result = _call.scalar("compound_cylinder_interface_pressure", (delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer), correlation, settings)
    return result


def compound_cylinder_stresses(
    delta: Number, p_i: Number, p_o: Number, r_i: Number, r_c: Number, r_o: Number, e_inner: Number, nu_inner: Number, e_outer: Number, nu_outer: Number, r: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> CompoundStresses | CompoundStressesUncertain:
    """Stresses of a compound cylinder at radius `r` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: fit stress (Lame of the inner part under p_c outside for r <= r_c, of the outer part under p_c inside for r > r_c) plus the Lame stress of the whole cylinder under p_i and p_o; one material only when p_i or p_o is not 0
    Units: delta, radii m; E, p, stresses Pa
    Range: as the interface pressure; r_i <= r <= r_o
    Source: derived from the equilibrium and compatibility of a thick ring (Lame solution); no source document was read; see docs/expansion/cylinders-under-pressure-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{compound_cylinder_stresses(5e-05, 30000000.0, 2000000.0, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3, 0.03).radial:.12g}"
        '-57199074.0741'
    """
    return _call.record("compound_cylinder_stresses", (delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r), correlation, settings, _REC_COMPOUND_STRESSES)


def cylinder_thickness_hoop(
    p: Number, r: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t = R (sqrt((S E + P) / (S E - P)) - 1) (hoop stress of Lame at the bore is S E)
    Units: p, s Pa; r, t m
    Range: 0 <= p < s e, r > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{cylinder_thickness_hoop(2000000.0, 0.5, 138000000.0, 0.85):.12g}"
        '0.00859908266373'
    """
    return _call.scalar("cylinder_thickness_hoop", (p, r, s, e), correlation, settings)


def cylinder_pressure_hoop(
    t: Number, r: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: P = S E x (x + 2) / (x^2 + 2 x + 2), x = t / R
    Units: t, r m; s, P Pa
    Range: t >= 0, r > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{cylinder_pressure_hoop(0.008, 0.5, 138000000.0, 0.85):.12g}"
        '1861787.49134'
    """
    return _call.scalar("cylinder_pressure_hoop", (t, r, s, e), correlation, settings)


def cylinder_thickness_axial(
    p: Number, r: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Wall thickness in m of a closed-end cylinder for the axial stress limit.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t = R (sqrt(1 + P / (S E)) - 1) (closed ends)
    Units: p, s Pa; r, t m
    Range: p >= 0, r > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{cylinder_thickness_axial(2000000.0, 0.5, 138000000.0, 0.85):.12g}"
        '0.00424455831973'
    """
    return _call.scalar("cylinder_thickness_axial", (p, r, s, e), correlation, settings)


def cylinder_pressure_axial(
    t: Number, r: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: P = S E x (x + 2), x = t / R
    Units: t, r m; s, P Pa
    Range: t >= 0, r > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{cylinder_pressure_axial(0.008, 0.5, 138000000.0, 0.85):.12g}"
        '3783628.8'
    """
    return _call.scalar("cylinder_pressure_axial", (t, r, s, e), correlation, settings)


def sphere_thickness(
    p: Number, r: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Wall thickness in m of a sphere.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: (R_o / R)^3 = 2 (S E + P) / (2 S E - P), t = R_o - R
    Units: p, s Pa; r, t m
    Range: 0 <= p < 2 s e, r > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{sphere_thickness(2000000.0, 0.5, 138000000.0, 0.85):.12g}"
        '0.00426278026775'
    """
    return _call.scalar("sphere_thickness", (p, r, s, e), correlation, settings)


def sphere_pressure(
    t: Number, r: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure in Pa of a sphere wall `t` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: P = 2 S E n / (n + 3), n = x (x^2 + 3 x + 3), x = t / R
    Units: t, r m; s, P Pa
    Range: t >= 0, r > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{sphere_pressure(0.008, 0.5, 138000000.0, 0.85):.12g}"
        '3752964.59076'
    """
    result = _call.scalar("sphere_pressure", (t, r, s, e), correlation, settings)
    return result


def ellipsoidal_head_stresses(
    p: Number, a: Number, b: Number, t: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> HeadStresses | HeadStressesUncertain:
    """Membrane stresses of an ellipsoidal head; `a` and `b` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: crown P a^2 / (2 b t); equator meridian P a / (2 t); equator hoop P a / t (1 - a^2 / (2 b^2))
    Units: p Pa; a, b, t m; result Pa
    Range: p >= 0, a, b, t > 0
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{ellipsoidal_head_stresses(2000000.0, 0.5, 0.35, 0.01).crown:.12g}"
        '71428571.4286'
    """
    return _call.record("ellipsoidal_head_stresses", (p, a, b, t), correlation, settings, _REC_HEAD_STRESSES)


def ellipsoidal_head_thickness(
    p: Number, a: Number, b: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Thickness in m of an ellipsoidal head.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t = P m / (S E), m = max(a^2 / (2 b), a / 2, a |1 - a^2 / (2 b^2)|)
    Units: p, s Pa; a, b, t m
    Range: p >= 0, a, b > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{ellipsoidal_head_thickness(2000000.0, 0.5, 0.35, 138000000.0, 0.85):.12g}"
        '0.00608939227865'
    """
    return _call.scalar("ellipsoidal_head_thickness", (p, a, b, s, e), correlation, settings)


def ellipsoidal_head_pressure(
    t: Number, a: Number, b: Number, s: Number, e: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure in Pa of an ellipsoidal head of wall `t` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: P = S E t / m
    Units: t, a, b m; s, P Pa
    Range: t >= 0, a, b > 0, s > 0, 0 < e <= 1
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{ellipsoidal_head_pressure(0.01, 0.5, 0.35, 138000000.0, 0.85):.12g}"
        '3284400'
    """
    result = _call.scalar("ellipsoidal_head_pressure", (t, a, b, s, e), correlation, settings)
    return result


def conical_shell_stresses(
    p: Number, r: Number, t: Number, alpha: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> ConeStresses | ConeStressesUncertain:
    """Stresses of a cone; `alpha` in rad.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: hoop P r / (t cos(alpha)); meridian half of it
    Units: p Pa; r, t m; alpha rad
    Range: p >= 0, r, t > 0, 0 <= alpha < pi/2
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{conical_shell_stresses(2000000.0, 0.5, 0.01, 0.0).hoop:.12g}"
        '100000000'
    """
    return _call.record("conical_shell_stresses", (p, r, t, alpha), correlation, settings, _REC_CONE_STRESSES)


def conical_shell_thickness(
    p: Number, r: Number, s: Number, e: Number, alpha: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Thickness in m of a cone; `alpha` in rad.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t = P r / (S E cos(alpha))
    Units: p, s Pa; r, t m; alpha rad
    Range: p >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{conical_shell_thickness(2000000.0, 0.5, 138000000.0, 0.85, 0.0):.12g}"
        '0.00852514919011'
    """
    return _call.scalar("conical_shell_thickness", (p, r, s, e, alpha), correlation, settings)


def conical_shell_pressure(
    t: Number, r: Number, s: Number, e: Number, alpha: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure in Pa of a cone of wall `t` in m; `alpha` in rad.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: P = S E t cos(alpha) / r
    Units: t, r m; s, P Pa; alpha rad
    Range: t >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{conical_shell_pressure(0.01, 0.5, 138000000.0, 0.85, 0.0):.12g}"
        '2346000'
    """
    result = _call.scalar("conical_shell_pressure", (t, r, s, e, alpha), correlation, settings)
    return result


def flat_circular_cover_thickness(
    p: Number, a: Number, s: Number, e: Number, nu: Number, edge: CoverEdge | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Thickness in m of a flat circular cover.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t = a sqrt(k P / (S E)); k = 3/4 clamped, k = 3 (3 + nu) / 8 free-turning
    Units: p, s Pa; a, t m
    Range: p > 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{flat_circular_cover_thickness(1000000.0, 0.3, 100000000.0, 0.85, 0.3, CoverEdge.CLAMPED):.12g}"
        '0.0281800930988'
    """
    return _call.scalar("flat_circular_cover_thickness", (p, a, s, e, nu, enum_value(CoverEdge, edge)), correlation, settings)


def flat_circular_cover_pressure(
    t: Number, a: Number, s: Number, e: Number, nu: Number, edge: CoverEdge | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure in Pa of a flat circular cover of wall `t` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: P = S E t^2 / (k a^2)
    Units: t, a m; s, P Pa
    Range: t >= 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{flat_circular_cover_pressure(0.03, 0.3, 100000000.0, 0.85, 0.3, CoverEdge.CLAMPED):.12g}"
        '1133333.33333'
    """
    result = _call.scalar("flat_circular_cover_pressure", (t, a, s, e, nu, enum_value(CoverEdge, edge)), correlation, settings)
    return result


def opening_area_balance(
    d: Number, t_r: Number, t: Number, width: Number, t_n: Number, t_rn: Number, height: Number, extra: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> OpeningBalance | OpeningBalanceUncertain:
    """Area balance of an opening in m^2.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: removed d t_r; shell (width - d) (t - t_r); nozzle 2 height (t_n - t_rn); a negative spare counts as 0; difference = spare - removed
    Units: lengths m; areas m^2
    Range: d, t > 0, width > d, other arguments >= 0
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{opening_area_balance(0.1, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 0.0001).removed:.12g}"
        '0.001'
    """
    return _call.record("opening_area_balance", (d, t_r, t, width, t_n, t_rn, height, extra), correlation, settings, _REC_OPENING_BALANCE)


def flange_bolt_loads(
    g: Number, b: Number, p: Number, gasket_stress_operation: Number, gasket_stress_seating: Number, bolt_stress: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> BoltLoads | BoltLoadsUncertain:
    """Flange bolt loads in N and the bolt area in m^2.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: operating pi/4 G^2 P + pi b G s_op; seating pi b G s_seat; governing = max; bolt area = governing / bolt stress
    Units: g, b m; stresses, p Pa; loads N; area m^2
    Range: g, b, bolt_stress > 0, others >= 0
    Source: derived from mechanics (Lame solution, membrane theory, thin plate theory, balance of forces); no source document was read; see docs/expansion/vessel-code-thickness-formulas-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{flange_bolt_loads(0.5, 0.01, 2000000.0, 20000000.0, 5000000.0, 150000000.0).operating:.12g}"
        '706858.347058'
    """
    return _call.record("flange_bolt_loads", (g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress), correlation, settings, _REC_BOLT_LOADS)


def external_collapse_long(
    e: Number, nu: Number, t: Number, d: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: p = 2 E / (1 - nu^2) (t/D)^3
    Units: E Pa; t, D m (D to the neutral axis); result Pa
    Range: e>0, -1<=nu<=0.5, 0<t<d
    Source: long-tube formula [A] and finite-length formula [9] of report 385 of the U.S. Experimental Model Basin (1934), page 3 of the report, read on the page image; see docs/expansion/external-pressure-yield-and-burst-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{external_collapse_long(200000000000.0, 0.3, 0.01, 1.0):.12g}"
        '439560.43956'
    """
    return _call.scalar("external_collapse_long", (e, nu, t, d), correlation, settings)


def external_collapse_finite(
    e: Number, nu: Number, t: Number, d: Number, length: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: p = 2.42 E (t/D)^2.5 / ((1 - nu^2)^0.75 (L/D - 0.45 sqrt(t/D)))
    Units: E Pa; t, D, L m; result Pa
    Range: as the long-tube formula, L/D > 0.45 sqrt(t/D)
    Source: long-tube formula [A] and finite-length formula [9] of report 385 of the U.S. Experimental Model Basin (1934), page 3 of the report, read on the page image; see docs/expansion/external-pressure-yield-and-burst-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{external_collapse_finite(200000000000.0, 0.3, 0.01, 1.0, 1.0):.12g}"
        '5439524.60811'
    """
    return _call.scalar("external_collapse_finite", (e, nu, t, d, length), correlation, settings)


def external_collapse(
    e: Number, nu: Number, t: Number, d: Number, length: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> CollapseResult | CollapseResultUncertain:
    """The larger of the two collapse pressures in Pa, and the formula that governs.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: p = max(long tube, finite length); governing says which
    Units: E Pa; lengths m; result Pa and CollapseMode
    Range: as the finite-length formula; a short tube gives the long-tube value
    Source: long-tube formula [A] and finite-length formula [9] of report 385 of the U.S. Experimental Model Basin (1934), page 3 of the report, read on the page image; see docs/expansion/external-pressure-yield-and-burst-rs.md
    """
    return _call.record("external_collapse", (e, nu, t, d, length), correlation, settings, _REC_COLLAPSE_RESULT)


def external_strain_factor(
    nu: Number, d: Number, t: Number, length: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: eps = p_cr D / (2 t E) from the larger of the two formulas (E cancels)
    Units: lengths m; result has no unit
    Range: 0<t<d, length>0
    Source: derived from the two formulas of report 385; not a value of a code chart; see docs/expansion/external-pressure-yield-and-burst-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{external_strain_factor(0.3, 1.0, 0.01, 1.0):.12g}"
        '0.00135988115203'
    """
    return _call.scalar("external_strain_factor", (nu, d, t, length), correlation, settings)


def largest_unsupported_length(
    p: Number, e: Number, nu: Number, t: Number, d: Number, design_factor: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> LengthLimit | LengthLimitUncertain:
    """Longest unsupported length in m for the external pressure `p` in Pa and a design factor.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: L = D (2.42 E (t/D)^2.5 / ((1 - nu^2)^0.75 p f) + 0.45 sqrt(t/D)); AnyLength when the long-tube pressure is at least p f
    Units: p, E Pa; lengths m; result m or AnyLength
    Range: p>0, design_factor>0
    Source: inverse of formula [9] of report 385 (derived); see docs/expansion/external-pressure-yield-and-burst-rs.md
    """
    return _call.record("largest_unsupported_length", (p, e, nu, t, d, design_factor), correlation, settings, _REC_LENGTH_LIMIT)


def autofrettage_pressure(
    r_i: Number, r_o: Number, c: Number, sy: Number, criterion: Criterion | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: p = k Sy (1 - c^2/r_o^2 + 2 ln(c/r_i)), k = 1/2 (Tresca) or 1/sqrt(3) (von Mises, wall does not get longer)
    Units: radii m; Sy, p Pa
    Range: 0<r_i<r_o, r_i<=c<=r_o, sy>0
    Source: derived from the Lame solution and a yield criterion; no source document was read; see docs/expansion/external-pressure-yield-and-burst-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{autofrettage_pressure(1.0, 2.0, 1.0, 300000000.0, Criterion.TRESCA):.12g}"
        '112500000'
    """
    result = _call.scalar("autofrettage_pressure", (r_i, r_o, c, sy, enum_value(Criterion, criterion)), correlation, settings)
    return result


def autofrettage_residual_stresses(
    r_i: Number, r_o: Number, c: Number, sy: Number, criterion: Criterion | str, r: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> AutofrettageResidual | AutofrettageResidualUncertain:
    """Residual stresses in Pa at radius `r` in m after autofrettage.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: residual = elastic-plastic stress at p minus the Lame unload at p; bore_reyields when p > 2 k Sy (1 - r_i^2/r_o^2)
    Units: radii m; stresses Pa
    Range: as autofrettage_pressure, r_i<=r<=r_o
    Source: derived from the Lame solution and a yield criterion; no source document was read; see docs/expansion/external-pressure-yield-and-burst-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{autofrettage_residual_stresses(1.0, 2.0, 1.5, 300000000.0, Criterion.TRESCA, 1.0).radial:.12g}"
        '0'
    """
    return _call.record("autofrettage_residual_stresses", (r_i, r_o, c, sy, enum_value(Criterion, criterion), r), correlation, settings, _REC_AUTOFRETTAGE_RESIDUAL)


def full_yield_pressure(
    r_i: Number, r_o: Number, sy: Number, criterion: Criterion | str,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: p = 2 k Sy ln(r_o/r_i)
    Units: radii m; Sy, p Pa
    Range: 0<r_i<r_o, sy>0
    Source: derived from the Lame solution and a yield criterion; no source document was read; see docs/expansion/external-pressure-yield-and-burst-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{full_yield_pressure(0.1, 0.25, 250000000.0, Criterion.TRESCA):.12g}"
        '229072682.969'
    """
    result = _call.scalar("full_yield_pressure", (r_i, r_o, sy, enum_value(Criterion, criterion)), correlation, settings)
    return result


def thick_cylinder_thermal_stress(
    e: Number, alpha: Number, nu: Number, r_i: Number, r_o: Number, dt: Number, r: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> ThermalStresses | ThermalStressesUncertain:
    """Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: k = E alpha dT / (2 (1 - nu) ln(r_o/r_i)); s_r = k (-ln(r_o/r) - m (1 - r_o^2/r^2) L); s_t = k (1 - ln(r_o/r) - m (1 + r_o^2/r^2) L); s_z = k (1 - 2 ln(r_o/r) - 2 m L); m = r_i^2/(r_o^2 - r_i^2), L = ln(r_o/r_i)
    Units: E Pa; alpha 1/K; dT K; radii m; stresses Pa
    Range: 0<r_i<r_o, r_i<=r<=r_o, e>0, alpha>0, -1<=nu<=0.5
    Source: derived from steady heat conduction and the Lame solution with free ends; no source document was read; see docs/expansion/external-pressure-yield-and-burst-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{thick_cylinder_thermal_stress(200000000000.0, 1.2e-05, 0.3, 0.1, 0.2, 50.0, 0.1).radial:.12g}"
        '0'
    """
    return _call.record("thick_cylinder_thermal_stress", (e, alpha, nu, r_i, r_o, dt, r), correlation, settings, _REC_THERMAL_STRESSES)


def pipe_pressure_thickness(
    p: Number, d_o: Number, s: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pipe wall in m for `p` and `s` in Pa and `d_o` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t = d_o / 2 (1 - sqrt((s - p) / (s + p)))
    Units: p, s Pa; d_o, t m
    Range: 0 <= p < s, d_o > 0, s > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_pressure_thickness(5000000.0, 0.2191, 138000000.0):.12g}"
        '0.00389983402791'
    """
    return _call.scalar("pipe_pressure_thickness", (p, d_o, s), correlation, settings)


def pipe_pressure_thickness_simple(
    p: Number, d_o: Number, s: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pipe wall in m, `p d_o / (2 s)`.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t = p d_o / (2 s); too large by about p / (2 s) relative
    Units: p, s Pa; d_o, t m
    Range: p >= 0, d_o > 0, s > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_pressure_thickness_simple(5000000.0, 0.2191, 138000000.0):.12g}"
        '0.00396920289855'
    """
    return _call.scalar("pipe_pressure_thickness_simple", (p, d_o, s), correlation, settings)


def pipe_pressure_from_thickness(
    t: Number, d_o: Number, s: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Pressure in Pa of a pipe wall `t` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: x = 1 - 2 t / d_o, p = s (1 - x^2) / (1 + x^2)
    Units: p, s Pa; d_o, t m
    Range: 0 <= t < d_o / 2, d_o > 0, s > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_pressure_from_thickness(0.008, 0.2191, 138000000.0):.12g}"
        '10444497.8747'
    """
    return _call.scalar("pipe_pressure_from_thickness", (t, d_o, s), correlation, settings)


def pipe_thickness_with_allowances(
    t: Number, c: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Wall plus allowances in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t + c
    Units: m
    Range: t >= 0, c >= 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_thickness_with_allowances(0.0039, 0.0015):.12g}"
        '0.0054'
    """
    return _call.scalar("pipe_thickness_with_allowances", (t, c), correlation, settings)


def pipe_order_thickness(
    t_m: Number, tol: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Thickness in m to order for a mill tolerance `tol` (a fraction).

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: t_m / (1 - tol)
    Units: m; tol no unit
    Range: t_m >= 0, 0 <= tol < 1
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_order_thickness(0.005, 0.125):.12g}"
        '0.00571428571429'
    """
    return _call.scalar("pipe_order_thickness", (t_m, tol), correlation, settings)


def pipe_bending_stress(
    m_in: Number, m_out: Number, i_in: Number, i_out: Number, z: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Bending stress in Pa from moments in N m and section modulus `z` in m^3.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: sqrt((i_in m_in)^2 + (i_out m_out)^2) / z
    Units: moments N m; z m^3; stress Pa
    Range: moments finite, factors >= 0, z > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_bending_stress(3000.0, 4000.0, 1.0, 1.0, 0.0001):.12g}"
        '50000000'
    """
    return _call.scalar("pipe_bending_stress", (m_in, m_out, i_in, i_out, z), correlation, settings)


def pipe_torsion_stress(
    m_t: Number, z: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Torsion stress in Pa: `m_t` in N m, `z` in m^3.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: M_t / (2 Z)
    Units: N m; m^3; Pa
    Range: m_t finite, z > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_torsion_stress(2000.0, 0.0001):.12g}"
        '10000000'
    """
    return _call.scalar("pipe_torsion_stress", (m_t, z), correlation, settings)


def pipe_displacement_stress(
    s_a: Number, s_b: Number, s_t: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Displacement stress range in Pa.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: sqrt((|S_a| + S_b)^2 + 4 S_t^2)
    Units: Pa
    Range: s_b >= 0, others finite
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_displacement_stress(-10000000.0, 20000000.0, 20000000.0):.12g}"
        '50000000'
    """
    return _call.scalar("pipe_displacement_stress", (s_a, s_b, s_t), correlation, settings)


def pipe_sustained_stress(
    p: Number, d: Number, t: Number, f_axial: Number, m_in: Number, m_out: Number, m_t: Number, i_in: Number, i_out: Number, area: Number, z: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: S_a = (F_a + P pi d_i^2 / 4) / A with d_i = d - 2 t; then sqrt((|S_a| + S_b)^2 + 4 S_t^2) with S_b and S_t as in the bending and torsion functions
    Units: p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3
    Range: p >= 0, d > 2 t > 0, area > 0, z > 0, factors >= 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_sustained_stress(5000000.0, 0.2191, 0.008, 10000.0, 3000.0, 2000.0, 1500.0, 1.9, 1.3, 0.0052, 0.00024):.12g}"
        '59507608.5835'
    """
    return _call.scalar("pipe_sustained_stress", (p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z), correlation, settings)


def pipe_sustained_check(
    s_l: Number, s_h: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> SustainedCheck | SustainedCheckUncertain:
    """Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa).

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: ratio = s_l / s_h; margin = s_h - s_l
    Units: Pa; ratio no unit
    Range: s_l >= 0, s_h > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{pipe_sustained_check(90000000.0, 120000000.0).ratio:.12g}"
        '0.75'
    """
    return _call.record("pipe_sustained_check", (s_l, s_h), correlation, settings, _REC_SUSTAINED_CHECK)


def saddle_bending_moments(
    q: Number, l: Number, r: Number, h: Number, a: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> SaddleMoments | SaddleMomentsUncertain:
    """Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: D = 1 + 4 h / (3 l), w = r^2 - h^2; midspan Q L / 4 ((1 + 2 w / L^2) / D - 4 A / L); saddle Q (-A + (A - A^2 / L + w / (2 L)) / D)
    Units: q N; lengths m; moments N m
    Range: q >= 0, l > 0, r, h >= 0, 0 <= a <= l / 2
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{saddle_bending_moments(100000.0, 10.0, 1.0, 0.5, 1.0).midspan:.12g}"
        '137890.625'
    """
    return _call.record("saddle_bending_moments", (q, l, r, h, a), correlation, settings, _REC_SADDLE_MOMENTS)


def saddle_longitudinal_stress(
    m: Number, r: Number, t: Number, k1: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: M / (K1 pi R^2 t)
    Units: N m; m; Pa
    Range: m finite, r, t, k1 > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{saddle_longitudinal_stress(137890.625, 1.0, 0.01, 1.0):.12g}"
        '4389194.91496'
    """
    return _call.scalar("saddle_longitudinal_stress", (m, r, t, k1), correlation, settings)


def saddle_shear_stress(
    v: Number, r: Number, t: Number,
    *,
    correlation: object = None,
    settings: Settings | None = None,
) -> float | Uncertain:
    """Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m.

    Without `settings=` the call uses the module-level `settings` (no formula reads a setting yet).
    A plain number gives a result without uncertainty. When an argument is a `Measured` or `Uncertain`,
    the same name gives an uncertain result; `correlation=` is the matrix of the numbers (rows).

    Formula: V / (pi R t)
    Units: N; m; Pa
    Range: v finite, r, t > 0
    Source: derived from mechanics (Lame solution, stress state, statics of a beam, thin tube theory); no source document was read; see docs/expansion/piping-and-saddle-supports-rs.md

    Example (the number is the reference value to 12 digits):
        >>> f"{saddle_shear_stress(50000.0, 1.0, 0.01):.12g}"
        '1591549.43092'
    """
    return _call.scalar("saddle_shear_stress", (v, r, t), correlation, settings)


def calibrations() -> dict[str, str]:
    """Keys of the calibration sets with their citation. No set is shipped yet (spec/calibrations/shipped.tsv)."""
    return {}


__all__ = ['AutofrettageResidual', 'AutofrettageResidualUncertain', 'BoltLoads', 'BoltLoadsUncertain', 'BoreCheck', 'BoreCheckUncertain', 'CollapseFormula', 'CollapseResult', 'CollapseResultUncertain', 'CompoundStresses', 'CompoundStressesUncertain', 'ConeStresses', 'ConeStressesUncertain', 'CoverEdge', 'Criterion', 'Ends', 'HeadStresses', 'HeadStressesUncertain', 'LengthLimit', 'LengthLimitKind', 'LengthLimitUncertain', 'Membrane', 'MembraneUncertain', 'OpeningBalance', 'OpeningBalanceUncertain', 'SaddleMoments', 'SaddleMomentsUncertain', 'Shape', 'SustainedCheck', 'SustainedCheckUncertain', 'ThermalStresses', 'ThermalStressesUncertain', 'ThickSphere', 'ThickSphereUncertain', 'WarningKind', 'autofrettage_pressure', 'autofrettage_residual_stresses', 'calibrations', 'compound_cylinder_interface_pressure', 'compound_cylinder_stresses', 'conical_shell_pressure', 'conical_shell_stresses', 'conical_shell_thickness', 'cylinder_pressure_axial', 'cylinder_pressure_hoop', 'cylinder_thickness_axial', 'cylinder_thickness_hoop', 'ellipsoidal_head_pressure', 'ellipsoidal_head_stresses', 'ellipsoidal_head_thickness', 'external_collapse', 'external_collapse_finite', 'external_collapse_long', 'external_strain_factor', 'flange_bolt_loads', 'flat_circular_cover_pressure', 'flat_circular_cover_thickness', 'full_yield_pressure', 'lame_hoop_stress', 'lame_radial_displacement', 'lame_radial_stress', 'largest_unsupported_length', 'opening_area_balance', 'pipe_bending_stress', 'pipe_displacement_stress', 'pipe_order_thickness', 'pipe_pressure_from_thickness', 'pipe_pressure_thickness', 'pipe_pressure_thickness_simple', 'pipe_sustained_check', 'pipe_sustained_stress', 'pipe_thickness_with_allowances', 'pipe_torsion_stress', 'saddle_bending_moments', 'saddle_longitudinal_stress', 'saddle_shear_stress', 'sphere_pressure', 'sphere_thickness', 'thick_cylinder_axial_stress', 'thick_cylinder_bore_check', 'thick_cylinder_thermal_stress', 'thick_sphere_stresses', 'thin_wall_membrane_stresses', 'thin_wall_required_thickness']
