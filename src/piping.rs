//! Pipe wall thickness, pipe stresses and vessels on two saddles, derived from mechanics.
//!
//! This is a calculation aid. It does not show that a piping system or a vessel meets a code.
//!
//! Units are SI (m, Pa, N, N m, m^2, m^3). No equation of a paid piping code is used and no table of
//! stress intensification factors is in the library: the factors `i_in` and `i_out` are arguments.
//! The pipe wall formula comes from the Lame hoop stress at the bore. The stress forms come from
//! the stress state of axial, bending and torsion stress (twice the largest shear stress). The saddle
//! formulas come from the statics of a beam; the shear and longitudinal stress formulas are those of
//! a thin round tube.
//!
//! No function uses a setting, so there are no `_with` forms. Each function has the plain call, the `_u`
//! form and the `_propagate` form of `spec/uncertainty.md`; all derivatives are exact formulas.
//!
//! Open (named gaps, no function): the factors of the known two-saddle method for a shell without
//! stiffeners, the stress at the saddle horn, the equation of a paid piping code with its Y factor, and a
//! flexibility analysis. No public source was read for them.
#![allow(
    clippy::too_many_arguments,
    clippy::many_single_char_names,
    clippy::similar_names,
    clippy::type_complexity,
    clippy::missing_errors_doc,
    clippy::float_cmp,
    clippy::doc_markdown,
    clippy::must_use_candidate
)]

use crate::cylinder::{ANY, Ev, INF, POS, PropagatedSet, finite_ev, need_fin, need_pos, propagate, run_multi};
use crate::error::Error;
use crate::uncertain::{Field, Measured, Propagated, Uncertain, UncertainError};
use core::f64::consts::PI;

const NONNEG: (f64, f64) = (0.0, INF);
const FRAC: (f64, f64) = (0.0, 1.0);
const ZERO_ROOT: &str = "the derivative of a square root or an absolute value at 0 is not finite";

fn need_nonneg(x: f64, argument: &'static str) -> Result<(), Error> {
    if x.is_finite() && x >= 0.0 {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument })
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
    /// The result of the sustained stress check: the ratio `s_l / s_h` (no unit) and the margin
    /// `s_h - s_l` in Pa.
    SustainedCheck,
    2,
    [ratio, margin]
);
output_struct!(
    /// The bending moments of a vessel on two saddles in N m: at midspan (positive) and at the saddle.
    SaddleMoments,
    2,
    [midspan, saddle]
);

