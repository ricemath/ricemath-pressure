//! Thickness formulas for shells, heads, covers, openings and flange bolts, derived from mechanics.
//!
//! This is a calculation aid. It does not show that a vessel meets a code.
//!
//! Units are SI (m, Pa, N, m^2) and angles are in radians. `S` (argument `s`) is the largest permitted
//! stress in Pa and `E` (argument `e`) a weld efficiency above 0 and at most 1; both are arguments with
//! no default, and only their product `S E` is used. The corrosion allowance is not added: add it
//! to the result. Each formula is derived from equilibrium and the Lame solution or from membrane and thin
//! plate theory; no code of another library was read and no rule of a code is used.
//! Each formula has a function for the thickness from a pressure and a function for the pressure
//! from a thickness; an impossible pressure is an error.
//!
//! No function uses a setting, so there are no `_with` forms. Each function has the plain call, the `_u`
//! form and the `_propagate` form of `spec/uncertainty.md`; all derivatives are exact formulas. Thin plate
//! formulas are also in the library `ricemath-plates-shells`; they are written here again so that this
//! crate has no dependency on it.
//!
//! Open: a torispherical head needs a factor for the knuckle that has no public source here; it is not
//! in this module.
#![expect(
    clippy::many_single_char_names,
    clippy::similar_names,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]
#![expect(
    clippy::indexing_slicing,
    reason = "numeric kernels index fixed-size arrays and slices whose lengths the callers fix"
)]

use crate::cylinder::{
    Ev, INF, POS, PropagatedSet, finite_ev, need_fin, need_pos, propagate, run_multi,
};
use crate::error::Error;
use crate::exact;
use crate::uncertain::{Field, Measured, Propagated, Uncertain, UncertainError};
use core::f64::consts::{FRAC_PI_2, PI};

const NONNEG: (f64, f64) = (0.0, INF);
const EFF: (f64, f64) = (0.0, 1.0);
const ANGLE: (f64, f64) = (0.0, FRAC_PI_2);
const CLAMPED_K: f64 = exact::ratio(3, 4);
const FREE_K: f64 = exact::ratio(3, 8);
const TIE: f64 = 1e-12; // exact-ok: relative tolerance for equal candidates

/// The edge of a flat circular cover.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CoverEdge {
    /// The edge is clamped: the largest stress is `3 P a^2 / (4 t^2)` at the edge.
    Clamped,
    /// The edge turns freely (simply supported): the largest stress is `3 (3 + nu) P a^2 / (8 t^2)` at the centre.
    FreeTurning,
}

fn need_nonneg(x: f64, argument: &'static str) -> Result<(), Error> {
    if x.is_finite() && x >= 0.0 {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument })
    }
}

fn need_eff(e: f64) -> Result<(), Error> {
    if e.is_finite() && e > 0.0 && e <= 1.0 {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument: "e" })
    }
}

fn need_angle(a: f64) -> Result<(), Error> {
    if a.is_finite() && (0.0..FRAC_PI_2).contains(&a) {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument: "alpha" })
    }
}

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
    /// Membrane stresses of an ellipsoidal head in Pa: at the crown (the same in both directions), and
    /// at the equator along the meridian and around it (negative is compression).
    EllipsoidalHeadStresses,
    3,
    [crown, equator_meridian, equator_hoop]
);
output_struct!(
    /// Membrane stresses of a conical shell in Pa: around and along the meridian.
    ConicalShellStresses,
    2,
    [hoop, meridian]
);
output_struct!(
    /// The areas of an opening in m^2: removed, spare in the shell, spare in the nozzle, the extra area,
    /// the sum of the spare areas, and the difference (spare minus removed; 0 or more means balanced).
    OpeningBalance,
    6,
    [removed, shell, nozzle, extra, spare, difference]
);
output_struct!(
    /// Bolt loads in N and the bolt area in m^2: operating load, seating load, the larger one, and the
    /// area for the bolt stress.
    FlangeBoltLoads,
    4,
    [operating, seating, governing, bolt_area]
);

macro_rules! single_forms {
    ($plain:ident, $u:ident, $prop:ident, $n:literal, [$($a:ident),+], [$($e:ident: $et:ty),*],
     $eval:ident, $names:expr, $ranges:expr) => {
        #[doc = concat!("The `_u` form of [`", stringify!($plain), "`]: one `Measured` for each input, in the order of the plain call.\n\n# Errors\nThe errors of the plain call, and `BadStdDev`.")]
        pub fn $u($($a: Measured<f64>,)+ $($e: $et),*) -> Result<Uncertain<f64>, UncertainError> {
            Ok($prop(&[$($a.value()),+], &[$($a.std_dev()),+], None, $($e),*)?.output)
        }
        #[doc = concat!("The `_propagate` form of [`", stringify!($plain), "`]: values and standard deviations in the order of the plain call, an optional correlation matrix, and the gradient.\n\n# Errors\nThe errors of the plain call, `BadStdDev` and `BadCorrelation`.")]
        pub fn $prop(
            values: &[f64; $n],
            std_devs: &[f64; $n],
            correlation: Option<&[[f64; $n]; $n]>,
            $($e: $et),*
        ) -> Result<Propagated<f64, $n>, UncertainError> {
            let (out, grad) = propagate::<$n, 1>(
                &$names, &$ranges, values, std_devs, correlation, &|v| $eval(v, $($e),*),
            )?;
            match out[0] {
                Ok(output) => Ok(Propagated { output, gradient: grad[0] }),
                Err(u) => Err(UncertainError::Unavailable(u)),
            }
        }
    };
}

