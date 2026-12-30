//! Limits of a shell or cylinder: the longest unsupported length under external pressure, autofrettage,
//! the pressure of full yield, and the thermal stress of a thick cylinder.
//!
//! This is a calculation aid. It does not show that a vessel meets a code.
//!
//! Units are SI (Pa, m, K, 1/K). Each formula is derived from equilibrium, the Lame solution and a
//! yield criterion; the derivations are in `docs/expansion/external-pressure-yield-and-burst-rs.md`.
//! The material is elastic and perfectly plastic. No function uses a setting, so there are no `_with`
//! forms. A function whose result is not a real number (`largest_unsupported_length`) has the plain
//! call only.
//!
//! Open: a formula for the burst pressure of a real metal has no public source that was read here, so
//! it is not in this module. [`full_yield_pressure`] is the limit of an ideal plastic material.
#![expect(
    clippy::many_single_char_names,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]
#![expect(
    clippy::indexing_slicing,
    reason = "numeric kernels index fixed-size arrays and slices whose lengths the callers fix"
)]

use crate::cylinder::{ANY, Ev, POS, PropagatedSet, finite_ev, need_pos, propagate, run_multi};
use crate::error::Error;
use crate::exact;
use crate::external::{Dual, ev1, finite_coefficient};
use crate::uncertain::{Field, Measured, Propagated, Uncertain, UncertainError};

const NU: (f64, f64) = (-1.0, 0.5);
const OFFSET: f64 = exact::ratio(45, 100); // the printed offset of formula [9] of report 385
const TRESCA_K: f64 = exact::ratio(1, 2);

/// The yield criterion of a cylinder.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Criterion {
    /// Tresca: the largest shear stress is `Sy / 2`; `k = 1/2`.
    Tresca,
    /// Von Mises for a wall that does not get longer (closed ends, or plane strain with no change of
    /// volume): `k = 1/sqrt(3)`. With open ends the first yield is at `1.0104 Sy` for `r_o/r_i = 2` and
    /// this criterion does not apply.
    VonMisesClosedEnds,
}

fn k_of(c: Criterion) -> f64 {
    match c {
        Criterion::Tresca => TRESCA_K,
        Criterion::VonMisesClosedEnds => 1.0 / libm::sqrt(3.0),
    }
}

fn kd<const N: usize>(c: Criterion) -> Dual<N> {
    Dual::k(k_of(c))
}

fn one<const N: usize>(
    r: ([Field<f64>; 1], [[f64; N]; 1]),
) -> Result<Propagated<f64, N>, UncertainError> {
    let ([out], [gradient]) = r;
    match out {
        Ok(output) => Ok(Propagated { output, gradient }),
        Err(u) => Err(UncertainError::Unavailable(u)),
    }
}

// ---------------------------------------------------------------- largest unsupported length

/// The answer of [`largest_unsupported_length`].
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum LengthLimit {
    /// The long-tube pressure is already enough: any length is allowed.
    AnyLength,
    /// The longest unsupported length in m.
    Length(f64),
}

/// The largest unsupported length `L` in m for which formula `[9]` gives at least `p` times the design
/// factor: `L = D (2.42 E (t/D)^2.5 / ((1 - nu^2)^0.75 q) + 0.45 sqrt(t/D))`, `q = p design_factor`
/// (derived: the inverse of [`crate::external::external_collapse_finite`]). When the long-tube pressure
/// ([`crate::external::external_collapse_long`]) is already at least `q`, the answer is
/// [`LengthLimit::AnyLength`].
///
/// `p` (the external design pressure) in Pa above 0, `design_factor` above 0 (usually above 1), the other
/// arguments as in [`crate::external::external_collapse_finite`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::limit::{largest_unsupported_length, LengthLimit};
/// let l = largest_unsupported_length(1e6, 200e9, 0.3, 0.01, 1.0, 2.0).unwrap();
/// assert!(matches!(l, LengthLimit::Length(x) if x > 1.0));
/// ```
pub fn largest_unsupported_length(
    p: f64,
    e: f64,
    nu: f64,
    t: f64,
    d: f64,
    design_factor: f64,
) -> Result<LengthLimit, Error> {
    need_pos(p, "p")?;
    need_pos(design_factor, "design_factor")?;
    let a = crate::external::external_collapse_long(e, nu, t, d)?;
    let q = p * design_factor;
    if a >= q {
        return Ok(LengthLimit::AnyLength);
    }
    let x = Dual::<0>::k(t / d);
    let coef = finite_coefficient(Dual::k(e), Dual::k(nu), x).v;
    let length = d * (coef / q + OFFSET * libm::sqrt(t / d));
    if length.is_finite() {
        Ok(LengthLimit::Length(length))
    } else {
        Err(Error::NotFinite { argument: "p" })
    }
}

