//! Thin and thick cylinders, spheres and shrink-fitted cylinders under pressure.
//!
//! Units are SI (m, Pa) and a tension is positive. `p_i` and `p_o` are the inner and outer pressure,
//! `r_i` and `r_o` the inner and outer radius, `E` Young's modulus and `nu` Poisson's ratio.
//! All formulas are derived from the equilibrium and the compatibility of a thick-walled ring
//! (the Lame solution); no source code of another library was read.
//!
//! No function of this module uses a setting, so there are no `_with` forms. Each function has the
//! plain call, the `_u` form and the `_propagate` form of `spec/uncertainty.md`. All derivatives are
//! exact formulas.
//!
//! The membrane formulas of [`thin_wall_membrane_stresses`] are also in the library
//! `ricemath-plates-shells`; they are written here again so that this crate has no dependency on it.
#![expect(
    clippy::too_many_arguments,
    clippy::many_single_char_names,
    clippy::similar_names,
    clippy::needless_range_loop,
    clippy::type_complexity,
    clippy::float_cmp,
    clippy::doc_markdown,
    clippy::manual_memcpy,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]
#![expect(
    clippy::indexing_slicing,
    reason = "numeric kernels index fixed-size arrays and slices whose lengths the callers fix"
)]

use crate::error::Error;
use crate::exact;
use crate::uncertain::{
    Field, Measured, Propagated, Unavailable, Uncertain, UncertainError, Warning, WarningKind,
};

/// The shape of a vessel wall.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Shape {
    /// A long circular cylinder.
    Cylinder,
    /// A sphere.
    Sphere,
}

/// The axial condition of a cylinder.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EndCondition {
    /// Open ends: the axial stress is 0.
    Open,
    /// Closed ends: the axial force of the pressure is carried by the wall.
    Closed,
    /// Plane strain: the axial strain is 0, so the axial stress is `nu (s_r + s_t)`.
    PlaneStrain,
}

const SPHERE_HOOP: f64 = exact::ratio(1, 2);
pub(crate) const INF: f64 = f64::INFINITY;
const NINF: f64 = f64::NEG_INFINITY;
pub(crate) const ANY: (f64, f64) = (NINF, INF);
pub(crate) const POS: (f64, f64) = (0.0, INF);
const NU: (f64, f64) = (-1.0, 0.5);
const CORR_TOL: f64 = 1e-9; // exact-ok: tolerance of the correlation check

// ---------------------------------------------------------------- engine

/// Values, gradients and "not available" marks of an evaluation with `N` inputs and `M` outputs.
pub(crate) struct Ev<const N: usize, const M: usize> {
    pub(crate) v: [f64; M],
    pub(crate) g: [[f64; N]; M],
    pub(crate) na: [Option<&'static str>; M],
}

impl<const N: usize, const M: usize> Ev<N, M> {
    pub(crate) fn new() -> Self {
        Self {
            v: [0.0; M],
            g: [[0.0; N]; M],
            na: [None; M],
        }
    }
}

fn check_correlation<const N: usize>(c: &[[f64; N]; N]) -> Result<(), UncertainError> {
    for i in 0..N {
        if (c[i][i] - 1.0).abs() > CORR_TOL {
            return Err(UncertainError::BadCorrelation {
                reason: "has a diagonal other than 1",
            });
        }
        for j in 0..i {
            if (c[i][j] - c[j][i]).abs() > CORR_TOL {
                return Err(UncertainError::BadCorrelation {
                    reason: "is not symmetric",
                });
            }
        }
    }
    // Cholesky with a tolerance: a semidefinite matrix passes.
    let mut l = [[0.0_f64; N]; N];
    for j in 0..N {
        let mut s = c[j][j];
        for k in 0..j {
            s -= l[j][k] * l[j][k];
        }
        if s < -CORR_TOL {
            return Err(UncertainError::BadCorrelation {
                reason: "is not positive semidefinite",
            });
        }
        let d = libm::sqrt(s.max(0.0));
        for i in (j + 1)..N {
            let mut t = c[i][j];
            for k in 0..j {
                t -= l[i][k] * l[j][k];
            }
            if d > CORR_TOL {
                l[i][j] = t / d;
            } else if t.abs() > CORR_TOL {
                return Err(UncertainError::BadCorrelation {
                    reason: "is not positive semidefinite",
                });
            }
        }
        l[j][j] = d;
    }
    Ok(())
}

fn standard_deviation<const N: usize>(w: &[f64; N], correlation: Option<&[[f64; N]; N]>) -> f64 {
    let mut sum = 0.0;
    let mut scale = 0.0_f64;
    for i in 0..N {
        scale = scale.max(w[i].abs());
        for j in 0..N {
            let r = match correlation {
                Some(c) => c[i][j],
                None => {
                    if i == j {
                        1.0
                    } else {
                        0.0
                    }
                }
            };
            if w[i] != 0.0 && w[j] != 0.0 && r != 0.0 {
                sum += w[i] * w[j] * r;
            }
        }
    }
    if sum.is_finite() {
        libm::sqrt(sum.max(0.0))
    } else if scale.is_finite() {
        let mut scaled = 0.0;
        for i in 0..N {
            for j in 0..N {
                let r = match correlation {
                    Some(c) => c[i][j],
                    None => {
                        if i == j {
                            1.0
                        } else {
                            0.0
                        }
                    }
                };
                if w[i] != 0.0 && w[j] != 0.0 && r != 0.0 {
                    scaled += (w[i] / scale) * (w[j] / scale) * r;
                }
            }
        }
        scale * libm::sqrt(scaled.max(0.0))
    } else {
        sum
    }
}

#[cfg(test)]
mod overflow_tests {
    use super::standard_deviation;