macro_rules! multi_forms {
    ($plain:ident, $u:ident, $prop:ident, $n:literal, $m:literal, $out:ident,
     [$($a:ident),+], $eval:ident, $names:expr, $ranges:expr) => {
        #[doc = concat!("The `_u` form of [`", stringify!($plain), "`]: one `Measured` for each input, in the order of the plain call.\n\n# Errors\nThe errors of the plain call, and `BadStdDev`.")]
        pub fn $u($($a: Measured<f64>),+) -> Result<$out<Field<f64>>, UncertainError> {
            Ok($prop(&[$($a.value()),+], &[$($a.std_dev()),+], None)?.outputs)
        }
        #[doc = concat!("The `_propagate` form of [`", stringify!($plain), "`]: values and standard deviations in the order of the plain call, an optional correlation matrix, and one gradient row for each output.\n\n# Errors\nThe errors of the plain call, `BadStdDev` and `BadCorrelation`.")]
        pub fn $prop(
            values: &[f64; $n],
            std_devs: &[f64; $n],
            correlation: Option<&[[f64; $n]; $n]>,
        ) -> Result<PropagatedSet<$out<Field<f64>>, $n, $m>, UncertainError> {
            run_multi(&$names, &$ranges, values, std_devs, correlation, &$eval, $out::from_array)
        }
    };
}

/// Forward result (thickness) of `f(x)` with `x = P / w` style inputs `[p, r, s, e]`.
fn forward(v: &[f64; 4], f: f64, dfdp: f64, dfdw: f64) -> Result<Ev<4, 1>, Error> {
    let [_, r, s, e] = *v;
    let mut o = Ev::<4, 1>::new();
    o.v[0] = r * f;
    o.g[0] = [r * dfdp, f, r * dfdw * e, r * dfdw * s];
    finite_ev(o, "p")
}

/// Inverse result (pressure) `P = w f(x)`, `x = t / r`, inputs `[t, r, s, e]`.
fn inverse(v: &[f64; 4], f: f64, dfdx: f64) -> Result<Ev<4, 1>, Error> {
    let [t, r, s, e] = *v;
    let w = s * e;
    let x = t / r;
    let mut o = Ev::<4, 1>::new();
    o.v[0] = w * f;
    o.g[0] = [w * dfdx / r, -x * w * dfdx / r, e * f, s * f];
    finite_ev(o, "t")
}

fn check_p_r_w(v: &[f64; 4], pname: &'static str) -> Result<f64, Error> {
    let [p, r, s, e] = *v;
    need_nonneg(p, pname)?;
    need_pos(r, "r")?;
    need_pos(s, "s")?;
    need_eff(e)?;
    Ok(s * e)
}

const PRSE: [&str; 4] = ["p", "r", "s", "e"];
const TRSE: [&str; 4] = ["t", "r", "s", "e"];
const PRSE_R: [(f64, f64); 4] = [NONNEG, POS, POS, EFF];

// ---------------------------------------------------------------- cylinder, hoop stress

fn ev_cyl_hoop_t(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    let w = check_p_r_w(v, "p")?;
    let p = v[0];
    if p >= w {
        return Err(Error::OutOfRange { argument: "p" });
    }
    let sq = libm::sqrt((w + p) / (w - p));
    // sqrt(u) - 1 = (u - 1) / (sqrt(u) + 1) keeps the digits for a small p / w.
    let f = 2.0 * p / ((w - p) * (sq + 1.0));
    let den = sq * (w - p) * (w - p);
    forward(v, f, w / den, -p / den)
}

fn ev_cyl_hoop_p(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    check_p_r_w(&[v[0], v[1], v[2], v[3]], "t")?;
    let x = v[0] / v[1];
    let y = x * (x + 2.0);
    inverse(
        v,
        y / (y + 2.0),
        2.0 * (2.0 * x + 2.0) / ((y + 2.0) * (y + 2.0)),
    )
}

/// Wall thickness `t` in m of a cylinder for the pressure `p`, so that the hoop stress of Lame at the
/// bore is `S E`: `t = R (sqrt((S E + P) / (S E - P)) - 1)`, with `R` the inner radius.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p` in Pa with `0 <= p < s e`, `r` in m (above 0), `s` in Pa (above 0), `e` above 0 and at most 1.
/// The form `2 P / ((S E - P) (sqrt(u) + 1))` is used, so a small `P / (S E)` keeps its digits. The
/// corrosion allowance is not added. The inverse is [`cylinder_pressure_hoop`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range, and for `p >= s e` (impossible pressure).
///
/// ```
/// use ricemath_pressure::thickness::cylinder_thickness_hoop;
/// let t = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap();
/// assert!((t - 8.59908266373e-3).abs() < 1e-12);
/// ```
pub fn cylinder_thickness_hoop(p: f64, r: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_cyl_hoop_t(&[p, r, s, e])?.v[0])
}
single_forms!(
    cylinder_thickness_hoop,
    cylinder_thickness_hoop_u,
    cylinder_thickness_hoop_propagate,
    4,
    [p, r, s, e],
    [],
    ev_cyl_hoop_t,
    PRSE,
    PRSE_R
);