macro_rules! single_forms {
    ($plain:ident, $u:ident, $prop:ident, $n:literal, [$($a:ident),+], $eval:ident, $names:expr, $ranges:expr) => {
        #[doc = concat!("The `_u` form of [`", stringify!($plain), "`]: one `Measured` for each input, in the order of the plain call.\n\n# Errors\nThe errors of the plain call, and `BadStdDev`.")]
        pub fn $u($($a: Measured<f64>),+) -> Result<Uncertain<f64>, UncertainError> {
            Ok($prop(&[$($a.value()),+], &[$($a.std_dev()),+], None)?.output)
        }
        #[doc = concat!("The `_propagate` form of [`", stringify!($plain), "`]: values and standard deviations in the order of the plain call, an optional correlation matrix, and the gradient.\n\n# Errors\nThe errors of the plain call, `BadStdDev` and `BadCorrelation`.")]
        pub fn $prop(
            values: &[f64; $n],
            std_devs: &[f64; $n],
            correlation: Option<&[[f64; $n]; $n]>,
        ) -> Result<Propagated<f64, $n>, UncertainError> {
            let (out, grad) = propagate::<$n, 1>(
                &$names, &$ranges, values, std_devs, correlation, &|v| $eval(v),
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

// ---------------------------------------------------------------- wall thickness

fn check_pds(v: &[f64; 3], first: &'static str) -> Result<(), Error> {
    need_nonneg(v[0], first)?;
    need_pos(v[1], "d_o")?;
    need_pos(v[2], "s")
}

fn ev_thickness(v: &[f64; 3]) -> Result<Ev<3, 1>, Error> {
    check_pds(v, "p")?;
    let [p, d, s] = *v;
    if p >= s {
        return Err(Error::OutOfRange { argument: "p" });
    }
    let r = libm::sqrt((s - p) / (s + p));
    let q = (s + p) * (s + p) * r;
    let mut o = Ev::<3, 1>::new();
    // 1 - r = 2 p / ((s + p) (1 + r)) keeps the digits for a small p / s.
    o.v[0] = d * p / ((s + p) * (1.0 + r));
    o.g[0] = [d * s / (2.0 * q), (1.0 - r) / 2.0, -d * p / (2.0 * q)];
    finite_ev(o, "p")
}

/// Wall thickness `t` in m of a straight pipe under the internal pressure `p`, so that the hoop stress of
/// Lame at the bore is `s`, from the outer diameter: `t = d_o / 2 (1 - sqrt((s - p) / (s + p)))`.
///
/// This is a calculation aid. It does not show that a pipe meets a code.
///
/// `p` in Pa with `0 <= p < s`, `d_o` in m (above 0), `s` in Pa (above 0). The allowances are not
/// added: see [`pipe_thickness_with_allowances`]. The inverse is [`pipe_pressure_from_thickness`]. The
/// simple form [`pipe_pressure_thickness_simple`] is `p d_o / (2 s)`; it is too large by the relative
/// amount `p / (2 s)` to first order in `p / s` (about 1.8 % at `p / s = 0.036`).
///
/// # Errors
/// `OutOfRange` for an argument outside its range, and for `p >= s` (impossible pressure).
///
/// ```
/// use ricemath_pressure::piping::pipe_pressure_thickness;
/// let t = pipe_pressure_thickness(5e6, 0.2191, 138e6).unwrap();
/// assert!((t - 3.89983402791e-3).abs() < 1e-12);
/// ```
pub fn pipe_pressure_thickness(p: f64, d_o: f64, s: f64) -> Result<f64, Error> {
    Ok(ev_thickness(&[p, d_o, s])?.v[0])
}
single_forms!(
    pipe_pressure_thickness,
    pipe_pressure_thickness_u,
    pipe_pressure_thickness_propagate,
    3,
    [p, d_o, s],
    ev_thickness,
    ["p", "d_o", "s"],
    [NONNEG, POS, POS]
);

fn ev_simple(v: &[f64; 3]) -> Result<Ev<3, 1>, Error> {
    check_pds(v, "p")?;
    let [p, d, s] = *v;
    let mut o = Ev::<3, 1>::new();
    o.v[0] = p * d / (2.0 * s);
    o.g[0] = [d / (2.0 * s), p / (2.0 * s), -p * d / (2.0 * s * s)];
    finite_ev(o, "p")
}

/// The simple form of the wall thickness in m: `t = p d_o / (2 s)`.
///
/// This is the first order of [`pipe_pressure_thickness`] in `p / s`. Its relative error is about
/// `p / (2 s)` (the result is too large); for `p / s = 0.036` it is 1.8 %.
///
/// `p` in Pa (0 or more), `d_o` in m, `s` in Pa. No upper limit for `p`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::pipe_pressure_thickness_simple;
/// let t = pipe_pressure_thickness_simple(5e6, 0.2191, 138e6).unwrap();
/// assert!((t - 3.96920289855e-3).abs() < 1e-12);
/// ```
pub fn pipe_pressure_thickness_simple(p: f64, d_o: f64, s: f64) -> Result<f64, Error> {
    Ok(ev_simple(&[p, d_o, s])?.v[0])
}
single_forms!(
    pipe_pressure_thickness_simple,
    pipe_pressure_thickness_simple_u,
    pipe_pressure_thickness_simple_propagate,
    3,
    [p, d_o, s],
    ev_simple,
    ["p", "d_o", "s"],
    [NONNEG, POS, POS]
);

fn ev_pressure(v: &[f64; 3]) -> Result<Ev<3, 1>, Error> {
    check_pds(v, "t")?;
    let [t, d, s] = *v;
    if 2.0 * t >= d {
        return Err(Error::OutOfRange { argument: "t" });
    }
    let u = 2.0 * t / d;
    let x = 1.0 - u;
    let y = x * x;
    let w = (1.0 + y) * (1.0 + y);
    let mut o = Ev::<3, 1>::new();
    o.v[0] = s * u * (2.0 - u) / (1.0 + y);
    let du = 4.0 * s * x / w;
    o.g[0] = [du * 2.0 / d, -du * 2.0 * t / (d * d), (1.0 - y) / (1.0 + y)];
    finite_ev(o, "t")
}

/// Pressure `p` in Pa that a straight pipe of outer diameter `d_o` and wall `t` carries when the hoop
/// stress of Lame at the bore is `s`: `p = s (1 - x^2) / (1 + x^2)` with `x = 1 - 2 t / d_o`.
///
/// `t` in m with `0 <= t < d_o / 2`, `d_o` in m, `s` in Pa. The result is below `s`. This is the inverse
/// of [`pipe_pressure_thickness`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::{pipe_pressure_from_thickness, pipe_pressure_thickness};
/// let t = pipe_pressure_thickness(5e6, 0.2191, 138e6).unwrap();
/// let p = pipe_pressure_from_thickness(t, 0.2191, 138e6).unwrap();
/// assert!((p - 5e6).abs() < 1e-3);
/// ```
pub fn pipe_pressure_from_thickness(t: f64, d_o: f64, s: f64) -> Result<f64, Error> {
    Ok(ev_pressure(&[t, d_o, s])?.v[0])
}
single_forms!(
    pipe_pressure_from_thickness,
    pipe_pressure_from_thickness_u,
    pipe_pressure_from_thickness_propagate,
    3,
    [t, d_o, s],
    ev_pressure,
    ["t", "d_o", "s"],
    [NONNEG, POS, POS]
);

fn ev_allow(v: &[f64; 2]) -> Result<Ev<2, 1>, Error> {
    need_nonneg(v[0], "t")?;
    need_nonneg(v[1], "c")?;
    let mut o = Ev::<2, 1>::new();
    o.v[0] = v[0] + v[1];
    o.g[0] = [1.0, 1.0];
    finite_ev(o, "t")
}

/// The wall thickness in m with the allowances `c` (corrosion, erosion, thread depth) added: `t + c`.
///
/// `t` and `c` in m, each 0 or more.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::pipe_thickness_with_allowances;
/// assert_eq!(pipe_thickness_with_allowances(3.9e-3, 1.5e-3).unwrap(), 3.9e-3 + 1.5e-3);
/// ```
pub fn pipe_thickness_with_allowances(t: f64, c: f64) -> Result<f64, Error> {
    Ok(ev_allow(&[t, c])?.v[0])
}
single_forms!(
    pipe_thickness_with_allowances,
    pipe_thickness_with_allowances_u,
    pipe_thickness_with_allowances_propagate,
    2,
    [t, c],
    ev_allow,
    ["t", "c"],
    [NONNEG, NONNEG]
);

fn ev_order(v: &[f64; 2]) -> Result<Ev<2, 1>, Error> {
    need_nonneg(v[0], "t_m")?;
    if !(v[1].is_finite() && (0.0..1.0).contains(&v[1])) {
        return Err(Error::OutOfRange { argument: "tol" });
    }
    let k = 1.0 - v[1];
    let mut o = Ev::<2, 1>::new();
    o.v[0] = v[0] / k;
    o.g[0] = [1.0 / k, v[0] / (k * k)];
    finite_ev(o, "t_m")
}

/// The nominal thickness in m to order, so that the thinnest wall that the mill tolerance `tol` allows
/// is still `t_m`: `t_m / (1 - tol)`.
///
/// `t_m` in m (0 or more, the minimum thickness with the allowances), `tol` the fraction of the nominal
/// wall that is allowed under (`0 <= tol < 1`).
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::pipe_order_thickness;
/// let t = pipe_order_thickness(5.0e-3, 0.125).unwrap();
/// assert!((t - 5.0e-3 / 0.875).abs() < 1e-15);
/// ```
pub fn pipe_order_thickness(t_m: f64, tol: f64) -> Result<f64, Error> {
    Ok(ev_order(&[t_m, tol])?.v[0])
}
single_forms!(
    pipe_order_thickness,
    pipe_order_thickness_u,
    pipe_order_thickness_propagate,
    2,
    [t_m, tol],
    ev_order,
    ["t_m", "tol"],
    [NONNEG, FRAC]
);

// ---------------------------------------------------------------- stress forms

/// Value and gradient `(value, [d/dm_in, d/dm_out, d/di_in, d/di_out, d/dz])` of the bending stress.
/// The flag is true when the radicand is 0.
fn bend_parts(m_in: f64, m_out: f64, i_in: f64, i_out: f64, z: f64) -> (f64, [f64; 5], bool) {
    let a = i_in * m_in;
    let b = i_out * m_out;
    let rad = libm::sqrt(a * a + b * b);
    if rad == 0.0 {
        return (0.0, [0.0; 5], true);
    }
    let s = rad / z;
    (
        s,
        [
            a * i_in / (rad * z),
            b * i_out / (rad * z),
            a * m_in / (rad * z),
            b * m_out / (rad * z),
            -s / z,
        ],
        false,
    )
}

fn check_bend(v: &[f64; 5]) -> Result<(), Error> {
    need_fin(v[0], "m_in")?;
    need_fin(v[1], "m_out")?;
    need_nonneg(v[2], "i_in")?;
    need_nonneg(v[3], "i_out")?;
    need_pos(v[4], "z")
}

fn ev_bend(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    check_bend(v)?;
    let (s, g, zero) = bend_parts(v[0], v[1], v[2], v[3], v[4]);
    let mut o = Ev::<5, 1>::new();
    o.v[0] = s;
    o.g[0] = g;
    if zero {
        o.na[0] = Some(ZERO_ROOT);
    }
    finite_ev(o, "m_in")
}

/// Bending stress `S_b` in Pa of a pipe section from the in-plane moment `m_in` and the out-of-plane
/// moment `m_out` (N m), with the factors `i_in` and `i_out` and the section modulus `z` (m^3):
/// `S_b = sqrt((i_in m_in)^2 + (i_out m_out)^2) / z`.
///
/// The factors are arguments (0 or more); no table is in the library. Equal factors `i` give `i M / z`
/// with `M` the resultant moment. At a zero radicand the `_u` form is `Unavailable` when an input has a
/// standard deviation.
///
/// # Errors
/// `OutOfRange` for an argument outside its range (`z > 0`, factors 0 or more, finite moments).
///
/// ```
/// use ricemath_pressure::piping::pipe_bending_stress;
/// let s = pipe_bending_stress(3000.0, 4000.0, 1.0, 1.0, 1e-4).unwrap();
/// assert!((s - 5e7).abs() < 1e-6);
/// ```
pub fn pipe_bending_stress(m_in: f64, m_out: f64, i_in: f64, i_out: f64, z: f64) -> Result<f64, Error> {
    Ok(ev_bend(&[m_in, m_out, i_in, i_out, z])?.v[0])
}
single_forms!(
    pipe_bending_stress,
    pipe_bending_stress_u,
    pipe_bending_stress_propagate,
    5,
    [m_in, m_out, i_in, i_out, z],
    ev_bend,
    ["m_in", "m_out", "i_in", "i_out", "z"],
    [ANY, ANY, NONNEG, NONNEG, POS]
);

fn ev_torsion(v: &[f64; 2]) -> Result<Ev<2, 1>, Error> {
    need_fin(v[0], "m_t")?;
    need_pos(v[1], "z")?;
    let mut o = Ev::<2, 1>::new();
    o.v[0] = v[0] / (2.0 * v[1]);
    o.g[0] = [1.0 / (2.0 * v[1]), -v[0] / (2.0 * v[1] * v[1])];
    finite_ev(o, "m_t")
}

/// Torsion stress in Pa of a pipe section: `M_t / (2 Z)`, with `m_t` in N m and `z` the section modulus
/// in m^3 (the polar modulus of a thin round tube is `2 Z`). The sign of `m_t` is kept.
///
/// # Errors
/// `OutOfRange` for a moment that is not finite or `z` that is not above 0.
///
/// ```
/// use ricemath_pressure::piping::pipe_torsion_stress;
/// assert!((pipe_torsion_stress(2000.0, 1e-4).unwrap() - 1e7).abs() < 1e-6);
/// ```
pub fn pipe_torsion_stress(m_t: f64, z: f64) -> Result<f64, Error> {
    Ok(ev_torsion(&[m_t, z])?.v[0])
}
single_forms!(
    pipe_torsion_stress,
    pipe_torsion_stress_u,
    pipe_torsion_stress_propagate,
    2,
    [m_t, z],
    ev_torsion,
    ["m_t", "z"],
    [ANY, POS]
);

/// Value and gradient `(value, [d/ds_a, d/ds_b, d/ds_t])` of `sqrt((|S_a| + S_b)^2 + 4 S_t^2)`.
/// The flag is true when the function has no finite single derivative here.
fn comb_parts(s_a: f64, s_b: f64, s_t: f64) -> (f64, [f64; 3], bool) {
    let u = s_a.abs() + s_b;
    let rad = libm::sqrt(u * u + 4.0 * s_t * s_t);
    if rad == 0.0 {
        return (0.0, [0.0; 3], true);
    }
    let sign = if s_a < 0.0 { -1.0 } else { 1.0 };
    (
        rad,
        [sign * u / rad, u / rad, 4.0 * s_t / rad],
        s_a == 0.0,
    )
}

fn ev_disp(v: &[f64; 3]) -> Result<Ev<3, 1>, Error> {
    need_fin(v[0], "s_a")?;
    need_nonneg(v[1], "s_b")?;
    need_fin(v[2], "s_t")?;
    let (s, g, na) = comb_parts(v[0], v[1], v[2]);
    let mut o = Ev::<3, 1>::new();
    o.v[0] = s;
    o.g[0] = g;
    if na {
        o.na[0] = Some(ZERO_ROOT);
    }
    finite_ev(o, "s_a")
}

/// The combined stress in Pa of an axial stress `s_a`, a bending stress `s_b` (0 or more) and a torsion
/// stress `s_t`: `sqrt((|S_a| + S_b)^2 + 4 S_t^2)`.
///
/// This is twice the largest shear stress of the stress state in which the axial and the bending stress
/// act together on the same fibre (their sum is the largest normal stress) and the torsion stress acts
/// as shear. The name `pipe_displacement_stress` follows the use for a stress range from a displacement.
/// At `s_a = 0` or at a zero result the `_u` form is `Unavailable` when an input has a standard deviation.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::pipe_displacement_stress;
/// let s = pipe_displacement_stress(-1e7, 2e7, 2e7).unwrap();
/// assert!((s - 5e7).abs() < 1e-6);
/// ```
pub fn pipe_displacement_stress(s_a: f64, s_b: f64, s_t: f64) -> Result<f64, Error> {
    Ok(ev_disp(&[s_a, s_b, s_t])?.v[0])
}
single_forms!(
    pipe_displacement_stress,
    pipe_displacement_stress_u,
    pipe_displacement_stress_propagate,
    3,
    [s_a, s_b, s_t],
    ev_disp,
    ["s_a", "s_b", "s_t"],
    [ANY, NONNEG, ANY]
);

fn ev_sustained(v: &[f64; 11]) -> Result<Ev<11, 1>, Error> {
    let [p, d, t, fa, mi, mo, mt, ii, io, area, z] = *v;
    need_nonneg(p, "p")?;
    need_pos(d, "d")?;
    need_pos(t, "t")?;
    need_fin(fa, "f_axial")?;
    check_bend(&[mi, mo, ii, io, z]).map_err(|e| match e {
        Error::OutOfRange { argument } => Error::OutOfRange { argument },
        other => other,
    })?;
    need_fin(mt, "m_t")?;
    need_pos(area, "area")?;
    if 2.0 * t >= d {
        return Err(Error::OutOfRange { argument: "t" });
    }
    let di = d - 2.0 * t;
    let sa = (fa + p * PI * di * di / 4.0) / area;
    let (sb, gb, zb) = bend_parts(mi, mo, ii, io, z);
    let st = mt / (2.0 * z);
    let (s, gc, nc) = comb_parts(sa, sb, st);
    let mut o = Ev::<11, 1>::new();
    o.v[0] = s;
    let dsa = [
        PI * di * di / (4.0 * area),
        p * PI * di / (2.0 * area) - 0.0,
        -p * PI * di / area,
        1.0 / area,
    ];
    let g = &mut o.g[0];
    g[0] = gc[0] * dsa[0];
    g[1] = gc[0] * dsa[1];
    g[2] = gc[0] * dsa[2];
    g[3] = gc[0] * dsa[3];
    g[4] = gc[1] * gb[0];
    g[5] = gc[1] * gb[1];
    g[6] = gc[2] / (2.0 * z);
    g[7] = gc[1] * gb[2];
    g[8] = gc[1] * gb[3];
    g[9] = -gc[0] * sa / area;
    g[10] = gc[1] * gb[4] - gc[2] * st / z;
    if nc || zb {
        o.na[0] = Some(ZERO_ROOT);
    }
    finite_ev(o, "p")
}

/// Sustained longitudinal stress `S_l` in Pa of a pipe section: the axial stress
/// `S_a = (F_a + P pi d_i^2 / 4) / A` with the bore `d_i = d - 2 t`, the bending stress of
/// [`pipe_bending_stress`] and the torsion stress of [`pipe_torsion_stress`], combined as in
/// [`pipe_displacement_stress`]. The pressure `p` is the gauge pressure, `d` the outer diameter and `t` the wall (m),
/// `f_axial` the axial force (N, tension positive), `area` the metal area (m^2) and `z` the section modulus (m^3).
///
/// Argument order: `p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range, among them `2 t >= d`.
///
/// ```
/// use ricemath_pressure::piping::pipe_sustained_stress;
/// let s = pipe_sustained_stress(0.0, 0.2, 0.01, 1e5, 0.0, 3e3, 2e3, 1.0, 1.0, 5e-3, 1e-4).unwrap();
/// assert!(s > 2e7);
/// ```
pub fn pipe_sustained_stress(
    p: f64,
    d: f64,
    t: f64,
    f_axial: f64,
    m_in: f64,
    m_out: f64,
    m_t: f64,
    i_in: f64,
    i_out: f64,
    area: f64,
    z: f64,
) -> Result<f64, Error> {
    Ok(ev_sustained(&[p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z])?.v[0])
}
single_forms!(
    pipe_sustained_stress,
    pipe_sustained_stress_u,
    pipe_sustained_stress_propagate,
    11,
    [p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z],
    ev_sustained,
    ["p", "d", "t", "f_axial", "m_in", "m_out", "m_t", "i_in", "i_out", "area", "z"],
    [NONNEG, POS, POS, ANY, ANY, ANY, ANY, NONNEG, NONNEG, POS, POS]
);

fn ev_check(v: &[f64; 2]) -> Result<Ev<2, 2>, Error> {
    need_nonneg(v[0], "s_l")?;
    need_pos(v[1], "s_h")?;
    let mut o = Ev::<2, 2>::new();
    o.v = [v[0] / v[1], v[1] - v[0]];
    o.g = [[1.0 / v[1], -v[0] / (v[1] * v[1])], [-1.0, 1.0]];
    finite_ev(o, "s_l")
}

/// The check of the sustained stress `s_l` against the permitted stress `s_h` (both in Pa): the ratio
/// `s_l / s_h` and the margin `s_h - s_l`. The ratio is at most 1 when the check passes.
///
/// # Errors
/// `OutOfRange` when `s_l < 0` or `s_h <= 0` or either is not finite.
///
/// ```
/// use ricemath_pressure::piping::pipe_sustained_check;
/// let c = pipe_sustained_check(90e6, 120e6).unwrap();
/// assert!((c.ratio - 0.75).abs() < 1e-15 && (c.margin - 30e6).abs() < 1e-6);
/// ```
pub fn pipe_sustained_check(s_l: f64, s_h: f64) -> Result<SustainedCheck<f64>, Error> {
    let o = ev_check(&[s_l, s_h])?;
    Ok(SustainedCheck::from_array(o.v))
}
multi_forms!(
    pipe_sustained_check,
    pipe_sustained_check_u,
    pipe_sustained_check_propagate,
    2,
    2,
    SustainedCheck,
    [s_l, s_h],
    ev_check,
    ["s_l", "s_h"],
    [NONNEG, POS]
);

// ---------------------------------------------------------------- saddles

fn ev_moments(v: &[f64; 5]) -> Result<Ev<5, 2>, Error> {
    let [q, l, r, h, a] = *v;
    need_nonneg(q, "q")?;
    need_pos(l, "l")?;
    need_nonneg(r, "r")?;
    need_nonneg(h, "h")?;
    need_nonneg(a, "a")?;
    if 2.0 * a > l {
        return Err(Error::OutOfRange { argument: "a" });
    }
    let w = r * r - h * h;
    let dd = 1.0 + 4.0 * h / (3.0 * l);
    let dl = -4.0 * h / (3.0 * l * l);
    let dh = 4.0 / (3.0 * l);
    let n2 = l + 2.0 * w / l;
    let g = a - a * a / l + w / (2.0 * l);
    let mut o = Ev::<5, 2>::new();
    o.v = [q * n2 / (4.0 * dd) - q * a, q * (g / dd - a)];
    let dd2 = dd * dd;
    o.g[0] = [
        n2 / (4.0 * dd) - a,
        q * ((1.0 - 2.0 * w / (l * l)) / (4.0 * dd) - n2 * dl / (4.0 * dd2)),
        q * (4.0 * r / l) / (4.0 * dd),
        q * ((-4.0 * h / l) / (4.0 * dd) - n2 * dh / (4.0 * dd2)),
        -q,
    ];
    o.g[1] = [
        g / dd - a,
        q * ((a * a / (l * l) - w / (2.0 * l * l)) / dd - g * dl / dd2),
        q * r / (l * dd),
        q * (-h / (l * dd) - g * dh / dd2),
        q * ((1.0 - 2.0 * a / l) / dd - 1.0),
    ];
    finite_ev(o, "q")
}

/// Bending moments in N m of a horizontal vessel on two saddles (statics of a beam with an even load, the
/// weight of the full heads and the liquid pressure on them). `q` is the load on one saddle in N, `l` the
/// length between the head lines in m, `r` the radius in m, `h` the depth of a head in m and `a` the distance from
/// the head line to the saddle in m (`0 <= a <= l / 2`).
///
/// With `D = 1 + 4 h / (3 l)` and `w = r^2 - h^2`:
/// at midspan `M2 = Q L / 4 ((1 + 2 w / L^2) / D - 4 A / L)` and
/// at the saddle `M1 = -Q A (1 - (1 - A / L + w / (2 A L)) / D)`, written as
/// `Q (-A + (A - A^2 / L + w / (2 L)) / D)` so that `a = 0` is allowed. With `h = 0` and `r = 0`
/// both are the moments of a beam with two overhangs and an even load `2 Q / L`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::saddle_bending_moments;
/// let m = saddle_bending_moments(100e3, 10.0, 1.0, 0.5, 1.0).unwrap();
/// assert!((m.midspan - 137890.625).abs() < 1e-6 && (m.saddle + 12109.375).abs() < 1e-6);
/// ```
pub fn saddle_bending_moments(q: f64, l: f64, r: f64, h: f64, a: f64) -> Result<SaddleMoments<f64>, Error> {
    let o = ev_moments(&[q, l, r, h, a])?;
    Ok(SaddleMoments::from_array(o.v))
}
multi_forms!(
    saddle_bending_moments,
    saddle_bending_moments_u,
    saddle_bending_moments_propagate,
    5,
    2,
    SaddleMoments,
    [q, l, r, h, a],
    ev_moments,
    ["q", "l", "r", "h", "a"],
    [NONNEG, POS, NONNEG, NONNEG, NONNEG]
);

fn ev_long(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    need_fin(v[0], "m")?;
    need_pos(v[1], "r")?;
    need_pos(v[2], "t")?;
    need_pos(v[3], "k1")?;
    let [m, r, t, k] = *v;
    let s = m / (k * PI * r * r * t);
    let mut o = Ev::<4, 1>::new();
    o.v[0] = s;
    o.g[0] = [1.0 / (k * PI * r * r * t), -2.0 * s / r, -s / t, -s / k];
    finite_ev(o, "m")
}

/// Longitudinal bending stress in Pa of a vessel shell at a section: `M / (K1 pi R^2 t)`, with the moment `m`
/// in N m (the sign is kept), the shell radius `r` and wall `t` in m, and the factor `k1` (above 0) that the
/// caller gives for a section that is not stiff (1 for a section that keeps its shape).
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::saddle_longitudinal_stress;
/// let s = saddle_longitudinal_stress(137890.625, 1.0, 0.01, 1.0).unwrap();
/// assert!((s - 137890.625 / (std::f64::consts::PI * 0.01)).abs() < 1e-6);
/// ```
pub fn saddle_longitudinal_stress(m: f64, r: f64, t: f64, k1: f64) -> Result<f64, Error> {
    Ok(ev_long(&[m, r, t, k1])?.v[0])
}
single_forms!(
    saddle_longitudinal_stress,
    saddle_longitudinal_stress_u,
    saddle_longitudinal_stress_propagate,
    4,
    [m, r, t, k1],
    ev_long,
    ["m", "r", "t", "k1"],
    [ANY, POS, POS, POS]
);

fn ev_shear(v: &[f64; 3]) -> Result<Ev<3, 1>, Error> {
    need_fin(v[0], "v")?;
    need_pos(v[1], "r")?;
    need_pos(v[2], "t")?;
    let [f, r, t] = *v;
    let s = f / (PI * r * t);
    let mut o = Ev::<3, 1>::new();
    o.v[0] = s;
    o.g[0] = [1.0 / (PI * r * t), -s / r, -s / t];
    finite_ev(o, "v")
}

/// Largest shear stress in Pa in a thin round tube that keeps its shape: `V / (pi R t)`, with the shear
/// force `v` in N, the radius `r` and wall `t` in m.
///
/// The factors of the known two-saddle method for a shell without stiffeners are not in the library.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::piping::saddle_shear_stress;
/// let s = saddle_shear_stress(5e4, 1.0, 0.01).unwrap();
/// assert!((s - 5e4 / (std::f64::consts::PI * 0.01)).abs() < 1e-6);
/// ```
pub fn saddle_shear_stress(v: f64, r: f64, t: f64) -> Result<f64, Error> {
    Ok(ev_shear(&[v, r, t])?.v[0])
}
single_forms!(
    saddle_shear_stress,
    saddle_shear_stress_u,
    saddle_shear_stress_propagate,
    3,
    [v, r, t],
    ev_shear,
    ["v", "r", "t"],
    [ANY, POS, POS]
);