    #[test]
    fn uncertainty_overflow_keeps_nonzero_result() {
        assert_eq!(standard_deviation(&[1e200 * 0.0, 1.0], None), 1.0);
        let correlation = [[1.0, -0.5], [-0.5, 1.0]];
        assert_eq!(
            standard_deviation(&[1e200, 1e200], Some(&correlation)),
            1e200
        );
        assert_eq!(standard_deviation(&[3.0, 4.0], None), 5.0);
    }
}

/// The shared engine of the `_u` and `_propagate` forms (`spec/uncertainty.md` section 3).
pub(crate) fn propagate<const N: usize, const M: usize>(
    names: &[&'static str; N],
    ranges: &[(f64, f64); N],
    values: &[f64; N],
    std_devs: &[f64; N],
    correlation: Option<&[[f64; N]; N]>,
    eval: &dyn Fn(&[f64; N]) -> Result<Ev<N, M>, Error>,
) -> Result<([Field<f64>; M], [[f64; N]; M]), UncertainError> {
    for i in 0..N {
        if !(std_devs[i].is_finite() && std_devs[i] >= 0.0) {
            return Err(UncertainError::BadStdDev { input: names[i] });
        }
    }
    if let Some(c) = correlation {
        check_correlation(c)?;
    }
    let ev = eval(values)?;
    let mut warning = None;
    for i in 0..N {
        let s = std_devs[i];
        if s > 0.0 && (values[i] - 2.0 * s < ranges[i].0 || values[i] + 2.0 * s > ranges[i].1) {
            warning = Some(Warning {
                kind: WarningKind::NearLimit,
                input: names[i],
            });
            break;
        }
    }
    let any_sd = std_devs.iter().any(|s| *s > 0.0);
    let mut out = [Err(Unavailable { reason: "" }); M];
    for k in 0..M {
        if let Some(reason) = ev.na[k] {
            out[k] = if any_sd {
                Err(Unavailable { reason })
            } else {
                Ok(Uncertain {
                    value: ev.v[k],
                    std_dev: 0.0,
                    warning,
                })
            };
            continue;
        }
        let mut w = [0.0_f64; N];
        for i in 0..N {
            w[i] = ev.g[k][i] * std_devs[i];
        }
        let sd = standard_deviation(&w, correlation);
        out[k] = if sd.is_finite() {
            Ok(Uncertain {
                value: ev.v[k],
                std_dev: sd,
                warning,
            })
        } else {
            Err(Unavailable {
                reason: "the standard deviation is not finite",
            })
        };
    }
    Ok((out, ev.g))
}

macro_rules! single_forms {
    ($u:ident, $prop:ident, $n:literal, [$($a:ident),+], [$($e:ident: $et:ty),*],
     $eval:ident, $names:expr, $ranges:expr,
     u[$(#[$um:meta])*] prop[$(#[$qm:meta])*]) => {
        $(#[$um])*
        pub fn $u($($a: Measured<f64>,)+ $($e: $et),*) -> Result<Uncertain<f64>, UncertainError> {
            Ok($prop(&[$($a.value()),+], &[$($a.std_dev()),+], None, $($e),*)?.output)
        }
        $(#[$qm])*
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

// ---------------------------------------------------------------- checks

pub(crate) fn need_pos(x: f64, argument: &'static str) -> Result<(), Error> {
    if x.is_finite() && x > 0.0 {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument })
    }
}

pub(crate) fn need_fin(x: f64, argument: &'static str) -> Result<(), Error> {
    if x.is_finite() {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument })
    }
}

fn need_nu(x: f64) -> Result<(), Error> {
    if x.is_finite() && (-1.0..=0.5).contains(&x) {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument: "nu" })
    }
}

fn need_radii(a: f64, b: f64) -> Result<(), Error> {
    need_pos(a, "r_i")?;
    need_pos(b, "r_o")?;
    if a < b {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument: "r_o" })
    }
}

pub(crate) fn finite_ev<const N: usize, const M: usize>(
    ev: Ev<N, M>,
    argument: &'static str,
) -> Result<Ev<N, M>, Error> {
    if ev.v.iter().all(|x| x.is_finite()) && ev.g.iter().all(|g| g.iter().all(|x| x.is_finite())) {
        Ok(ev)
    } else {
        Err(Error::NotFinite { argument })
    }
}

// ---------------------------------------------------------------- Lame core

/// The Lame pair at radius `r` for the wall `a <= r <= b`, with `m` = 2 (cylinder) or 3 (sphere).
/// Inputs `[p_i, p_o, a, b, r]`; outputs radial and hoop stress.
///
/// s = (p_i a^m - p_o b^m -+ c (p_i - p_o) a^m b^m / r^m) / (b^m - a^m), c = 1 (radial and cylinder
/// hoop) or 1/2 (sphere hoop).
fn lame_pair(m: i32, v: &[f64; 5]) -> Result<Ev<5, 2>, Error> {
    let [pi, po, a, b, r] = *v;
    need_fin(pi, "p_i")?;
    need_fin(po, "p_o")?;
    need_radii(a, b)?;
    need_fin(r, "r")?;
    if !(a <= r && r <= b) {
        return Err(Error::OutOfRange { argument: "r" });
    }
    let mf = f64::from(m);
    let am = libm::pow(a, mf);
    let bm = libm::pow(b, mf);
    // b^m - a^m as a product, so that a thin wall keeps its digits.
    let d = if m == 2 {
        (b - a) * (b + a)
    } else {
        (b - a) * (b * b + a * b + a * a)
    };
    let k = libm::pow(a / r, mf) * bm;
    let n0 = pi * am - po * bm;
    let dp = pi - po;
    let am1 = libm::pow(a, mf - 1.0);
    let bm1 = libm::pow(b, mf - 1.0);
    let dn0 = [am, -bm, mf * pi * am1, -mf * po * bm1, 0.0];
    let ddp = [1.0, -1.0, 0.0, 0.0, 0.0];
    let dk = [0.0, 0.0, mf * k / a, mf * k / b, -mf * k / r];
    let dd = [0.0, 0.0, -mf * am1, mf * bm1, 0.0];
    let w = [-1.0, if m == 2 { 1.0 } else { SPHERE_HOOP }];
    let mut ev = Ev::<5, 2>::new();
    for o in 0..2 {
        let s = (n0 + w[o] * dp * k) / d;
        ev.v[o] = s;
        for i in 0..5 {
            ev.g[o][i] = (dn0[i] + w[o] * (ddp[i] * k + dp * dk[i])) / d - s * dd[i] / d;
        }
    }
    finite_ev(ev, "r")
}

/// The axial stress for `[p_i, p_o, r_i, r_o, nu]` and its gradient.
fn axial(ends: EndCondition, v: &[f64; 5]) -> Result<(f64, [f64; 5]), Error> {
    let [pi, po, a, b, nu] = *v;
    need_fin(pi, "p_i")?;
    need_fin(po, "p_o")?;
    need_radii(a, b)?;
    need_nu(nu)?;
    let d = (b - a) * (b + a);
    let aa = (pi * a * a - po * b * b) / d;
    let da = [
        a * a / d,
        -b * b / d,
        (2.0 * pi * a + 2.0 * a * aa) / d,
        (-2.0 * po * b - 2.0 * b * aa) / d,
        0.0,
    ];
    match ends {
        EndCondition::Open => Ok((0.0, [0.0; 5])),
        EndCondition::Closed => Ok((aa, da)),
        EndCondition::PlaneStrain => {
            // s_r + s_t = 2 A at every radius.
            let mut g = [0.0; 5];
            for i in 0..4 {
                g[i] = 2.0 * nu * da[i];
            }
            g[4] = 2.0 * aa;
            Ok((nu * (2.0 * aa), g))
        }
    }
}

const LAME_NAMES: [&str; 5] = ["p_i", "p_o", "r_i", "r_o", "r"];
const LAME_RANGES: [(f64, f64); 5] = [ANY, ANY, POS, POS, POS];

fn ev_radial(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    let p = lame_pair(2, v)?;
    let mut e = Ev::<5, 1>::new();
    e.v[0] = p.v[0];
    e.g[0] = p.g[0];
    Ok(e)
}

fn ev_hoop(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    let p = lame_pair(2, v)?;
    let mut e = Ev::<5, 1>::new();
    e.v[0] = p.v[1];
    e.g[0] = p.g[1];
    Ok(e)
}

/// Radial stress `s_r` in Pa at radius `r` of a thick cylinder (Lame):
/// `(p_i r_i^2 - p_o r_o^2 - (p_i - p_o) r_i^2 r_o^2 / r^2) / (r_o^2 - r_i^2)`.
///
/// `p_i`, `p_o` in Pa (any sign, tension positive), `r_i`, `r_o`, `r` in m with
/// `0 < r_i < r_o` and `r_i <= r <= r_o`. `r_o^2 - r_i^2` is written as `(r_o - r_i)(r_o + r_i)`,
/// so a thin wall keeps its digits.
///
/// # Errors
/// `OutOfRange` for a radius that is not in the wall or not positive; `NotFinite` on overflow.
///
/// ```
/// use ricemath_pressure::cylinder::lame_radial_stress;
/// let s = lame_radial_stress(50e6, 0.0, 0.05, 0.1, 0.05).unwrap();
/// assert!((s + 50e6).abs() < 1e-3);
/// ```
pub fn lame_radial_stress(p_i: f64, p_o: f64, r_i: f64, r_o: f64, r: f64) -> Result<f64, Error> {
    Ok(ev_radial(&[p_i, p_o, r_i, r_o, r])?.v[0])
}