/// Pressure `P` in Pa that a cylinder of inner radius `r` and wall `t` carries when the hoop stress of
/// Lame at the bore is `S E`: `P = S E x (x + 2) / (x^2 + 2 x + 2)` with `x = t / R`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `t`, `r` in m (`t >= 0`, `r > 0`), `s` in Pa, `e` in `(0, 1]`. The result is below `s e`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::{cylinder_pressure_hoop, cylinder_thickness_hoop};
/// let t = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap();
/// let p = cylinder_pressure_hoop(t, 0.5, 138e6, 0.85).unwrap();
/// assert!((p - 2e6).abs() < 1e-3);
/// ```
pub fn cylinder_pressure_hoop(t: f64, r: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_cyl_hoop_p(&[t, r, s, e])?.v[0])
}
single_forms!(
    cylinder_pressure_hoop,
    cylinder_pressure_hoop_u,
    cylinder_pressure_hoop_propagate,
    4,
    [t, r, s, e],
    [],
    ev_cyl_hoop_p,
    TRSE,
    PRSE_R
);

// ---------------------------------------------------------------- cylinder, axial stress

fn ev_cyl_axial_t(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    let w = check_p_r_w(v, "p")?;
    let p = v[0];
    let sq = libm::sqrt(1.0 + p / w);
    let f = (p / w) / (sq + 1.0);
    forward(v, f, 1.0 / (2.0 * sq * w), -p / (2.0 * sq * w * w))
}

fn ev_cyl_axial_p(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    check_p_r_w(&[v[0], v[1], v[2], v[3]], "t")?;
    let x = v[0] / v[1];
    inverse(v, x * (x + 2.0), 2.0 * x + 2.0)
}

/// Wall thickness `t` in m of a cylinder with closed ends, so that the axial stress at the bore is `S E`:
/// `t = R (sqrt(1 + P / (S E)) - 1)`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p` in Pa (0 or more, no upper limit), `r` in m, `s` in Pa, `e` in `(0, 1]`. The corrosion allowance is
/// not added. The inverse is [`cylinder_pressure_axial`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::cylinder_thickness_axial;
/// let t = cylinder_thickness_axial(2e6, 0.5, 138e6, 0.85).unwrap();
/// assert!((t - 4.24455831973e-3).abs() < 1e-12);
/// ```
pub fn cylinder_thickness_axial(p: f64, r: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_cyl_axial_t(&[p, r, s, e])?.v[0])
}
single_forms!(
    cylinder_thickness_axial,
    cylinder_thickness_axial_u,
    cylinder_thickness_axial_propagate,
    4,
    [p, r, s, e],
    [],
    ev_cyl_axial_t,
    PRSE,
    PRSE_R
);

/// Pressure `P` in Pa for a closed-end cylinder of inner radius `r` and wall `t`:
/// `P = S E x (x + 2)` with `x = t / R`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `t >= 0` and `r > 0` in m, `s` in Pa, `e` in `(0, 1]`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::cylinder_pressure_axial;
/// let p = cylinder_pressure_axial(4.24455831973e-3, 0.5, 138e6, 0.85).unwrap();
/// assert!((p - 2e6).abs() < 1.0);
/// ```
pub fn cylinder_pressure_axial(t: f64, r: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_cyl_axial_p(&[t, r, s, e])?.v[0])
}
single_forms!(
    cylinder_pressure_axial,
    cylinder_pressure_axial_u,
    cylinder_pressure_axial_propagate,
    4,
    [t, r, s, e],
    [],
    ev_cyl_axial_p,
    TRSE,
    PRSE_R
);

// ---------------------------------------------------------------- sphere

fn ev_sphere_t(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    let w = check_p_r_w(v, "p")?;
    let p = v[0];
    if p >= 2.0 * w {
        return Err(Error::OutOfRange { argument: "p" });
    }
    let q = 2.0 * w - p;
    let k = libm::cbrt(2.0 * (w + p) / q);
    // (c - 1) / (k^2 + k + 1) with c - 1 = 3 P / (2 S E - P): no loss of digits.
    let f = 3.0 * p / (q * (k * k + k + 1.0));
    let dfdc = 1.0 / (3.0 * k * k);
    forward(v, f, dfdc * 6.0 * w / (q * q), -dfdc * 6.0 * p / (q * q))
}

fn ev_sphere_p(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    check_p_r_w(&[v[0], v[1], v[2], v[3]], "t")?;
    let x = v[0] / v[1];
    let n = x * (x * x + 3.0 * x + 3.0);
    let d = (n + 3.0) * (n + 3.0);
    inverse(
        v,
        2.0 * n / (n + 3.0),
        6.0 / d * 3.0 * (1.0 + x) * (1.0 + x),
    )
}

/// Wall thickness `t` in m of a sphere or a hemispherical head, so that the hoop stress of the thick
/// sphere at the bore is `S E`: `(R_o / R)^3 = 2 (S E + P) / (2 S E - P)` and `t = R_o - R`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p` in Pa with `0 <= p < 2 s e`, `r` (inner radius) in m, `s` in Pa, `e` in `(0, 1]`. The corrosion
/// allowance is not added. The inverse is [`sphere_pressure`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range, and for `p >= 2 s e`.
///
/// ```
/// use ricemath_pressure::thickness::sphere_thickness;
/// let t = sphere_thickness(2e6, 0.5, 138e6, 0.85).unwrap();
/// assert!((t - 4.26278026775e-3).abs() < 1e-12);
/// ```
pub fn sphere_thickness(p: f64, r: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_sphere_t(&[p, r, s, e])?.v[0])
}
single_forms!(
    sphere_thickness,
    sphere_thickness_u,
    sphere_thickness_propagate,
    4,
    [p, r, s, e],
    [],
    ev_sphere_t,
    PRSE,
    PRSE_R
);