/// The `_u` form of [`largest_unsupported_length`]: inputs `p, e, nu, t, d, design_factor`, each a
/// `Measured`. The class [`LengthLimitU::AnyLength`] is decided by the nominal values.
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
///
/// ```
/// use ricemath_pressure::limit::{largest_unsupported_length_u, LengthLimitU};
/// use ricemath_pressure::Measured;
/// let m = |v, s| Measured::new(v, s).unwrap();
/// let r = largest_unsupported_length_u(m(1e6, 1e4), m(200e9, 0.0), m(0.3, 0.0), m(0.01, 0.0), m(1.0, 0.0), m(2.0, 0.0)).unwrap();
/// assert!(matches!(r, LengthLimitU::Length(u) if u.std_dev > 0.0));
/// ```
pub fn largest_unsupported_length_u(
    p: Measured<f64>,
    e: Measured<f64>,
    nu: Measured<f64>,
    t: Measured<f64>,
    d: Measured<f64>,
    design_factor: Measured<f64>,
) -> Result<LengthLimitU, UncertainError> {
    let values = [
        p.value(),
        e.value(),
        nu.value(),
        t.value(),
        d.value(),
        design_factor.value(),
    ];
    let [pv, ev, nv, tv, dv, fv] = values;
    if largest_unsupported_length(pv, ev, nv, tv, dv, fv)? == LengthLimit::AnyLength {
        return Ok(LengthLimitU::AnyLength);
    }
    let r = one(propagate::<6, 1>(
        &["p", "e", "nu", "t", "d", "design_factor"],
        &[POS, POS, NU, POS, POS, POS],
        &values,
        &[
            p.std_dev(),
            e.std_dev(),
            nu.std_dev(),
            t.std_dev(),
            d.std_dev(),
            design_factor.std_dev(),
        ],
        None,
        &ev_length,
    )?)?;
    Ok(LengthLimitU::Length(r.output))
}

/// The answer of [`largest_unsupported_length_u`].
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum LengthLimitU {
    /// The long-tube pressure is already enough: any length is allowed.
    AnyLength,
    /// The longest unsupported length in m, with its standard deviation.
    Length(Uncertain<f64>),
}

fn ev_length(v: &[f64; 6]) -> Result<Ev<6, 1>, Error> {
    let [p, e, nu, t, d, f] = *v;
    need_pos(p, "p")?;
    need_pos(f, "design_factor")?;
    crate::external::external_collapse_long(e, nu, t, d)?;
    let x = Dual::<6>::var(t, 3) / Dual::var(d, 4);
    let coef = finite_coefficient(Dual::var(e, 1), Dual::var(nu, 2), x);
    let q = Dual::var(p, 0) * Dual::var(f, 5);
    let length = Dual::var(d, 4) * (coef / q + Dual::k(OFFSET) * x.sqrt());
    ev1(length, "p")
}

// ---------------------------------------------------------------- autofrettage pressure

fn check_radii(r_i: f64, r_o: f64, c: f64) -> Result<(), Error> {
    need_pos(r_i, "r_i")?;
    need_pos(r_o, "r_o")?;
    if r_i >= r_o {
        return Err(Error::OutOfRange { argument: "r_o" });
    }
    if !(c.is_finite() && c >= r_i && c <= r_o) {
        return Err(Error::OutOfRange { argument: "c" });
    }
    Ok(())
}