single_forms!(
lame_radial_stress_u, lame_radial_stress_propagate, 5, [p_i, p_o, r_i, r_o, r], [], ev_radial, LAME_NAMES, LAME_RANGES,
    u[
        /// The `_u` form of [`lame_radial_stress`]: the result in Pa with its standard deviation.
        ///
        /// # Errors
        /// The errors of the plain call, and `BadStdDev`.
        ///
        /// ```
        /// use ricemath_pressure::{cylinder::lame_radial_stress_u, Measured};
        /// let m = |x| Measured::exact(x);
        /// let s = lame_radial_stress_u(Measured::new(50e6, 1e6).unwrap(), m(0.0), m(0.05), m(0.1), m(0.07)).unwrap();
        /// assert!(s.std_dev > 0.0);
        /// ```
    ]
    prop[
        /// The `_propagate` form of [`lame_radial_stress`]: inputs in the order `p_i, p_o, r_i, r_o, r`,
        /// with an optional correlation matrix, and the gradient (Pa per unit of each input).
        ///
        /// # Errors
        /// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
        ///
        /// ```
        /// use ricemath_pressure::cylinder::lame_radial_stress_propagate;
        /// let p = lame_radial_stress_propagate(&[1e6, 0.0, 0.05, 0.1, 0.07], &[0.0; 5], None).unwrap();
        /// assert_eq!(p.output.std_dev, 0.0);
        /// ```
    ]
);

/// Hoop stress `s_t` in Pa at radius `r` of a thick cylinder (Lame):
/// `(p_i r_i^2 - p_o r_o^2 + (p_i - p_o) r_i^2 r_o^2 / r^2) / (r_o^2 - r_i^2)`.
///
/// Units and range as [`lame_radial_stress`]. For `t/r = 0.001` it agrees with the thin-wall
/// value of [`thin_wall_membrane_stresses`] to about 0.1 percent.
///
/// # Errors
/// `OutOfRange` for a radius that is not in the wall or not positive; `NotFinite` on overflow.
///
/// ```
/// use ricemath_pressure::cylinder::lame_hoop_stress;
/// let s = lame_hoop_stress(50e6, 0.0, 0.05, 0.1, 0.05).unwrap();
/// assert!((s - 250e6 / 3.0).abs() < 1e-3);
/// ```
pub fn lame_hoop_stress(p_i: f64, p_o: f64, r_i: f64, r_o: f64, r: f64) -> Result<f64, Error> {
    Ok(ev_hoop(&[p_i, p_o, r_i, r_o, r])?.v[0])
}

single_forms!(
lame_hoop_stress_u, lame_hoop_stress_propagate, 5, [p_i, p_o, r_i, r_o, r], [], ev_hoop, LAME_NAMES, LAME_RANGES,
    u[
        /// The `_u` form of [`lame_hoop_stress`]: the result in Pa with its standard deviation.
        ///
        /// # Errors
        /// The errors of the plain call, and `BadStdDev`.
        ///
        /// ```
        /// use ricemath_pressure::{cylinder::lame_hoop_stress_u, Measured};
        /// let m = |x| Measured::exact(x);
        /// let s = lame_hoop_stress_u(Measured::new(50e6, 1e6).unwrap(), m(0.0), m(0.05), m(0.1), m(0.05)).unwrap();
        /// assert!(s.std_dev > 0.0);
        /// ```
    ]
    prop[
        /// The `_propagate` form of [`lame_hoop_stress`]: inputs `p_i, p_o, r_i, r_o, r`, optional
        /// correlation matrix, and the gradient.
        ///
        /// # Errors
        /// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
        ///
        /// ```
        /// use ricemath_pressure::cylinder::lame_hoop_stress_propagate;
        /// let p = lame_hoop_stress_propagate(&[1e6, 0.0, 0.05, 0.1, 0.07], &[1e3, 0.0, 0.0, 0.0, 0.0], None).unwrap();
        /// assert!(p.gradient[0] > 0.0);
        /// ```
    ]
);

// ---------------------------------------------------------------- axial stress

fn ev_axial(v: &[f64; 5], ends: EndCondition) -> Result<Ev<5, 1>, Error> {
    let (s, g) = axial(ends, v)?;
    let mut e = Ev::<5, 1>::new();
    e.v[0] = s;
    e.g[0] = g;
    finite_ev(e, "p_i")
}

/// Axial stress `s_z` in Pa of a thick cylinder, the same at every radius.
/// Closed ends: `(p_i r_i^2 - p_o r_o^2) / (r_o^2 - r_i^2)`. Open ends: 0.
/// Plane strain: `nu (s_r + s_t)`.
///
/// Pressures in Pa, radii in m with `0 < r_i < r_o`, `nu` in `[-1, 0.5]` (checked for every end
/// condition; it is used for plane strain only).
///
/// # Errors
/// `OutOfRange` for a radius, `nu` or a pressure that is not valid.
///
/// ```
/// use ricemath_pressure::cylinder::{thick_cylinder_axial_stress, EndCondition};
/// let s = thick_cylinder_axial_stress(50e6, 0.0, 0.05, 0.1, 0.3, EndCondition::Closed).unwrap();
/// assert!((s - 50e6 / 3.0).abs() < 1e-3);
/// ```
pub fn thick_cylinder_axial_stress(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    nu: f64,
    ends: EndCondition,
) -> Result<f64, Error> {
    Ok(ev_axial(&[p_i, p_o, r_i, r_o, nu], ends)?.v[0])
}

single_forms!(
thick_cylinder_axial_stress_u, thick_cylinder_axial_stress_propagate, 5, [p_i, p_o, r_i, r_o, nu], [ends: EndCondition], ev_axial, ["p_i", "p_o", "r_i", "r_o", "nu"], [ANY, ANY, POS, POS, NU],
    u[
        /// The `_u` form of [`thick_cylinder_axial_stress`].
        ///
        /// # Errors
        /// The errors of the plain call, and `BadStdDev`.
        ///
        /// ```
        /// use ricemath_pressure::{cylinder::{thick_cylinder_axial_stress_u, EndCondition}, Measured};
        /// let m = |x| Measured::exact(x);
        /// let s = thick_cylinder_axial_stress_u(Measured::new(50e6, 1e6).unwrap(), m(0.0), m(0.05), m(0.1), m(0.3), EndCondition::Closed).unwrap();
        /// assert!(s.std_dev > 0.0);
        /// ```
    ]
    prop[
        /// The `_propagate` form of [`thick_cylinder_axial_stress`]: inputs `p_i, p_o, r_i, r_o, nu`.
        ///
        /// # Errors
        /// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
        ///
        /// ```
        /// use ricemath_pressure::cylinder::{thick_cylinder_axial_stress_propagate, EndCondition};
        /// let p = thick_cylinder_axial_stress_propagate(&[1e6, 0.0, 0.05, 0.1, 0.3], &[0.0; 5], None, EndCondition::Open).unwrap();
        /// assert_eq!(p.output.value, 0.0);
        /// ```
    ]
);

// ---------------------------------------------------------------- displacement