/// Pressure `P` in Pa for a sphere of inner radius `r` and wall `t`: `P = 2 S E n / (n + 3)` with
/// `x = t / R` and `n = x (x^2 + 3 x + 3)`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `t >= 0` and `r > 0` in m, `s` in Pa, `e` in `(0, 1]`. The result is below `2 s e`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::sphere_pressure;
/// let p = sphere_pressure(4.26278026775e-3, 0.5, 138e6, 0.85).unwrap();
/// assert!((p - 2e6).abs() < 1.0);
/// ```
pub fn sphere_pressure(t: f64, r: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_sphere_p(&[t, r, s, e])?.v[0])
}
single_forms!(
    sphere_pressure,
    sphere_pressure_u,
    sphere_pressure_propagate,
    4,
    [t, r, s, e],
    [],
    ev_sphere_p,
    TRSE,
    PRSE_R
);

// ---------------------------------------------------------------- ellipsoidal head

/// The largest stress in size for `P = 1`, `t = 1`: `m` and its derivatives for `a` and `b`; `tie` is
/// true when the two largest candidates are equal.
fn ell_max(a: f64, b: f64) -> (f64, f64, f64, bool) {
    let g = a - a * a * a / (2.0 * b * b);
    let sg = if g < 0.0 { -1.0 } else { 1.0 };
    let cand = [
        (a * a / (2.0 * b), a / b, -a * a / (2.0 * b * b)),
        (a / 2.0, 0.5, 0.0),
        (
            sg * g,
            sg * (1.0 - 3.0 * a * a / (2.0 * b * b)),
            sg * a * a * a / (b * b * b),
        ),
    ];
    let mut best = 0;
    for i in 1..3 {
        if cand[i].0 > cand[best].0 {
            best = i;
        }
    }
    let tie = (0..3).any(|i| i != best && (cand[best].0 - cand[i].0).abs() <= TIE * cand[best].0);
    (cand[best].0, cand[best].1, cand[best].2, tie)
}

fn check_head(p: f64, a: f64, b: f64) -> Result<(), Error> {
    need_nonneg(p, "p")?;
    need_pos(a, "a")?;
    need_pos(b, "b")
}

fn ev_ell_stress(v: &[f64; 4]) -> Result<Ev<4, 3>, Error> {
    let [p, a, b, t] = *v;
    check_head(p, a, b)?;
    need_pos(t, "t")?;
    let k = 1.0 - a * a / (2.0 * b * b);
    let mut o = Ev::<4, 3>::new();
    let crown = p * a * a / (2.0 * b * t);
    let mer = p * a / (2.0 * t);
    let hoop = p * a * k / t;
    o.v = [crown, mer, hoop];
    o.g[0] = [
        a * a / (2.0 * b * t),
        p * a / (b * t),
        -crown / b,
        -crown / t,
    ];
    o.g[1] = [a / (2.0 * t), p / (2.0 * t), 0.0, -mer / t];
    o.g[2] = [
        a * k / t,
        p / t * (1.0 - 3.0 * a * a / (2.0 * b * b)),
        p * a * a * a / (b * b * b * t),
        -hoop / t,
    ];
    finite_ev(o, "p")
}

/// Membrane stresses in Pa of an ellipsoidal head under the internal pressure `p` (half axes `a` around
/// the equator and `b` along the axis, wall `t`): at the crown `P a^2 / (2 b t)` in both directions; at
/// the equator `P a / (2 t)` along the meridian and `P a / t (1 - a^2 / (2 b^2))` around it.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p >= 0` in Pa; `a`, `b`, `t` in m, above 0. A negative value is compression. Bending near the joint to
/// the shell is not in these stresses. For `a = 2 b` the crown stress is `P a / t` and the equator hoop
/// stress is `-P a / t`; for `a = b` the head is a sphere.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::ellipsoidal_head_stresses;
/// let s = ellipsoidal_head_stresses(2e6, 0.5, 0.25, 0.01).unwrap();
/// assert!((s.crown - 1e8).abs() < 1.0 && (s.equator_hoop + 1e8).abs() < 1.0);
/// ```
pub fn ellipsoidal_head_stresses(
    p: f64,
    a: f64,
    b: f64,
    t: f64,
) -> Result<EllipsoidalHeadStresses<f64>, Error> {
    Ok(EllipsoidalHeadStresses::from_array(
        ev_ell_stress(&[p, a, b, t])?.v,
    ))
}
multi_forms!(
    ellipsoidal_head_stresses,
    ellipsoidal_head_stresses_u,
    ellipsoidal_head_stresses_propagate,
    4,
    3,
    EllipsoidalHeadStresses,
    [p, a, b, t],
    ev_ell_stress,
    ["p", "a", "b", "t"],
    [NONNEG, POS, POS, POS]
);

fn ev_ell_t(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    let [p, a, b, s, e] = *v;
    check_head(p, a, b)?;
    need_pos(s, "s")?;
    need_eff(e)?;
    let w = s * e;
    let (m, ma, mb, tie) = ell_max(a, b);
    let t = p * m / w;
    let mut o = Ev::<5, 1>::new();
    o.v[0] = t;
    o.g[0] = [m / w, p * ma / w, p * mb / w, -t / s, -t / e];
    if tie {
        o.na[0] = Some("the largest stress changes its place near this head shape");
    }
    finite_ev(o, "p")
}