fn ev_autofrettage(v: &[f64; 4], crit: Criterion) -> Result<Ev<4, 1>, Error> {
    let [ri, ro, c, sy] = *v;
    check_radii(ri, ro, c)?;
    need_pos(sy, "sy")?;
    let d = [
        Dual::<4>::var(ri, 0),
        Dual::var(ro, 1),
        Dual::var(c, 2),
        Dual::var(sy, 3),
    ];
    let [ri, ro, c, sy] = d;
    let p = kd(crit) * sy * (Dual::k(1.0) - (c * c) / (ro * ro) + Dual::k(2.0) * (c / ri).ln());
    ev1(p, "c")
}

/// The pressure `p = k Sy (1 - c^2/r_o^2 + 2 ln(c/r_i))` in Pa that carries the plastic zone of a thick
/// cylinder to the radius `c` (derived), with `k = 1/2` (Tresca) or `1/sqrt(3)` (von Mises for a wall that
/// does not get longer). `c = r_i` gives first yield at the bore; `c = r_o` gives [`full_yield_pressure`].
///
/// `r_i < r_o` and `r_i <= c <= r_o` in m, `sy` in Pa. The material is elastic and perfectly plastic.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::limit::{autofrettage_pressure, Criterion};
/// let p = autofrettage_pressure(0.1, 0.2, 0.1, 1.0, Criterion::VonMisesClosedEnds).unwrap();
/// assert!((p - 0.433_012_701_892).abs() < 1e-11);
/// ```
pub fn autofrettage_pressure(
    r_i: f64,
    r_o: f64,
    c: f64,
    sy: f64,
    criterion: Criterion,
) -> Result<f64, Error> {
    Ok(ev_autofrettage(&[r_i, r_o, c, sy], criterion)?.v[0])
}

/// The `_u` form of [`autofrettage_pressure`].
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
pub fn autofrettage_pressure_u(
    r_i: Measured<f64>,
    r_o: Measured<f64>,
    c: Measured<f64>,
    sy: Measured<f64>,
    criterion: Criterion,
) -> Result<Uncertain<f64>, UncertainError> {
    Ok(autofrettage_pressure_propagate(
        &[r_i.value(), r_o.value(), c.value(), sy.value()],
        &[r_i.std_dev(), r_o.std_dev(), c.std_dev(), sy.std_dev()],
        None,
        criterion,
    )?
    .output)
}

/// The `_propagate` form of [`autofrettage_pressure`]: inputs `r_i, r_o, c, sy`.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
pub fn autofrettage_pressure_propagate(
    values: &[f64; 4],
    std_devs: &[f64; 4],
    correlation: Option<&[[f64; 4]; 4]>,
    criterion: Criterion,
) -> Result<Propagated<f64, 4>, UncertainError> {
    one(propagate::<4, 1>(
        &["r_i", "r_o", "c", "sy"],
        &[POS, POS, POS, POS],
        values,
        std_devs,
        correlation,
        &|v| ev_autofrettage(v, criterion),
    )?)
}

// ---------------------------------------------------------------- full yield

fn ev_full(v: &[f64; 3], crit: Criterion) -> Result<Ev<3, 1>, Error> {
    let [ri, ro, sy] = *v;
    need_pos(ri, "r_i")?;
    need_pos(ro, "r_o")?;
    need_pos(sy, "sy")?;
    if ri >= ro {
        return Err(Error::OutOfRange { argument: "r_o" });
    }
    let p = Dual::k(2.0) * kd(crit) * Dual::var(sy, 2) * (Dual::var(ro, 1) / Dual::var(ri, 0)).ln();
    ev1(p, "r_o")
}

/// The pressure `2 k Sy ln(r_o/r_i)` in Pa at which the whole wall of a thick cylinder is plastic
/// (derived; elastic and perfectly plastic material). It is the limit of the ideal material, **not** a
/// burst pressure: a formula for the burst pressure of a real metal is a named gap (no public source was read).
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::limit::{full_yield_pressure, Criterion};
/// let p = full_yield_pressure(0.1, 0.2, 1.0, Criterion::Tresca).unwrap();
/// assert!((p - core::f64::consts::LN_2).abs() < 1e-12);
/// ```
pub fn full_yield_pressure(
    r_i: f64,
    r_o: f64,
    sy: f64,
    criterion: Criterion,
) -> Result<f64, Error> {
    Ok(ev_full(&[r_i, r_o, sy], criterion)?.v[0])
}