fn ev_disp(v: &[f64; 7], ends: EndCondition) -> Result<Ev<7, 1>, Error> {
    let [pi, po, a, b, r, e_mod, nu] = *v;
    need_pos(e_mod, "E")?;
    let pair = lame_pair(2, &[pi, po, a, b, r])?;
    let (sz, dsz) = axial(ends, &[pi, po, a, b, nu])?;
    let (sr, st) = (pair.v[0], pair.v[1]);
    let q = st - nu * (sr + sz);
    let mut ev = Ev::<7, 1>::new();
    ev.v[0] = r * q / e_mod;
    // Inputs 0..=3 are p_i, p_o, r_i, r_o.
    for i in 0..4 {
        let dq = pair.g[1][i] - nu * (pair.g[0][i] + dsz[i]);
        ev.g[0][i] = r * dq / e_mod;
    }
    let dq_r = pair.g[1][4] - nu * pair.g[0][4];
    ev.g[0][4] = (q + r * dq_r) / e_mod;
    ev.g[0][5] = -ev.v[0] / e_mod;
    ev.g[0][6] = r * (-(sr + sz) - nu * dsz[4]) / e_mod;
    finite_ev(ev, "r")
}

/// Radial displacement `u` in m at radius `r`: `u = r (s_t - nu (s_r + s_z)) / E`, with `s_z` of
/// the end condition (open: 0, closed: [`thick_cylinder_axial_stress`], plane strain:
/// `nu (s_r + s_t)`).
///
/// Pressures in Pa, radii in m, `e_modulus` (E) in Pa, `nu` in `[-1, 0.5]`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range (`r` must be in the wall).
///
/// ```
/// use ricemath_pressure::cylinder::{lame_radial_displacement, EndCondition};
/// let u = lame_radial_displacement(50e6, 0.0, 0.05, 0.1, 0.05, 200e9, 0.3, EndCondition::Open).unwrap();
/// assert!(u > 0.0 && u < 1e-3);
/// ```
pub fn lame_radial_displacement(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    r: f64,
    e_modulus: f64,
    nu: f64,
    ends: EndCondition,
) -> Result<f64, Error> {
    Ok(ev_disp(&[p_i, p_o, r_i, r_o, r, e_modulus, nu], ends)?.v[0])
}

single_forms!(
lame_radial_displacement_u, lame_radial_displacement_propagate, 7, [p_i, p_o, r_i, r_o, r, e_modulus, nu], [ends: EndCondition], ev_disp, ["p_i", "p_o", "r_i", "r_o", "r", "E", "nu"], [ANY, ANY, POS, POS, POS, POS, NU],
    u[
        /// The `_u` form of [`lame_radial_displacement`].
        ///
        /// # Errors
        /// The errors of the plain call, and `BadStdDev`.
        ///
        /// ```
        /// use ricemath_pressure::{cylinder::{lame_radial_displacement_u, EndCondition}, Measured};
        /// let m = |x| Measured::exact(x);
        /// let u = lame_radial_displacement_u(m(50e6), m(0.0), m(0.05), m(0.1), m(0.05), Measured::new(200e9, 2e9).unwrap(), m(0.3), EndCondition::Open).unwrap();
        /// assert!(u.std_dev > 0.0);
        /// ```
    ]
    prop[
        /// The `_propagate` form of [`lame_radial_displacement`]: inputs `p_i, p_o, r_i, r_o, r, E, nu`.
        ///
        /// # Errors
        /// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
        ///
        /// ```
        /// use ricemath_pressure::cylinder::{lame_radial_displacement_propagate, EndCondition};
        /// let p = lame_radial_displacement_propagate(&[1e6, 0.0, 0.05, 0.1, 0.05, 200e9, 0.3], &[0.0; 7], None, EndCondition::Closed).unwrap();
        /// assert!(p.gradient[5] < 0.0);
        /// ```
    ]
);

// ---------------------------------------------------------------- required thickness

fn ev_thickness(v: &[f64; 4], shape: Shape) -> Result<Ev<4, 1>, Error> {
    let [p, r, s, eff] = *v;
    if !(p.is_finite() && p >= 0.0) {
        return Err(Error::OutOfRange { argument: "p" });
    }
    need_pos(r, "r")?;
    need_pos(s, "sigma_allow")?;
    if !(eff.is_finite() && eff > 0.0 && eff <= 1.0) {
        return Err(Error::OutOfRange {
            argument: "joint_efficiency",
        });
    }
    let c = match shape {
        Shape::Cylinder => 1.0,
        Shape::Sphere => SPHERE_HOOP,
    };
    let t = c * p * r / (eff * s);
    let mut e = Ev::<4, 1>::new();
    e.v[0] = t;
    e.g[0] = [c * r / (eff * s), c * p / (eff * s), -t / s, -t / eff];
    finite_ev(e, "p")
}

/// Required wall thickness in m of a thin wall: cylinder `p r / (eff s)`, sphere
/// `p r / (2 eff s)`.
///
/// `p` in Pa (0 or more), `r` in m, `sigma_allow` (s) in Pa, `joint_efficiency` (eff) in `(0, 1]`.
/// This is the membrane formula only; a thick wall needs [`lame_hoop_stress`].
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::cylinder::{thin_wall_required_thickness, Shape};
/// let t = thin_wall_required_thickness(1e6, 0.5, 100e6, 1.0, Shape::Cylinder).unwrap();
/// assert!((t - 0.005).abs() < 1e-15);
/// ```
pub fn thin_wall_required_thickness(
    p: f64,
    r: f64,
    sigma_allow: f64,
    joint_efficiency: f64,
    shape: Shape,
) -> Result<f64, Error> {
    Ok(ev_thickness(&[p, r, sigma_allow, joint_efficiency], shape)?.v[0])
}

single_forms!(
thin_wall_required_thickness_u, thin_wall_required_thickness_propagate, 4, [p, r, sigma_allow, joint_efficiency], [shape: Shape], ev_thickness, ["p", "r", "sigma_allow", "joint_efficiency"], [POS, POS, POS, (0.0, 1.0)],
    u[
        /// The `_u` form of [`thin_wall_required_thickness`].
        ///
        /// # Errors
        /// The errors of the plain call, and `BadStdDev`.
        ///
        /// ```
        /// use ricemath_pressure::{cylinder::{thin_wall_required_thickness_u, Shape}, Measured};
        /// let m = |x| Measured::exact(x);
        /// let t = thin_wall_required_thickness_u(Measured::new(1e6, 5e4).unwrap(), m(0.5), m(100e6), m(1.0), Shape::Sphere).unwrap();
        /// assert!(t.std_dev > 0.0);
        /// ```
    ]
    prop[
        /// The `_propagate` form of [`thin_wall_required_thickness`]: inputs `p, r, sigma_allow,
        /// joint_efficiency`.
        ///
        /// # Errors
        /// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
        ///
        /// ```
        /// use ricemath_pressure::cylinder::{thin_wall_required_thickness_propagate, Shape};
        /// let p = thin_wall_required_thickness_propagate(&[1e6, 0.5, 100e6, 0.85], &[0.0; 4], None, Shape::Cylinder).unwrap();
        /// assert!(p.gradient[2] < 0.0);
        /// ```
    ]
);

// ---------------------------------------------------------------- compound cylinder