fn ev_ell_p(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    let [t, a, b, s, e] = *v;
    need_nonneg(t, "t")?;
    check_head(0.0, a, b)?;
    need_pos(s, "s")?;
    need_eff(e)?;
    let w = s * e;
    let (m, ma, mb, tie) = ell_max(a, b);
    let p = w * t / m;
    let mut o = Ev::<5, 1>::new();
    o.v[0] = p;
    o.g[0] = [w / m, -p * ma / m, -p * mb / m, p / s, p / e];
    if tie {
        o.na[0] = Some("the largest stress changes its place near this head shape");
    }
    finite_ev(o, "t")
}

/// Wall thickness `t` in m of an ellipsoidal head so that the largest in size of the membrane stresses of
/// [`ellipsoidal_head_stresses`] is `S E`: `t = P m / (S E)`, `m` the largest of `a^2 / (2 b)`, `a / 2`
/// and `a |1 - a^2 / (2 b^2)|`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p >= 0` in Pa; `a`, `b` in m; `s` in Pa; `e` in `(0, 1]`. Bending near the joint is not in it, and
/// the corrosion allowance is not added. In the `_u` and `_propagate` forms, a head shape where two
/// stresses are equal in size gives `Unavailable` when an input has a standard deviation.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::ellipsoidal_head_thickness;
/// let t = ellipsoidal_head_thickness(2e6, 0.5, 0.25, 138e6, 0.85).unwrap();
/// assert!((t - 2e6 * 0.5 / (138e6 * 0.85)).abs() < 1e-12);
/// ```
pub fn ellipsoidal_head_thickness(p: f64, a: f64, b: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_ell_t(&[p, a, b, s, e])?.v[0])
}
single_forms!(
    ellipsoidal_head_thickness,
    ellipsoidal_head_thickness_u,
    ellipsoidal_head_thickness_propagate,
    5,
    [p, a, b, s, e],
    [],
    ev_ell_t,
    ["p", "a", "b", "s", "e"],
    [NONNEG, POS, POS, POS, EFF]
);

/// Pressure `P` in Pa for an ellipsoidal head of wall `t`: `P = S E t / m` (see [`ellipsoidal_head_thickness`]).
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `t >= 0`, `a`, `b` in m; `s` in Pa; `e` in `(0, 1]`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::ellipsoidal_head_pressure;
/// let p = ellipsoidal_head_pressure(0.01, 0.5, 0.25, 138e6, 0.85).unwrap();
/// assert!(p > 0.0);
/// ```
pub fn ellipsoidal_head_pressure(t: f64, a: f64, b: f64, s: f64, e: f64) -> Result<f64, Error> {
    Ok(ev_ell_p(&[t, a, b, s, e])?.v[0])
}
single_forms!(
    ellipsoidal_head_pressure,
    ellipsoidal_head_pressure_u,
    ellipsoidal_head_pressure_propagate,
    5,
    [t, a, b, s, e],
    [],
    ev_ell_p,
    ["t", "a", "b", "s", "e"],
    [NONNEG, POS, POS, POS, EFF]
);

// ---------------------------------------------------------------- conical shell

fn ev_cone_stress(v: &[f64; 4]) -> Result<Ev<4, 2>, Error> {
    let [p, r, t, al] = *v;
    need_nonneg(p, "p")?;
    need_pos(r, "r")?;
    need_pos(t, "t")?;
    need_angle(al)?;
    let c = libm::cos(al);
    let h = p * r / (t * c);
    let tn = libm::tan(al);
    let mut o = Ev::<4, 2>::new();
    o.v = [h, h / 2.0];
    o.g[0] = [r / (t * c), p / (t * c), -h / t, h * tn];
    o.g[1] = [
        r / (2.0 * t * c),
        p / (2.0 * t * c),
        -h / (2.0 * t),
        h * tn / 2.0,
    ];
    finite_ev(o, "alpha")
}

/// Membrane stresses in Pa of a conical shell under the internal pressure `p`: `P r / (t cos(alpha))`
/// around, and half of it along the meridian. `r` is the radius of the cone at the place, `t` the wall and
/// `alpha` the half angle of the cone in rad.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p >= 0`, `r > 0`, `t > 0`, `0 <= alpha < pi/2`. For `alpha = 0` the cone is a thin cylinder. Bending at the
/// joint to the cylinder is not in these stresses.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::conical_shell_stresses;
/// let s = conical_shell_stresses(2e6, 0.5, 0.01, 0.0).unwrap();
/// assert!((s.hoop - 1e8).abs() < 1e-3 && (s.meridian - 5e7).abs() < 1e-3);
/// ```
pub fn conical_shell_stresses(
    p: f64,
    r: f64,
    t: f64,
    alpha: f64,
) -> Result<ConicalShellStresses<f64>, Error> {
    Ok(ConicalShellStresses::from_array(
        ev_cone_stress(&[p, r, t, alpha])?.v,
    ))
}
multi_forms!(
    conical_shell_stresses,
    conical_shell_stresses_u,
    conical_shell_stresses_propagate,
    4,
    2,
    ConicalShellStresses,
    [p, r, t, alpha],
    ev_cone_stress,
    ["p", "r", "t", "alpha"],
    [NONNEG, POS, POS, ANGLE]
);