/// The `_u` form of [`full_yield_pressure`].
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
pub fn full_yield_pressure_u(
    r_i: Measured<f64>,
    r_o: Measured<f64>,
    sy: Measured<f64>,
    criterion: Criterion,
) -> Result<Uncertain<f64>, UncertainError> {
    Ok(full_yield_pressure_propagate(
        &[r_i.value(), r_o.value(), sy.value()],
        &[r_i.std_dev(), r_o.std_dev(), sy.std_dev()],
        None,
        criterion,
    )?
    .output)
}

/// The `_propagate` form of [`full_yield_pressure`]: inputs `r_i, r_o, sy`.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
pub fn full_yield_pressure_propagate(
    values: &[f64; 3],
    std_devs: &[f64; 3],
    correlation: Option<&[[f64; 3]; 3]>,
    criterion: Criterion,
) -> Result<Propagated<f64, 3>, UncertainError> {
    one(propagate::<3, 1>(
        &["r_i", "r_o", "sy"],
        &[POS, POS, POS],
        values,
        std_devs,
        correlation,
        &|v| ev_full(v, criterion),
    )?)
}

// ---------------------------------------------------------------- residual stresses

macro_rules! output_struct {
    ($(#[$m:meta])* $name:ident, $count:literal, [$($f:ident),+]) => {
        $(#[$m])*
        #[derive(Debug, Clone, Copy, PartialEq)]
        pub struct $name<T> {
            $(
                /// One output.
                pub $f: T,
            )+
        }
        impl<T: Copy> $name<T> {
            fn from_array(a: [T; $count]) -> Self {
                let mut it = a.into_iter();
                Self { $($f: it.next().unwrap_or(a[0]),)+ }
            }
        }
    };
}

output_struct!(
    /// Radial and hoop stress in Pa.
    RadialHoop,
    2,
    [radial, hoop]
);
output_struct!(
    /// Radial, hoop and axial stress in Pa.
    ThermalStresses,
    3,
    [radial, hoop, axial]
);

/// The residual stresses at one radius after autofrettage, and the check of reversed yielding at the bore.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AutofrettageResidual {
    /// Residual radial stress in Pa.
    pub radial: f64,
    /// Residual hoop stress in Pa.
    pub hoop: f64,
    /// True when the bore yields again in compression on unloading (the elastic unload is not valid then).
    pub bore_reyields: bool,
}

fn residual_dual(v: &[Dual<5>; 5], crit: Criterion) -> [Dual<5>; 2] {
    let [ri, ro, c, sy, r] = *v;
    let one = Dual::k(1.0);
    let y = Dual::k(2.0) * kd(crit) * sy; // flow stress in shear form: s_t - s_r in the plastic zone
    let pp = (one - c * c / (ro * ro)) / Dual::k(2.0) + (c / ri).ln(); // p / Y
    let p = y * pp;
    let (sr, st) = if r.v <= c.v {
        let sr = y * ((r / ri).ln() - pp);
        (sr, sr + y)
    } else {
        let h = y / Dual::k(2.0);
        (
            h * (c * c / (ro * ro) - c * c / (r * r)),
            h * (c * c / (ro * ro) + c * c / (r * r)),
        )
    };
    let f = p * ri * ri / (ro * ro - ri * ri);
    let ur = f * (one - ro * ro / (r * r));
    let ut = f * (one + ro * ro / (r * r));
    [sr - ur, st - ut]
}

fn ev_residual(v: &[f64; 5], crit: Criterion) -> Result<Ev<5, 2>, Error> {
    let [ri, ro, c, sy, r] = *v;
    check_radii(ri, ro, c)?;
    need_pos(sy, "sy")?;
    if !(r.is_finite() && r >= ri && r <= ro) {
        return Err(Error::OutOfRange { argument: "r" });
    }
    let d = [
        Dual::<5>::var(ri, 0),
        Dual::var(ro, 1),
        Dual::var(c, 2),
        Dual::var(sy, 3),
        Dual::var(r, 4),
    ];
    let out = residual_dual(&d, crit);
    let mut e = Ev::<5, 2>::new();
    for k in 0..2 {
        e.v[k] = out[k].v;
        e.g[k] = out[k].d;
    }
    finite_ev(e, "r")
}

/// The residual radial and hoop stress in Pa at radius `r` after autofrettage to the radius `c` and
/// release of the pressure (derived): the elastic-plastic stresses at the pressure of
/// [`autofrettage_pressure`] minus the elastic (Lame) unload with the same pressure. The residual hoop force
/// over the wall is 0 and the residual radial stress is 0 at both faces.
///
/// `bore_reyields` is true when the unload takes the bore past `-Sy` in the sense of the criterion, that is
/// when `p > 2 k Sy (1 - r_i^2/r_o^2)`; the elastic unload is not valid then. Axial stress is not given.
/// Inputs as in [`autofrettage_pressure`], and `r_i <= r <= r_o`. The result is continuous at `r = c`; its
/// derivative with respect to `r` and `c` has a corner there.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::limit::{autofrettage_residual_stresses, Criterion};
/// let s = autofrettage_residual_stresses(0.1, 0.2, 0.15, 1.0, Criterion::Tresca, 0.1).unwrap();
/// assert!(s.hoop < 0.0 && !s.bore_reyields);
/// ```
pub fn autofrettage_residual_stresses(
    r_i: f64,
    r_o: f64,
    c: f64,
    sy: f64,
    criterion: Criterion,
    r: f64,
) -> Result<AutofrettageResidual, Error> {
    let e = ev_residual(&[r_i, r_o, c, sy, r], criterion)?;
    let p = autofrettage_pressure(r_i, r_o, c, sy, criterion)?;
    let limit = 2.0 * k_of(criterion) * sy * (1.0 - r_i * r_i / (r_o * r_o));
    Ok(AutofrettageResidual {
        radial: e.v[0],
        hoop: e.v[1],
        bore_reyields: p > limit,
    })
}

/// The `_u` form of [`autofrettage_residual_stresses`]: radial and hoop stress with their standard deviations.
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
pub fn autofrettage_residual_stresses_u(
    r_i: Measured<f64>,
    r_o: Measured<f64>,
    c: Measured<f64>,
    sy: Measured<f64>,
    criterion: Criterion,
    r: Measured<f64>,
) -> Result<RadialHoop<Field<f64>>, UncertainError> {
    Ok(autofrettage_residual_stresses_propagate(
        &[r_i.value(), r_o.value(), c.value(), sy.value(), r.value()],
        &[
            r_i.std_dev(),
            r_o.std_dev(),
            c.std_dev(),
            sy.std_dev(),
            r.std_dev(),
        ],
        None,
        criterion,
    )?
    .outputs)
}

/// The `_propagate` form of [`autofrettage_residual_stresses`]: inputs `r_i, r_o, c, sy, r`; one gradient
/// row for the radial and one for the hoop stress.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
pub fn autofrettage_residual_stresses_propagate(
    values: &[f64; 5],
    std_devs: &[f64; 5],
    correlation: Option<&[[f64; 5]; 5]>,
    criterion: Criterion,
) -> Result<PropagatedSet<RadialHoop<Field<f64>>, 5, 2>, UncertainError> {
    run_multi(
        &["r_i", "r_o", "c", "sy", "r"],
        &[POS; 5],
        values,
        std_devs,
        correlation,
        &|v| ev_residual(v, criterion),
        RadialHoop::from_array,
    )
}

// ---------------------------------------------------------------- thermal stress

fn ev_thermal(v: &[f64; 7]) -> Result<Ev<7, 3>, Error> {
    let [e, alpha, nu, ri, ro, dt, r] = *v;
    need_pos(e, "e")?;
    need_pos(alpha, "alpha")?;
    if !(nu.is_finite() && (-1.0..=0.5).contains(&nu)) {
        return Err(Error::OutOfRange { argument: "nu" });
    }
    need_pos(ri, "r_i")?;
    need_pos(ro, "r_o")?;
    if ri >= ro {
        return Err(Error::OutOfRange { argument: "r_o" });
    }
    if !dt.is_finite() {
        return Err(Error::OutOfRange { argument: "dt" });
    }
    if !(r.is_finite() && r >= ri && r <= ro) {
        return Err(Error::OutOfRange { argument: "r" });
    }
    let one = Dual::<7>::k(1.0);
    let two = Dual::k(2.0);
    let (e, alpha, nu, ri, ro, dt, r) = (
        Dual::var(e, 0),
        Dual::var(alpha, 1),
        Dual::var(nu, 2),
        Dual::var(ri, 3),
        Dual::var(ro, 4),
        Dual::var(dt, 5),
        Dual::var(r, 6),
    );
    let big_l = (ro / ri).ln();
    let k = e * alpha * dt / (two * (one - nu) * big_l);
    let m = ri * ri / (ro * ro - ri * ri);
    let lr = (ro / r).ln();
    let mut o = [Dual::k(0.0); 3];
    o[0] = k * (-lr - m * (one - ro * ro / (r * r)) * big_l);
    o[1] = k * (one - lr - m * (one + ro * ro / (r * r)) * big_l);
    o[2] = k * (one - two * lr - two * m * big_l);
    let mut ev = Ev::<7, 3>::new();
    for i in 0..3 {
        ev.v[i] = o[i].v;
        ev.g[i] = o[i].d;
    }
    finite_ev(ev, "r")
}

/// Thermal stresses in Pa at radius `r` of a long thick cylinder with free ends and a steady heat flow
/// (derived), with `dT = T_i - T_o` and `k = E alpha dT / (2 (1 - nu) ln(r_o/r_i))`:
/// `s_r = k (-ln(r_o/r) - m (1 - r_o^2/r^2) L)`, `s_t = k (1 - ln(r_o/r) - m (1 + r_o^2/r^2) L)`,
/// `s_z = k (1 - 2 ln(r_o/r) - 2 m L)`, `m = r_i^2/(r_o^2 - r_i^2)`, `L = ln(r_o/r_i)`.
///
/// Arguments: `e` in Pa, `alpha` in 1/K, `nu`, `r_i < r_o` and `r_i <= r <= r_o` in m, `dt` in K (any sign).
/// The material properties are constant.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::limit::thick_cylinder_thermal_stress;
/// let s = thick_cylinder_thermal_stress(200e9, 12e-6, 0.3, 0.1, 0.2, 50.0, 0.1).unwrap();
/// assert!(s.radial.abs() < 1e-3);
/// ```
pub fn thick_cylinder_thermal_stress(
    e: f64,
    alpha: f64,
    nu: f64,
    r_i: f64,
    r_o: f64,
    dt: f64,
    r: f64,
) -> Result<ThermalStresses<f64>, Error> {
    let o = ev_thermal(&[e, alpha, nu, r_i, r_o, dt, r])?;
    Ok(ThermalStresses {
        radial: o.v[0],
        hoop: o.v[1],
        axial: o.v[2],
    })
}

/// The `_u` form of [`thick_cylinder_thermal_stress`].
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
pub fn thick_cylinder_thermal_stress_u(
    e: Measured<f64>,
    alpha: Measured<f64>,
    nu: Measured<f64>,
    r_i: Measured<f64>,
    r_o: Measured<f64>,
    dt: Measured<f64>,
    r: Measured<f64>,
) -> Result<ThermalStresses<Field<f64>>, UncertainError> {
    let m = [e, alpha, nu, r_i, r_o, dt, r];
    Ok(thick_cylinder_thermal_stress_propagate(
        &m.map(|x| x.value()),
        &m.map(|x| x.std_dev()),
        None,
    )?
    .outputs)
}

/// The `_propagate` form of [`thick_cylinder_thermal_stress`]: inputs `e, alpha, nu, r_i, r_o, dt, r`;
/// one gradient row for each of the radial, hoop and axial stress.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
pub fn thick_cylinder_thermal_stress_propagate(
    values: &[f64; 7],
    std_devs: &[f64; 7],
    correlation: Option<&[[f64; 7]; 7]>,
) -> Result<PropagatedSet<ThermalStresses<Field<f64>>, 7, 3>, UncertainError> {
    run_multi(
        &["e", "alpha", "nu", "r_i", "r_o", "dt", "r"],
        &[POS, POS, NU, POS, POS, ANY, POS],
        values,
        std_devs,
        correlation,
        &ev_thermal,
        ThermalStresses::from_array,
    )
}