/// The contact pressure of a shrink fit (open ends) and its gradient for
/// `[delta, r_i, r_c, r_o, E_i, nu_i, E_o, nu_o]`.
fn fit_pressure(v: &[f64; 8]) -> Result<(f64, [f64; 8]), Error> {
    let [delta, ri, rc, ro, ei, nui, eo, nuo] = *v;
    if !(delta.is_finite() && delta >= 0.0) {
        return Err(Error::OutOfRange { argument: "delta" });
    }
    need_pos(ri, "r_i")?;
    need_pos(rc, "r_c")?;
    need_pos(ro, "r_o")?;
    if !(ri < rc && rc < ro) {
        return Err(Error::OutOfRange { argument: "r_c" });
    }
    need_pos(ei, "E_inner")?;
    need_pos(eo, "E_outer")?;
    need_nu(nui)?;
    need_nu(nuo)?;
    let do2 = (ro - rc) * (ro + rc);
    let di2 = (rc - ri) * (rc + ri);
    let fo = (ro * ro + rc * rc) / do2;
    let fi = (rc * rc + ri * ri) / di2;
    let go = (fo + nuo) / eo;
    let gi = (fi - nui) / ei;
    let f = rc * (go + gi);
    let p = delta / f;
    let dfo_ro = -4.0 * ro * rc * rc / (do2 * do2);
    let dfo_rc = 4.0 * rc * ro * ro / (do2 * do2);
    let dfi_rc = -4.0 * rc * ri * ri / (di2 * di2);
    let dfi_ri = 4.0 * ri * rc * rc / (di2 * di2);
    let df = [
        0.0,
        rc * dfi_ri / ei,
        (go + gi) + rc * (dfo_rc / eo + dfi_rc / ei),
        rc * dfo_ro / eo,
        -rc * gi / ei,
        -rc / ei,
        -rc * go / eo,
        rc / eo,
    ];
    let mut g = [0.0; 8];
    for i in 0..8 {
        g[i] = -p * df[i] / f;
    }
    g[0] = 1.0 / f;
    if p.is_finite() && g.iter().all(|x| x.is_finite()) {
        Ok((p, g))
    } else {
        Err(Error::NotFinite { argument: "delta" })
    }
}

fn ev_fit(v: &[f64; 8]) -> Result<Ev<8, 1>, Error> {
    let (p, g) = fit_pressure(v)?;
    let mut e = Ev::<8, 1>::new();
    e.v[0] = p;
    e.g[0] = g;
    Ok(e)
}

/// Contact pressure in Pa of a shrink fit of two cylinders with open ends. The inner cylinder
/// (`r_i` to `r_c`) and the outer cylinder (`r_c` to `r_o`) differ in the radius at `r_c` by
/// the interference `delta` (m, 0 or more, outer bore smaller). From the displacements of
/// [`lame_radial_displacement`] with open ends:
/// `delta = p r_c [ ((r_o^2 + r_c^2)/(r_o^2 - r_c^2) + nu_o)/E_o + ((r_c^2 + r_i^2)/(r_c^2 - r_i^2) - nu_i)/E_i ]`.
///
/// Radii in m with `r_i < r_c < r_o`, moduli in Pa, Poisson's ratios in `[-1, 0.5]`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::cylinder::compound_cylinder_interface_pressure;
/// let p = compound_cylinder_interface_pressure(5e-5, 0.0, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3);
/// assert!(p.is_err()); // r_i must be above 0
/// let p = compound_cylinder_interface_pressure(5e-5, 0.02, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3).unwrap();
/// assert!(p > 0.0);
/// ```
pub fn compound_cylinder_interface_pressure(
    delta: f64,
    r_i: f64,
    r_c: f64,
    r_o: f64,
    e_inner: f64,
    nu_inner: f64,
    e_outer: f64,
    nu_outer: f64,
) -> Result<f64, Error> {
    Ok(ev_fit(&[delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer])?.v[0])
}

single_forms!(
compound_cylinder_interface_pressure_u, compound_cylinder_interface_pressure_propagate, 8, [delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer], [], ev_fit, ["delta", "r_i", "r_c", "r_o", "E_inner", "nu_inner", "E_outer", "nu_outer"], [POS, POS, POS, POS, POS, NU, POS, NU],
    u[
        /// The `_u` form of [`compound_cylinder_interface_pressure`].
        ///
        /// # Errors
        /// The errors of the plain call, and `BadStdDev`.
        ///
        /// ```
        /// use ricemath_pressure::{cylinder::compound_cylinder_interface_pressure_u, Measured};
        /// let m = |x| Measured::exact(x);
        /// let p = compound_cylinder_interface_pressure_u(Measured::new(5e-5, 5e-6).unwrap(), m(0.02), m(0.05), m(0.1), m(200e9), m(0.3), m(200e9), m(0.3)).unwrap();
        /// assert!(p.std_dev > 0.0);
        /// ```
    ]
    prop[
        /// The `_propagate` form of [`compound_cylinder_interface_pressure`]: inputs `delta, r_i, r_c,
        /// r_o, E_inner, nu_inner, E_outer, nu_outer`.
        ///
        /// # Errors
        /// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
        ///
        /// ```
        /// use ricemath_pressure::cylinder::compound_cylinder_interface_pressure_propagate;
        /// let p = compound_cylinder_interface_pressure_propagate(&[5e-5, 0.02, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3], &[0.0; 8], None).unwrap();
        /// assert!(p.gradient[0] > 0.0);
        /// ```
    ]
);

// ---------------------------------------------------------------- multi-output forms

/// The result of a `_propagate` form with several outputs: the outputs and, for each output, the
/// gradient over the inputs.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct PropagatedSet<S, const N: usize, const M: usize> {
    /// The outputs, each a [`Field`].
    pub outputs: S,
    /// `gradient[k][i]` is the derivative of output `k` (in the order of the fields) for input `i`.
    pub gradient: [[f64; N]; M],
}