fn ev_cone_t(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    let [p, r, s, e, al] = *v;
    need_nonneg(p, "p")?;
    need_pos(r, "r")?;
    need_pos(s, "s")?;
    need_eff(e)?;
    need_angle(al)?;
    let c = libm::cos(al);
    let w = s * e;
    let t = p * r / (w * c);
    let mut o = Ev::<5, 1>::new();
    o.v[0] = t;
    o.g[0] = [r / (w * c), p / (w * c), -t / s, -t / e, t * libm::tan(al)];
    finite_ev(o, "p")
}

fn ev_cone_p(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    let [t, r, s, e, al] = *v;
    need_nonneg(t, "t")?;
    need_pos(r, "r")?;
    need_pos(s, "s")?;
    need_eff(e)?;
    need_angle(al)?;
    let c = libm::cos(al);
    let w = s * e;
    let p = w * t * c / r;
    let mut o = Ev::<5, 1>::new();
    o.v[0] = p;
    o.g[0] = [w * c / r, -p / r, p / s, p / e, -w * t * libm::sin(al) / r];
    finite_ev(o, "t")
}

/// Wall thickness `t` in m of a conical shell so that the hoop stress is `S E`: `t = P r / (S E cos(alpha))`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p >= 0` in Pa, `r` (radius of the cone at the place) in m, `s` in Pa, `e` in `(0, 1]`, `0 <= alpha < pi/2`
/// in rad. The corrosion allowance is not added. The inverse is [`conical_shell_pressure`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::conical_shell_thickness;
/// let t = conical_shell_thickness(2e6, 0.5, 138e6, 0.85, 0.0).unwrap();
/// assert!((t - 2e6 * 0.5 / (138e6 * 0.85)).abs() < 1e-15);
/// ```
pub fn conical_shell_thickness(p: f64, r: f64, s: f64, e: f64, alpha: f64) -> Result<f64, Error> {
    Ok(ev_cone_t(&[p, r, s, e, alpha])?.v[0])
}
single_forms!(
    conical_shell_thickness,
    conical_shell_thickness_u,
    conical_shell_thickness_propagate,
    5,
    [p, r, s, e, alpha],
    [],
    ev_cone_t,
    ["p", "r", "s", "e", "alpha"],
    [NONNEG, POS, POS, EFF, ANGLE]
);

/// Pressure `P` in Pa of a conical shell of wall `t`: `P = S E t cos(alpha) / r`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `t >= 0`, `r` in m, `s` in Pa, `e` in `(0, 1]`, `0 <= alpha < pi/2`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::conical_shell_pressure;
/// let p = conical_shell_pressure(0.01, 0.5, 138e6, 0.85, 0.0).unwrap();
/// assert!((p - 138e6 * 0.85 * 0.02).abs() < 1e-6);
/// ```
pub fn conical_shell_pressure(t: f64, r: f64, s: f64, e: f64, alpha: f64) -> Result<f64, Error> {
    Ok(ev_cone_p(&[t, r, s, e, alpha])?.v[0])
}
single_forms!(
    conical_shell_pressure,
    conical_shell_pressure_u,
    conical_shell_pressure_propagate,
    5,
    [t, r, s, e, alpha],
    [],
    ev_cone_p,
    ["t", "r", "s", "e", "alpha"],
    [NONNEG, POS, POS, EFF, ANGLE]
);

// ---------------------------------------------------------------- flat circular cover

fn cover_k(edge: CoverEdge, nu: f64) -> Result<(f64, f64), Error> {
    if !(nu.is_finite() && (-1.0..=0.5).contains(&nu)) {
        return Err(Error::OutOfRange { argument: "nu" });
    }
    Ok(match edge {
        CoverEdge::Clamped => (CLAMPED_K, 0.0),
        CoverEdge::FreeTurning => (FREE_K * (3.0 + nu), FREE_K),
    })
}

fn ev_cover_t(v: &[f64; 5], edge: CoverEdge) -> Result<Ev<5, 1>, Error> {
    let [p, a, s, e, nu] = *v;
    need_pos(p, "p")?;
    need_pos(a, "a")?;
    need_pos(s, "s")?;
    need_eff(e)?;
    let (k, dk) = cover_k(edge, nu)?;
    let w = s * e;
    let t = a * libm::sqrt(k * p / w);
    let mut o = Ev::<5, 1>::new();
    o.v[0] = t;
    o.g[0] = [
        t / (2.0 * p),
        t / a,
        -t / (2.0 * s),
        -t / (2.0 * e),
        t * dk / (2.0 * k),
    ];
    finite_ev(o, "p")
}

fn ev_cover_p(v: &[f64; 5], edge: CoverEdge) -> Result<Ev<5, 1>, Error> {
    let [t, a, s, e, nu] = *v;
    need_nonneg(t, "t")?;
    need_pos(a, "a")?;
    need_pos(s, "s")?;
    need_eff(e)?;
    let (k, dk) = cover_k(edge, nu)?;
    let w = s * e;
    let p = w * t * t / (k * a * a);
    let mut o = Ev::<5, 1>::new();
    o.v[0] = p;
    o.g[0] = [
        2.0 * w * t / (k * a * a),
        -2.0 * p / a,
        p / s,
        p / e,
        -p * dk / k,
    ];
    finite_ev(o, "t")
}

/// Thickness `t` in m of a flat circular cover of radius `a` under the pressure `p`, so that the largest
/// stress of thin plate theory is `S E`: `t = a sqrt(k P / (S E))` with `k = 3/4` for a clamped edge
/// (stress `3 P a^2 / (4 t^2)` at the edge) and `k = 3 (3 + nu) / 8` for a free-turning edge (stress
/// `3 (3 + nu) P a^2 / (8 t^2)` at the centre).
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `p > 0` in Pa, `a` in m, `s` in Pa, `e` in `(0, 1]`, `nu` in `[-1, 0.5]` (checked for both edges, used
/// for the free-turning edge only). The plate formulas are also in the library `ricemath-plates-shells`; this
/// crate has no dependency on it. The corrosion allowance is not added. The inverse is
/// [`flat_circular_cover_pressure`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range (`p = 0` too: the derivative is not finite).
///
/// ```
/// use ricemath_pressure::thickness::{flat_circular_cover_thickness, CoverEdge};
/// let t = flat_circular_cover_thickness(1e6, 0.3, 100e6, 1.0, 0.3, CoverEdge::Clamped).unwrap();
/// assert!((t - 0.3 * (0.75e6_f64 / 100e6).sqrt()).abs() < 1e-12);
/// ```
pub fn flat_circular_cover_thickness(
    p: f64,
    a: f64,
    s: f64,
    e: f64,
    nu: f64,
    edge: CoverEdge,
) -> Result<f64, Error> {
    Ok(ev_cover_t(&[p, a, s, e, nu], edge)?.v[0])
}
single_forms!(flat_circular_cover_thickness, flat_circular_cover_thickness_u, flat_circular_cover_thickness_propagate, 5, [p, a, s, e, nu], [edge: CoverEdge], ev_cover_t, ["p", "a", "s", "e", "nu"], [POS, POS, POS, EFF, (-1.0, 0.5)]);

/// Pressure `P` in Pa for a flat circular cover of wall `t`: `P = S E t^2 / (k a^2)` (see
/// [`flat_circular_cover_thickness`]).
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `t >= 0`, `a` in m, `s` in Pa, `e` in `(0, 1]`, `nu` in `[-1, 0.5]`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::{flat_circular_cover_pressure, CoverEdge};
/// let p = flat_circular_cover_pressure(0.03, 0.3, 100e6, 1.0, 0.3, CoverEdge::FreeTurning).unwrap();
/// assert!(p > 0.0);
/// ```
pub fn flat_circular_cover_pressure(
    t: f64,
    a: f64,
    s: f64,
    e: f64,
    nu: f64,
    edge: CoverEdge,
) -> Result<f64, Error> {
    Ok(ev_cover_p(&[t, a, s, e, nu], edge)?.v[0])
}
single_forms!(flat_circular_cover_pressure, flat_circular_cover_pressure_u, flat_circular_cover_pressure_propagate, 5, [t, a, s, e, nu], [edge: CoverEdge], ev_cover_p, ["t", "a", "s", "e", "nu"], [NONNEG, POS, POS, EFF, (-1.0, 0.5)]);

// ---------------------------------------------------------------- opening area balance

fn ev_opening(v: &[f64; 8]) -> Result<Ev<8, 6>, Error> {
    let [d, t_r, t, width, t_n, t_rn, height, extra] = *v;
    need_pos(d, "d")?;
    need_nonneg(t_r, "t_r")?;
    need_pos(t, "t")?;
    need_fin(width, "width")?;
    if width <= d {
        return Err(Error::OutOfRange { argument: "width" });
    }
    need_nonneg(t_n, "t_n")?;
    need_nonneg(t_rn, "t_rn")?;
    need_nonneg(height, "height")?;
    need_nonneg(extra, "extra")?;
    let mut o = Ev::<8, 6>::new();
    // Index: 0 d, 1 t_r, 2 t, 3 width, 4 t_n, 5 t_rn, 6 height, 7 extra.
    o.v[0] = d * t_r;
    o.g[0][0] = t_r;
    o.g[0][1] = d;
    let ds = t - t_r;
    let dn = t_n - t_rn;
    if ds > 0.0 {
        o.v[1] = (width - d) * ds;
        o.g[1][0] = -ds;
        o.g[1][1] = -(width - d);
        o.g[1][2] = width - d;
        o.g[1][3] = ds;
    }
    if dn > 0.0 {
        o.v[2] = 2.0 * height * dn;
        o.g[2][4] = 2.0 * height;
        o.g[2][5] = -2.0 * height;
        o.g[2][6] = 2.0 * dn;
    }
    o.v[3] = extra;
    o.g[3][7] = 1.0;
    o.v[4] = o.v[1] + o.v[2] + o.v[3];
    o.v[5] = o.v[4] - o.v[0];
    for i in 0..8 {
        o.g[4][i] = o.g[1][i] + o.g[2][i] + o.g[3][i];
        o.g[5][i] = o.g[4][i] - o.g[0][i];
    }
    let reason = "a spare area is 0 at this thickness and has no single derivative";
    if ds == 0.0 {
        o.na[1] = Some(reason);
        o.na[4] = Some(reason);
        o.na[5] = Some(reason);
    }
    if dn == 0.0 {
        o.na[2] = Some(reason);
        o.na[4] = Some(reason);
        o.na[5] = Some(reason);
    }
    finite_ev(o, "d")
}

/// The area balance of an opening, in m^2: the area `d t_r` that the hole removes, the spare area in
/// the shell `(width - d) (t - t_r)`, the spare area in the nozzle `2 height (t_n - t_rn)`, the extra
/// areas, their sum and the difference (spare minus removed). The difference is 0 or more when the
/// spare area replaces the removed area.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `d` hole diameter, `t_r` thickness that the shell needs, `t` thickness of the shell, `width` width of
/// the zone of the shell (above `d`), `t_n` thickness of the nozzle, `t_rn` thickness that the nozzle
/// needs, `height` height of the zone of the nozzle, `extra` other areas; all in m (areas in m^2). A spare
/// thickness below 0 counts as 0 spare area. Width and height of the zone are arguments of the caller.
///
/// # Errors
/// `OutOfRange` for an argument outside its range (`width <= d` too).
///
/// ```
/// use ricemath_pressure::thickness::opening_area_balance;
/// let b = opening_area_balance(0.1, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 0.0).unwrap();
/// assert!((b.removed - 1e-3).abs() < 1e-15 && b.difference > 0.0);
/// ```
pub fn opening_area_balance(
    d: f64,
    t_r: f64,
    t: f64,
    width: f64,
    t_n: f64,
    t_rn: f64,
    height: f64,
    extra: f64,
) -> Result<OpeningBalance<f64>, Error> {
    Ok(OpeningBalance::from_array(
        ev_opening(&[d, t_r, t, width, t_n, t_rn, height, extra])?.v,
    ))
}
multi_forms!(
    opening_area_balance,
    opening_area_balance_u,
    opening_area_balance_propagate,
    8,
    6,
    OpeningBalance,
    [d, t_r, t, width, t_n, t_rn, height, extra],
    ev_opening,
    ["d", "t_r", "t", "width", "t_n", "t_rn", "height", "extra"],
    [POS, NONNEG, POS, POS, NONNEG, NONNEG, NONNEG, NONNEG]
);

// ---------------------------------------------------------------- flange bolts

fn ev_bolts(v: &[f64; 6]) -> Result<Ev<6, 4>, Error> {
    let [g, b, p, so, ss, sb] = *v;
    need_pos(g, "g")?;
    need_pos(b, "b")?;
    need_nonneg(p, "p")?;
    need_nonneg(so, "gasket_stress_operation")?;
    need_nonneg(ss, "gasket_stress_seating")?;
    need_pos(sb, "bolt_stress")?;
    let q = exact::ratio(1, 4) * PI;
    let mut o = Ev::<6, 4>::new();
    let op = q * g * g * p + PI * b * g * so;
    let se = PI * b * g * ss;
    o.v[0] = op;
    o.g[0] = [
        2.0 * q * g * p + PI * b * so,
        PI * g * so,
        q * g * g,
        PI * b * g,
        0.0,
        0.0,
    ];
    o.v[1] = se;
    o.g[1] = [PI * b * ss, PI * g * ss, 0.0, 0.0, PI * b * g, 0.0];
    let first = op >= se;
    let gov = if first { op } else { se };
    o.v[2] = gov;
    o.g[2] = if first { o.g[0] } else { o.g[1] };
    let area = gov / sb;
    o.v[3] = area;
    for i in 0..5 {
        o.g[3][i] = o.g[2][i] / sb;
    }
    o.g[3][5] = -area / sb;
    if (op - se).abs() <= TIE * gov {
        let reason = "the operating and the seating load are equal here";
        o.na[2] = Some(reason);
        o.na[3] = Some(reason);
    }
    finite_ev(o, "g")
}

/// Bolt loads of a gasketed flange in N, from the balance of forces: operating load
/// `pi/4 G^2 P + pi b G s_op`, seating load `pi b G s_seat`, the larger one, and the bolt area in m^2
/// for the bolt stress `bolt_stress`: `larger / bolt_stress`.
///
/// This is a calculation aid. It does not show that a vessel meets a code.
///
/// `g` diameter of the gasket reaction in m, `b` effective width of the gasket in m, `p` pressure in Pa
/// (0 or more), `gasket_stress_operation` and `gasket_stress_seating` in Pa (0 or more, arguments of the
/// caller), `bolt_stress` in Pa (above 0).
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::thickness::flange_bolt_loads;
/// let l = flange_bolt_loads(0.5, 0.01, 2e6, 20e6, 40e6, 150e6).unwrap();
/// assert!(l.governing >= l.operating && l.governing >= l.seating);
/// ```
pub fn flange_bolt_loads(
    g: f64,
    b: f64,
    p: f64,
    gasket_stress_operation: f64,
    gasket_stress_seating: f64,
    bolt_stress: f64,
) -> Result<FlangeBoltLoads<f64>, Error> {
    Ok(FlangeBoltLoads::from_array(
        ev_bolts(&[
            g,
            b,
            p,
            gasket_stress_operation,
            gasket_stress_seating,
            bolt_stress,
        ])?
        .v,
    ))
}
multi_forms!(
    flange_bolt_loads,
    flange_bolt_loads_u,
    flange_bolt_loads_propagate,
    6,
    4,
    FlangeBoltLoads,
    [
        g,
        b,
        p,
        gasket_stress_operation,
        gasket_stress_seating,
        bolt_stress
    ],
    ev_bolts,
    [
        "g",
        "b",
        "p",
        "gasket_stress_operation",
        "gasket_stress_seating",
        "bolt_stress"
    ],
    [POS, POS, NONNEG, NONNEG, NONNEG, POS]
);