macro_rules! output_struct {
    ($(#[$m:meta])* $name:ident, $m_count:literal, [$($f:ident),+]) => {
        $(#[$m])*
        #[derive(Debug, Clone, Copy, PartialEq)]
        pub struct $name<T> {
            $(
                /// One output, in Pa unless the type says otherwise.
                pub $f: T,
            )+
        }
        impl<T: Copy> $name<T> {
            fn from_array(a: [T; $m_count]) -> Self {
                let mut it = a.into_iter();
                Self { $($f: it.next().unwrap_or(a[0]),)+ }
            }
        }
    };
}

output_struct!(
    /// The membrane stresses of a thin wall in Pa.
    Membrane,
    3,
    [hoop, axial, radial]
);
output_struct!(
    /// The radial and hoop stress of a thick sphere in Pa.
    ThickSphere,
    2,
    [radial, hoop]
);
output_struct!(
    /// The state of stress at the bore: three stresses and von Mises and Tresca stress in Pa, and the
    /// safety factor `n = Sy / von Mises` (no unit).
    BoreCheck,
    6,
    [radial, hoop, axial, von_mises, tresca, safety_factor]
);
output_struct!(
    /// The radial and hoop stress of a compound cylinder in Pa.
    CompoundStresses,
    2,
    [radial, hoop]
);

pub(crate) fn run_multi<const N: usize, const M: usize, S>(
    names: &[&'static str; N],
    ranges: &[(f64, f64); N],
    values: &[f64; N],
    std_devs: &[f64; N],
    correlation: Option<&[[f64; N]; N]>,
    eval: &dyn Fn(&[f64; N]) -> Result<Ev<N, M>, Error>,
    make: fn([Field<f64>; M]) -> S,
) -> Result<PropagatedSet<S, N, M>, UncertainError> {
    let (out, gradient) = propagate::<N, M>(names, ranges, values, std_devs, correlation, eval)?;
    Ok(PropagatedSet {
        outputs: make(out),
        gradient,
    })
}

// ---- thin wall membrane

fn ev_membrane(v: &[f64; 3], shape: Shape, ends: EndCondition) -> Result<Ev<3, 3>, Error> {
    let [p, r, t] = *v;
    need_fin(p, "p")?;
    need_pos(r, "r")?;
    need_pos(t, "t")?;
    let (ch, ca) = match (shape, ends) {
        (Shape::Sphere, _) => (SPHERE_HOOP, SPHERE_HOOP),
        (Shape::Cylinder, EndCondition::Open) => (1.0, 0.0),
        (Shape::Cylinder, EndCondition::Closed) => (1.0, SPHERE_HOOP),
        (Shape::Cylinder, EndCondition::PlaneStrain) => {
            return Err(Error::OutOfRange { argument: "ends" });
        }
    };
    let mut e = Ev::<3, 3>::new();
    for (k, c) in [ch, ca].into_iter().enumerate() {
        e.v[k] = c * p * r / t;
        e.g[k] = [c * r / t, c * p / t, -c * p * r / (t * t)];
    }
    e.v[2] = -p / 2.0;
    e.g[2] = [-0.5, 0.0, 0.0];
    finite_ev(e, "p")
}

const MEMBRANE_NAMES: [&str; 3] = ["p", "r", "t"];
const MEMBRANE_RANGES: [(f64, f64); 3] = [ANY, POS, POS];

/// Membrane stresses of a thin wall, in Pa: cylinder hoop `p r / t`, axial `p r / (2 t)` (closed
/// ends) or 0 (open ends); sphere `p r / (2 t)` in both directions; mean radial stress `-p / 2`.
///
/// `p` in Pa, `r` (the mean or inner radius) and `t` (wall thickness) in m. `ends` has no effect on
/// a sphere. A cylinder with `PlaneStrain` is refused (the membrane formula has no `nu`).
///
/// How large is the error for a thick wall? With `r` the mean radius and `p` inside, the Lame hoop
/// stress ([`lame_hoop_stress`]) at the mean radius is this value times `1 - e - e^2/2 + e^4/2`, where
/// `e = t / (2 r)`. The thin value is too high by 0.05 percent for `t/r = 0.001`, by 5.4 percent for
/// `t/r = 0.1` and by 11.7 percent for `t/r = 0.2`. The bore stress of the thick wall is higher
/// than `p r_i / t` by about `t / (2 r_i)`. Use [`lame_hoop_stress`] when `t/r` is above 0.1.
/// The same formulas are in the library `ricemath-plates-shells`.
///
/// # Errors
/// `OutOfRange` for `r` or `t` that is not positive, and for a cylinder with `PlaneStrain`.
///
/// ```
/// use ricemath_pressure::cylinder::{thin_wall_membrane_stresses, EndCondition, Shape};
/// let s = thin_wall_membrane_stresses(1e6, 0.5, 0.01, Shape::Cylinder, EndCondition::Closed).unwrap();
/// assert!((s.hoop - 50e6).abs() < 1e-6 && (s.axial - 25e6).abs() < 1e-6);
/// ```
pub fn thin_wall_membrane_stresses(
    p: f64,
    r: f64,
    t: f64,
    shape: Shape,
    ends: EndCondition,
) -> Result<Membrane<f64>, Error> {
    Ok(Membrane::from_array(
        ev_membrane(&[p, r, t], shape, ends)?.v,
    ))
}

/// The `_u` form of [`thin_wall_membrane_stresses`]: each output with its standard deviation.
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
///
/// ```
/// use ricemath_pressure::{cylinder::{thin_wall_membrane_stresses_u, EndCondition, Shape}, Measured};
/// let m = |x| Measured::exact(x);
/// let s = thin_wall_membrane_stresses_u(Measured::new(1e6, 1e4).unwrap(), m(0.5), m(0.01), Shape::Sphere, EndCondition::Closed).unwrap();
/// assert!(s.hoop.unwrap().std_dev > 0.0);
/// ```
pub fn thin_wall_membrane_stresses_u(
    p: Measured<f64>,
    r: Measured<f64>,
    t: Measured<f64>,
    shape: Shape,
    ends: EndCondition,
) -> Result<Membrane<Field<f64>>, UncertainError> {
    Ok(thin_wall_membrane_stresses_propagate(
        &[p.value(), r.value(), t.value()],
        &[p.std_dev(), r.std_dev(), t.std_dev()],
        None,
        shape,
        ends,
    )?
    .outputs)
}

/// The `_propagate` form of [`thin_wall_membrane_stresses`]: inputs `p, r, t`; the gradient has one
/// row for each output in the order hoop, axial, radial.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
///
/// ```
/// use ricemath_pressure::cylinder::{thin_wall_membrane_stresses_propagate, EndCondition, Shape};
/// let s = thin_wall_membrane_stresses_propagate(&[1e6, 0.5, 0.01], &[0.0; 3], None, Shape::Cylinder, EndCondition::Open).unwrap();
/// assert_eq!(s.gradient[2][0], -0.5);
/// ```
pub fn thin_wall_membrane_stresses_propagate(
    values: &[f64; 3],
    std_devs: &[f64; 3],
    correlation: Option<&[[f64; 3]; 3]>,
    shape: Shape,
    ends: EndCondition,
) -> Result<PropagatedSet<Membrane<Field<f64>>, 3, 3>, UncertainError> {
    run_multi(
        &MEMBRANE_NAMES,
        &MEMBRANE_RANGES,
        values,
        std_devs,
        correlation,
        &|v| ev_membrane(v, shape, ends),
        Membrane::from_array,
    )
}

// ---- thick sphere

fn ev_sphere(v: &[f64; 5]) -> Result<Ev<5, 2>, Error> {
    lame_pair(3, v)
}

/// Radial and hoop stress in Pa at radius `r` of a thick sphere (Lame):
/// `(p_i r_i^3 - p_o r_o^3 -+ c (p_i - p_o) r_i^3 r_o^3 / r^3) / (r_o^3 - r_i^3)`, with `c = 1` for the
/// radial and `c = 1/2` (plus sign) for the hoop stress.
///
/// Pressures in Pa, radii in m with `0 < r_i < r_o` and `r_i <= r <= r_o`.
///
/// # Errors
/// `OutOfRange` for a radius that is not in the wall or not positive.
///
/// ```
/// use ricemath_pressure::cylinder::thick_sphere_stresses;
/// let s = thick_sphere_stresses(50e6, 0.0, 0.05, 0.1, 0.05).unwrap();
/// assert!((s.radial + 50e6).abs() < 1e-3);
/// ```
pub fn thick_sphere_stresses(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    r: f64,
) -> Result<ThickSphere<f64>, Error> {
    Ok(ThickSphere::from_array(
        ev_sphere(&[p_i, p_o, r_i, r_o, r])?.v,
    ))
}

/// The `_u` form of [`thick_sphere_stresses`].
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
///
/// ```
/// use ricemath_pressure::{cylinder::thick_sphere_stresses_u, Measured};
/// let m = |x| Measured::exact(x);
/// let s = thick_sphere_stresses_u(Measured::new(50e6, 1e6).unwrap(), m(0.0), m(0.05), m(0.1), m(0.07)).unwrap();
/// assert!(s.hoop.unwrap().std_dev > 0.0);
/// ```
pub fn thick_sphere_stresses_u(
    p_i: Measured<f64>,
    p_o: Measured<f64>,
    r_i: Measured<f64>,
    r_o: Measured<f64>,
    r: Measured<f64>,
) -> Result<ThickSphere<Field<f64>>, UncertainError> {
    let a = [p_i, p_o, r_i, r_o, r];
    Ok(
        thick_sphere_stresses_propagate(&a.map(|x| x.value()), &a.map(|x| x.std_dev()), None)?
            .outputs,
    )
}

/// The `_propagate` form of [`thick_sphere_stresses`]: inputs `p_i, p_o, r_i, r_o, r`; gradient rows
/// radial and hoop.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
///
/// ```
/// use ricemath_pressure::cylinder::thick_sphere_stresses_propagate;
/// let s = thick_sphere_stresses_propagate(&[1e6, 0.0, 0.05, 0.1, 0.07], &[0.0; 5], None).unwrap();
/// assert_eq!(s.outputs.radial.unwrap().std_dev, 0.0);
/// ```
pub fn thick_sphere_stresses_propagate(
    values: &[f64; 5],
    std_devs: &[f64; 5],
    correlation: Option<&[[f64; 5]; 5]>,
) -> Result<PropagatedSet<ThickSphere<Field<f64>>, 5, 2>, UncertainError> {
    run_multi(
        &LAME_NAMES,
        &LAME_RANGES,
        values,
        std_devs,
        correlation,
        &ev_sphere,
        ThickSphere::from_array,
    )
}

// ---- bore check

fn ev_bore(v: &[f64; 6], ends: EndCondition) -> Result<Ev<6, 6>, Error> {
    let [pi, po, a, b, nu, sy] = *v;
    need_pos(sy, "Sy")?;
    let (sz, dsz) = axial(ends, &[pi, po, a, b, nu])?;
    let d = (b - a) * (b + a);
    // Hoop stress at r = r_i: (p_i (r_i^2 + r_o^2) - 2 p_o r_o^2) / (r_o^2 - r_i^2).
    let st = (pi * (a * a + b * b) - 2.0 * po * b * b) / d;
    let sr = -pi;
    let s = [sr, st, sz];
    let mut g = [[0.0_f64; 6]; 3];
    g[0][0] = -1.0;
    g[1][0] = (a * a + b * b) / d;
    g[1][1] = -2.0 * b * b / d;
    g[1][2] = (2.0 * a * pi + 2.0 * a * st) / d;
    g[1][3] = (2.0 * b * pi - 4.0 * po * b - 2.0 * b * st) / d;
    for i in 0..5 {
        g[2][i] = dsz[i];
    }
    let mut ev = Ev::<6, 6>::new();
    for k in 0..3 {
        ev.v[k] = s[k];
        ev.g[k] = g[k];
    }
    // von Mises: sqrt(((s_r - s_t)^2 + (s_t - s_z)^2 + (s_z - s_r)^2) / 2).
    let (d1, d2, d3) = (s[0] - s[1], s[1] - s[2], s[2] - s[0]);
    let q = (d1 * d1 + d2 * d2 + d3 * d3) / 2.0;
    let vm = libm::sqrt(q);
    ev.v[3] = vm;
    // Tresca: largest minus smallest of the three.
    let mut imax = 0;
    let mut imin = 0;
    for k in 1..3 {
        if s[k] > s[imax] {
            imax = k;
        }
        if s[k] < s[imin] {
            imin = k;
        }
    }
    let tmax = s[imax];
    let tmin = s[imin];
    ev.v[4] = tmax - tmin;
    let ties = s.iter().filter(|x| **x == tmax).count() > 1
        || s.iter().filter(|x| **x == tmin).count() > 1;
    if ties {
        ev.na[4] = Some("the Tresca stress has a corner where two principal stresses are equal");
    } else {
        for i in 0..6 {
            ev.g[4][i] = g[imax][i] - g[imin][i];
        }
    }
    if vm == 0.0 {
        ev.na[3] = Some("the von Mises stress is 0 and its square root has no derivative");
        ev.na[5] = Some("the safety factor is infinite where the von Mises stress is 0");
        ev.v[5] = INF;
    } else {
        let dq = |i: usize| {
            d1 * (g[0][i] - g[1][i]) + d2 * (g[1][i] - g[2][i]) + d3 * (g[2][i] - g[0][i])
        };
        for i in 0..6 {
            ev.g[3][i] = dq(i) / (2.0 * vm);
        }
        ev.v[5] = sy / vm;
        for i in 0..6 {
            ev.g[5][i] = -sy * ev.g[3][i] / (vm * vm);
        }
        ev.g[5][5] = 1.0 / vm;
    }
    if ev.v[..5].iter().all(|x| x.is_finite())
        && ev.g.iter().all(|r| r.iter().all(|x| x.is_finite()))
    {
        Ok(ev)
    } else {
        Err(Error::NotFinite { argument: "p_i" })
    }
}

const BORE_NAMES: [&str; 6] = ["p_i", "p_o", "r_i", "r_o", "nu", "Sy"];
const BORE_RANGES: [(f64, f64); 6] = [ANY, ANY, POS, POS, NU, POS];

/// The state of stress at the bore `r = r_i` of a thick cylinder: radial (`-p_i`), hoop and axial
/// stress, von Mises stress, Tresca stress (largest minus smallest of the three) and the safety
/// factor `n = Sy / von Mises` (infinite when the von Mises stress is 0).
///
/// Pressures in Pa, radii in m with `0 < r_i < r_o`, `nu` in `[-1, 0.5]`, yield strength `sy` in Pa.
/// The bore is the place of the largest hoop stress for an inner pressure. For an outer pressure
/// only, the governing code and a check at `r_o` are also needed.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::cylinder::{thick_cylinder_bore_check, EndCondition};
/// let c = thick_cylinder_bore_check(50e6, 0.0, 0.05, 0.1, 0.3, 400e6, EndCondition::Closed).unwrap();
/// assert!((c.von_mises - 115_470_053.838).abs() < 1e-2);
/// ```
pub fn thick_cylinder_bore_check(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    nu: f64,
    sy: f64,
    ends: EndCondition,
) -> Result<BoreCheck<f64>, Error> {
    Ok(BoreCheck::from_array(
        ev_bore(&[p_i, p_o, r_i, r_o, nu, sy], ends)?.v,
    ))
}

/// The `_u` form of [`thick_cylinder_bore_check`]: each output with its standard deviation, or
/// `Unavailable` with the reason (a zero von Mises stress, a corner of the Tresca stress).
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
///
/// ```
/// use ricemath_pressure::{cylinder::{thick_cylinder_bore_check_u, EndCondition}, Measured};
/// let m = |x| Measured::exact(x);
/// let c = thick_cylinder_bore_check_u(Measured::new(50e6, 1e6).unwrap(), m(0.0), m(0.05), m(0.1), m(0.3), m(400e6), EndCondition::Closed).unwrap();
/// assert!(c.safety_factor.unwrap().std_dev > 0.0);
/// ```
pub fn thick_cylinder_bore_check_u(
    p_i: Measured<f64>,
    p_o: Measured<f64>,
    r_i: Measured<f64>,
    r_o: Measured<f64>,
    nu: Measured<f64>,
    sy: Measured<f64>,
    ends: EndCondition,
) -> Result<BoreCheck<Field<f64>>, UncertainError> {
    let a = [p_i, p_o, r_i, r_o, nu, sy];
    Ok(thick_cylinder_bore_check_propagate(
        &a.map(|x| x.value()),
        &a.map(|x| x.std_dev()),
        None,
        ends,
    )?
    .outputs)
}

/// The `_propagate` form of [`thick_cylinder_bore_check`]: inputs `p_i, p_o, r_i, r_o, nu, sy`;
/// gradient rows in the order radial, hoop, axial, von Mises, Tresca, safety factor.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
///
/// ```
/// use ricemath_pressure::cylinder::{thick_cylinder_bore_check_propagate, EndCondition};
/// let c = thick_cylinder_bore_check_propagate(&[50e6, 0.0, 0.05, 0.1, 0.3, 400e6], &[0.0; 6], None, EndCondition::Open).unwrap();
/// assert_eq!(c.gradient[0][0], -1.0);
/// ```
pub fn thick_cylinder_bore_check_propagate(
    values: &[f64; 6],
    std_devs: &[f64; 6],
    correlation: Option<&[[f64; 6]; 6]>,
    ends: EndCondition,
) -> Result<PropagatedSet<BoreCheck<Field<f64>>, 6, 6>, UncertainError> {
    run_multi(
        &BORE_NAMES,
        &BORE_RANGES,
        values,
        std_devs,
        correlation,
        &|v| ev_bore(v, ends),
        BoreCheck::from_array,
    )
}

// ---- compound stresses

fn ev_compound(v: &[f64; 11]) -> Result<Ev<11, 2>, Error> {
    let [delta, pi, po, ri, rc, ro, ei, nui, eo, nuo, r] = *v;
    need_fin(pi, "p_i")?;
    need_fin(po, "p_o")?;
    if (pi != 0.0 || po != 0.0) && (ei != eo || nui != nuo) {
        // With two materials the pressure p_i also changes the contact pressure: not covered.
        return Err(Error::OutOfRange {
            argument: "E_outer",
        });
    }
    let whole = lame_pair(2, &[pi, po, ri, ro, r])?;
    let (pc, gpc) = fit_pressure(&[delta, ri, rc, ro, ei, nui, eo, nuo])?;
    // Indices of the 8 fit inputs in the 11 inputs.
    let map = [0usize, 3, 4, 5, 6, 7, 8, 9];
    let (fit, ia, ib, pc_is_outer) = if r <= rc {
        (lame_pair(2, &[0.0, pc, ri, rc, r])?, 3usize, 4usize, true)
    } else {
        (lame_pair(2, &[pc, 0.0, rc, ro, r])?, 4usize, 5usize, false)
    };
    let ipc = usize::from(pc_is_outer);
    let mut ev = Ev::<11, 2>::new();
    for k in 0..2 {
        ev.v[k] = whole.v[k] + fit.v[k];
        // The whole-cylinder part.
        let wi = [1usize, 2, 3, 5, 10];
        for (j, idx) in wi.iter().enumerate() {
            ev.g[k][*idx] += whole.g[k][j];
        }
        // The fit part: direct dependence on a, b, r, and on p_c through the 8 fit inputs.
        ev.g[k][ia] += fit.g[k][2];
        ev.g[k][ib] += fit.g[k][3];
        ev.g[k][10] += fit.g[k][4];
        for (j, idx) in map.iter().enumerate() {
            ev.g[k][*idx] += fit.g[k][ipc] * gpc[j];
        }
    }
    finite_ev(ev, "r")
}

const COMPOUND_NAMES: [&str; 11] = [
    "delta", "p_i", "p_o", "r_i", "r_c", "r_o", "E_inner", "nu_inner", "E_outer", "nu_outer", "r",
];
const COMPOUND_RANGES: [(f64, f64); 11] = [POS, ANY, ANY, POS, POS, POS, POS, NU, POS, NU, POS];

/// Radial and hoop stress in Pa at radius `r` of a shrink-fitted cylinder with open ends: the stress
/// of the fit (the contact pressure of [`compound_cylinder_interface_pressure`] on the inner part
/// from outside and on the outer part from inside) plus the Lame stress of the whole cylinder under
/// `p_i` and `p_o`.
///
/// The sum is valid for **one material only** (`E` and `nu` of both parts equal): with two
/// materials the pressure `p_i` also changes the contact pressure, and a call with two materials
/// and a pressure other than 0 is an error. With two materials and both pressures 0 the fit stress
/// alone is given. The part with `r <= r_c` is the inner one: at `r = r_c` the hoop stress is the
/// inner value. Contact must be kept (a total contact pressure above 0); the function does not
/// check it. `r_i <= r <= r_o`.
///
/// # Errors
/// `OutOfRange` for an argument outside its range, and for two different materials with a pressure.
///
/// ```
/// use ricemath_pressure::cylinder::{compound_cylinder_stresses, lame_hoop_stress};
/// let c = compound_cylinder_stresses(0.0, 50e6, 0.0, 0.05, 0.075, 0.1, 200e9, 0.3, 200e9, 0.3, 0.06).unwrap();
/// let t = lame_hoop_stress(50e6, 0.0, 0.05, 0.1, 0.06).unwrap();
/// assert!((c.hoop - t).abs() < 1e-3); // zero interference is one thick cylinder
/// ```
pub fn compound_cylinder_stresses(
    delta: f64,
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_c: f64,
    r_o: f64,
    e_inner: f64,
    nu_inner: f64,
    e_outer: f64,
    nu_outer: f64,
    r: f64,
) -> Result<CompoundStresses<f64>, Error> {
    Ok(CompoundStresses::from_array(
        ev_compound(&[
            delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r,
        ])?
        .v,
    ))
}

/// The `_u` form of [`compound_cylinder_stresses`].
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
///
/// ```
/// use ricemath_pressure::{cylinder::compound_cylinder_stresses_u, Measured};
/// let m = |x| Measured::exact(x);
/// let c = compound_cylinder_stresses_u(Measured::new(5e-5, 5e-6).unwrap(), m(0.0), m(0.0), m(0.05), m(0.075), m(0.1), m(200e9), m(0.3), m(200e9), m(0.3), m(0.06)).unwrap();
/// assert!(c.hoop.unwrap().std_dev > 0.0);
/// ```
pub fn compound_cylinder_stresses_u(
    delta: Measured<f64>,
    p_i: Measured<f64>,
    p_o: Measured<f64>,
    r_i: Measured<f64>,
    r_c: Measured<f64>,
    r_o: Measured<f64>,
    e_inner: Measured<f64>,
    nu_inner: Measured<f64>,
    e_outer: Measured<f64>,
    nu_outer: Measured<f64>,
    r: Measured<f64>,
) -> Result<CompoundStresses<Field<f64>>, UncertainError> {
    let a = [
        delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r,
    ];
    Ok(
        compound_cylinder_stresses_propagate(&a.map(|x| x.value()), &a.map(|x| x.std_dev()), None)?
            .outputs,
    )
}

/// The `_propagate` form of [`compound_cylinder_stresses`]: inputs `delta, p_i, p_o, r_i, r_c, r_o,
/// E_inner, nu_inner, E_outer, nu_outer, r`; gradient rows radial and hoop. With one material the
/// two moduli are separate inputs: the derivative for each is the derivative of the fit stress.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
///
/// ```
/// use ricemath_pressure::cylinder::compound_cylinder_stresses_propagate;
/// let v = [5e-5, 0.0, 0.0, 0.05, 0.075, 0.1, 200e9, 0.3, 200e9, 0.3, 0.06];
/// let c = compound_cylinder_stresses_propagate(&v, &[0.0; 11], None).unwrap();
/// assert!(c.gradient[1][0] != 0.0);
/// ```
pub fn compound_cylinder_stresses_propagate(
    values: &[f64; 11],
    std_devs: &[f64; 11],
    correlation: Option<&[[f64; 11]; 11]>,
) -> Result<PropagatedSet<CompoundStresses<Field<f64>>, 11, 2>, UncertainError> {
    run_multi(
        &COMPOUND_NAMES,
        &COMPOUND_RANGES,
        values,
        std_devs,
        correlation,
        &ev_compound,
        CompoundStresses::from_array,
    )
}
