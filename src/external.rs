//! Collapse of a cylindrical shell under external pressure, with exact derivatives.
//!
//! This is a calculation aid. It does not show that a vessel meets a code.
//!
//! Units are SI. `d` is the diameter to the neutral axis (the mid-wall) of the shell, `t` the wall
//! thickness, `length` the unsupported length between stiffeners, `e` Young's modulus and `nu`
//! Poisson's ratio. Both formulas are elastic: they hold for a perfect shell that does not yield first.
//! Formula `a` (long tube) and formula `[9]` of the U.S. Experimental Model Basin report 385
//! (Windenburg and Trilling, set `windenburg_trilling_1934`) are read on the page image; see
//! `docs/expansion/external-pressure-yield-and-burst-rs.md`. No function uses a setting, so there are no
//! `_with` forms. The coefficients 2.42 and 0.45 are part of the printed form of formula `[9]`.
//!
//! Open: the second finite-length form with a knockdown factor of NASA SP-8007 is not here; it was not
//! read with certainty.
#![expect(
    clippy::many_single_char_names,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]
#![expect(
    clippy::indexing_slicing,
    reason = "numeric kernels index fixed-size arrays and slices whose lengths the callers fix"
)]

use crate::cylinder::{Ev, POS, finite_ev, need_pos, propagate};
use crate::error::Error;
use crate::exact;
use crate::uncertain::{Measured, Propagated, Uncertain, UncertainError, Warning, WarningKind};
use core::ops::{Add, Div, Mul, Neg, Sub};

/// A value with its partial derivatives for `N` inputs (forward-mode derivative, exact).
#[derive(Clone, Copy)]
pub(crate) struct Dual<const N: usize> {
    pub(crate) v: f64,
    pub(crate) d: [f64; N],
}

impl<const N: usize> Dual<N> {
    pub(crate) fn k(v: f64) -> Self {
        Self { v, d: [0.0; N] }
    }
    pub(crate) fn var(v: f64, i: usize) -> Self {
        let mut d = [0.0; N];
        d[i] = 1.0;
        Self { v, d }
    }
    pub(crate) fn ln(self) -> Self {
        self.chain(libm::log(self.v), 1.0 / self.v)
    }
    pub(crate) fn sqrt(self) -> Self {
        let s = libm::sqrt(self.v);
        self.chain(s, 0.5 / s)
    }
    fn chain(self, v: f64, slope: f64) -> Self {
        let mut d = self.d;
        for x in &mut d {
            *x *= slope;
        }
        Self { v, d }
    }
}

impl<const N: usize> Add for Dual<N> {
    type Output = Self;
    fn add(self, o: Self) -> Self {
        let mut d = self.d;
        for i in 0..N {
            d[i] += o.d[i];
        }
        Self { v: self.v + o.v, d }
    }
}
impl<const N: usize> Sub for Dual<N> {
    type Output = Self;
    fn sub(self, o: Self) -> Self {
        let mut d = self.d;
        for i in 0..N {
            d[i] -= o.d[i];
        }
        Self { v: self.v - o.v, d }
    }
}
impl<const N: usize> Neg for Dual<N> {
    type Output = Self;
    fn neg(self) -> Self {
        Self::k(0.0) - self
    }
}
impl<const N: usize> Mul for Dual<N> {
    type Output = Self;
    fn mul(self, o: Self) -> Self {
        let mut d = [0.0; N];
        for i in 0..N {
            d[i] = self.d[i] * o.v + self.v * o.d[i];
        }
        Self { v: self.v * o.v, d }
    }
}
impl<const N: usize> Div for Dual<N> {
    type Output = Self;
    fn div(self, o: Self) -> Self {
        let q = self.v / o.v;
        let mut d = [0.0; N];
        for i in 0..N {
            d[i] = (self.d[i] - q * o.d[i]) / o.v;
        }
        Self { v: q, d }
    }
}

/// Turns one dual output into an evaluation with one output.
pub(crate) fn ev1<const N: usize>(x: Dual<N>, argument: &'static str) -> Result<Ev<N, 1>, Error> {
    let mut o = Ev::<N, 1>::new();
    o.v[0] = x.v;
    o.g[0] = x.d;
    finite_ev(o, argument)
}

const NU: (f64, f64) = (-1.0, 0.5);
const COEFFICIENT: f64 = exact::ratio(242, 100); // the printed coefficient of formula [9]
const OFFSET: f64 = exact::ratio(45, 100); // the printed offset of formula [9]

fn need_nu(nu: f64) -> Result<(), Error> {
    if nu.is_finite() && (-1.0..=0.5).contains(&nu) {
        Ok(())
    } else {
        Err(Error::OutOfRange { argument: "nu" })
    }
}

/// Formula `a`: `2 E / (1 - nu^2) (t/D)^3`. `x = t/D`.
pub(crate) fn long_dual<const N: usize>(e: Dual<N>, nu: Dual<N>, x: Dual<N>) -> Dual<N> {
    let one = Dual::k(1.0);
    Dual::k(2.0) * e / (one - nu * nu) * x * x * x
}

/// The coefficient of formula `[9]`: `2.42 E x^2.5 / (1 - nu^2)^0.75`, with `x = t/D`.
pub(crate) fn finite_coefficient<const N: usize>(e: Dual<N>, nu: Dual<N>, x: Dual<N>) -> Dual<N> {
    let s = Dual::k(1.0) - nu * nu;
    Dual::k(COEFFICIENT) * e * x * x * x.sqrt() / (s.sqrt() * s.sqrt().sqrt())
}

/// Formula `[9]`: the coefficient divided by `L/D - 0.45 sqrt(t/D)`.
pub(crate) fn finite_dual<const N: usize>(
    e: Dual<N>,
    nu: Dual<N>,
    x: Dual<N>,
    l_over_d: Dual<N>,
) -> Result<Dual<N>, Error> {
    let den = l_over_d - Dual::k(OFFSET) * x.sqrt();
    if den.v <= 0.0 {
        return Err(Error::OutOfRange { argument: "length" });
    }
    Ok(finite_coefficient(e, nu, x) / den)
}

fn check_shell(e: f64, nu: f64, t: f64, d: f64) -> Result<(), Error> {
    need_pos(e, "e")?;
    need_nu(nu)?;
    need_pos(t, "t")?;
    need_pos(d, "d")?;
    if t >= d {
        return Err(Error::OutOfRange { argument: "t" });
    }
    Ok(())
}

fn ev_long(v: &[f64; 4]) -> Result<Ev<4, 1>, Error> {
    let [e, nu, t, d] = *v;
    check_shell(e, nu, t, d)?;
    let x = Dual::<4>::var(t, 2) / Dual::var(d, 3);
    ev1(long_dual(Dual::var(e, 0), Dual::var(nu, 1), x), "t")
}

fn ev_finite(v: &[f64; 5]) -> Result<Ev<5, 1>, Error> {
    let [e, nu, t, d, length] = *v;
    check_shell(e, nu, t, d)?;
    need_pos(length, "length")?;
    let x = Dual::<5>::var(t, 2) / Dual::var(d, 3);
    let r = finite_dual(
        Dual::var(e, 0),
        Dual::var(nu, 1),
        x,
        Dual::var(length, 4) / Dual::var(d, 3),
    )?;
    ev1(r, "length")
}

const NAMES5: [&str; 5] = ["e", "nu", "t", "d", "length"];
const RANGES5: [(f64, f64); 5] = [POS, NU, POS, POS, POS];

/// Elastic collapse pressure `p = 2 E / (1 - nu^2) (t/D)^3` in Pa of a long tube (formula `a`), with `D`
/// the diameter to the neutral axis.
///
/// `e` in Pa, `nu` in `[-1, 0.5]`, `t`, `d` in m with `0 < t < d`. A perfect elastic shell is assumed:
/// a dent, an out-of-round shell or yield before buckling make the real value lower.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::external::external_collapse_long;
/// let p = external_collapse_long(200e9, 0.3, 0.01, 1.0).unwrap();
/// assert!((p - 439_560.439_56).abs() < 1e-3);
/// ```
pub fn external_collapse_long(e: f64, nu: f64, t: f64, d: f64) -> Result<f64, Error> {
    Ok(ev_long(&[e, nu, t, d])?.v[0])
}

/// The `_u` form of [`external_collapse_long`]: one `Measured` for each input, in the order of the plain call.
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
pub fn external_collapse_long_u(
    e: Measured<f64>,
    nu: Measured<f64>,
    t: Measured<f64>,
    d: Measured<f64>,
) -> Result<Uncertain<f64>, UncertainError> {
    Ok(external_collapse_long_propagate(
        &[e.value(), nu.value(), t.value(), d.value()],
        &[e.std_dev(), nu.std_dev(), t.std_dev(), d.std_dev()],
        None,
    )?
    .output)
}

/// The `_propagate` form of [`external_collapse_long`]: inputs `e, nu, t, d`, an optional correlation
/// matrix, and the gradient.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
pub fn external_collapse_long_propagate(
    values: &[f64; 4],
    std_devs: &[f64; 4],
    correlation: Option<&[[f64; 4]; 4]>,
) -> Result<Propagated<f64, 4>, UncertainError> {
    one(propagate::<4, 1>(
        &["e", "nu", "t", "d"],
        &[POS, NU, POS, POS],
        values,
        std_devs,
        correlation,
        &ev_long,
    )?)
}

fn one<const N: usize>(
    r: ([crate::uncertain::Field<f64>; 1], [[f64; N]; 1]),
) -> Result<Propagated<f64, N>, UncertainError> {
    let ([out], [gradient]) = r;
    match out {
        Ok(output) => Ok(Propagated { output, gradient }),
        Err(u) => Err(UncertainError::Unavailable(u)),
    }
}

/// Elastic collapse pressure `p = 2.42 E (t/D)^2.5 / ((1 - nu^2)^0.75 (L/D - 0.45 sqrt(t/D)))` in Pa of a
/// tube with a finite unsupported length (formula `[9]` of the report 385 of the U.S. Experimental Model
/// Basin, 1934; set `windenburg_trilling_1934`). `D` is the diameter to the neutral axis.
///
/// `length` in m, with `length / d` above `0.45 sqrt(t/d)` (below that the formula has no meaning). The
/// formula goes to infinity for a short tube: use [`external_collapse`], which takes the larger of this
/// and the long-tube value. The report prints the form for `nu = 0.3` too, with 2.60.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::external::external_collapse_finite;
/// let p = external_collapse_finite(200e9, 0.3, 0.01, 1.0, 1.0).unwrap();
/// assert!((p - 5_439_524.608).abs() < 1e-2);
/// ```
pub fn external_collapse_finite(
    e: f64,
    nu: f64,
    t: f64,
    d: f64,
    length: f64,
) -> Result<f64, Error> {
    Ok(ev_finite(&[e, nu, t, d, length])?.v[0])
}

/// The `_u` form of [`external_collapse_finite`].
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
pub fn external_collapse_finite_u(
    e: Measured<f64>,
    nu: Measured<f64>,
    t: Measured<f64>,
    d: Measured<f64>,
    length: Measured<f64>,
) -> Result<Uncertain<f64>, UncertainError> {
    Ok(external_collapse_finite_propagate(
        &[e.value(), nu.value(), t.value(), d.value(), length.value()],
        &[
            e.std_dev(),
            nu.std_dev(),
            t.std_dev(),
            d.std_dev(),
            length.std_dev(),
        ],
        None,
    )?
    .output)
}

/// The `_propagate` form of [`external_collapse_finite`]: inputs `e, nu, t, d, length`.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
pub fn external_collapse_finite_propagate(
    values: &[f64; 5],
    std_devs: &[f64; 5],
    correlation: Option<&[[f64; 5]; 5]>,
) -> Result<Propagated<f64, 5>, UncertainError> {
    one(propagate::<5, 1>(
        &NAMES5,
        &RANGES5,
        values,
        std_devs,
        correlation,
        &ev_finite,
    )?)
}

/// Which formula gave the larger collapse pressure.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CollapseMode {
    /// The long-tube formula (`a`) governs: the length does not matter.
    LongTube,
    /// The finite-length formula (`[9]`) governs.
    FiniteLength,
}

/// The collapse pressure in Pa and the formula that gave it.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ExternalCollapse {
    /// The larger of the two values, in Pa.
    pub pressure: f64,
    /// The formula that gave it.
    pub governing: CollapseMode,
}

/// The larger of [`external_collapse_long`] and [`external_collapse_finite`], and the one that is larger.
///
/// For a length below the point where the two are equal the finite-length formula gives the larger value;
/// above it the long-tube value is the larger. A length at or below `0.45 D sqrt(t/D)` is a short
/// tube for which formula `[9]` is not defined: the long-tube value is given then.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::external::{external_collapse, CollapseMode};
/// let c = external_collapse(200e9, 0.3, 0.01, 1.0, 1.0).unwrap();
/// assert_eq!(c.governing, CollapseMode::FiniteLength);
/// let c = external_collapse(200e9, 0.3, 0.01, 1.0, 1000.0).unwrap();
/// assert_eq!(c.governing, CollapseMode::LongTube);
/// ```
pub fn external_collapse(
    e: f64,
    nu: f64,
    t: f64,
    d: f64,
    length: f64,
) -> Result<ExternalCollapse, Error> {
    let a = external_collapse_long(e, nu, t, d)?;
    need_pos(length, "length")?;
    match external_collapse_finite(e, nu, t, d, length) {
        Ok(b) if b > a => Ok(ExternalCollapse {
            pressure: b,
            governing: CollapseMode::FiniteLength,
        }),
        Ok(_) | Err(Error::OutOfRange { argument: "length" }) => Ok(ExternalCollapse {
            pressure: a,
            governing: CollapseMode::LongTube,
        }),
        Err(other) => Err(other),
    }
}

/// The `_u` form of [`external_collapse`]: the pressure with its standard deviation, and the formula that
/// governs. Inputs in the order of the plain call. The slope is that of the formula that governs; at the
/// length where the two formulas are equal the slope has a corner and the value is only a first-order guide.
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
///
/// ```
/// use ricemath_pressure::external::{external_collapse_u, CollapseMode};
/// use ricemath_pressure::Measured;
/// let m = |v, s| Measured::new(v, s).unwrap();
/// let c = external_collapse_u(m(200e9, 1e9), m(0.3, 0.0), m(0.01, 1e-4), m(1.0, 0.0), m(1.0, 0.01)).unwrap();
/// assert_eq!(c.governing, CollapseMode::FiniteLength);
/// assert!(c.pressure.std_dev > 0.0);
/// ```
pub fn external_collapse_u(
    e: Measured<f64>,
    nu: Measured<f64>,
    t: Measured<f64>,
    d: Measured<f64>,
    length: Measured<f64>,
) -> Result<ExternalCollapseU, UncertainError> {
    let values = [e.value(), nu.value(), t.value(), d.value(), length.value()];
    let plain = external_collapse(values[0], values[1], values[2], values[3], values[4])?;
    let p = one(propagate::<5, 1>(
        &NAMES5,
        &RANGES5,
        &values,
        &[
            e.std_dev(),
            nu.std_dev(),
            t.std_dev(),
            d.std_dev(),
            length.std_dev(),
        ],
        None,
        &|v| ev_collapse(v, plain.governing),
    )?)?;
    Ok(ExternalCollapseU {
        pressure: p.output,
        governing: plain.governing,
    })
}

/// The result of [`external_collapse_u`].
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ExternalCollapseU {
    /// The collapse pressure in Pa with its standard deviation.
    pub pressure: Uncertain<f64>,
    /// The formula that gave it.
    pub governing: CollapseMode,
}

fn ev_collapse(v: &[f64; 5], mode: CollapseMode) -> Result<Ev<5, 1>, Error> {
    match mode {
        CollapseMode::LongTube => {
            let [e, nu, t, d, length] = *v;
            check_shell(e, nu, t, d)?;
            need_pos(length, "length")?;
            let x = Dual::<5>::var(t, 2) / Dual::var(d, 3);
            ev1(long_dual(Dual::var(e, 0), Dual::var(nu, 1), x), "t")
        }
        CollapseMode::FiniteLength => ev_finite(v),
    }
}

// ---------------------------------------------------------------- strain factor

fn ev_strain(v: &[f64; 4], mode: Option<CollapseMode>) -> Result<Ev<4, 1>, Error> {
    let [nu, d, t, length] = *v;
    check_shell(1.0, nu, t, d)?;
    need_pos(length, "length")?;
    let x = Dual::<4>::var(t, 2) / Dual::var(d, 1);
    let one_e = Dual::k(1.0);
    let n = Dual::var(nu, 0);
    let a = long_dual(one_e, n, x);
    let b = finite_dual(one_e, n, x, Dual::var(length, 3) / Dual::var(d, 1)).ok();
    let pick_b = match (mode, b) {
        (Some(CollapseMode::LongTube), _) | (_, None) => None,
        (Some(CollapseMode::FiniteLength), Some(b)) => Some(b),
        (None, Some(b)) => (b.v > a.v).then_some(b),
    };
    let p = pick_b.unwrap_or(a);
    // hoop strain at collapse: p D / (2 t E), E = 1 here because E cancels
    ev1(
        p * Dual::var(d, 1) / (Dual::k(2.0) * Dual::var(t, 2)),
        "length",
    )
}

/// The hoop strain `p_cr D / (2 t E)` at elastic collapse, with `p_cr` from [`external_collapse`] (no unit).
///
/// This is derived: it is **not** a value of any code chart. `E` cancels, so the function takes `nu`,
/// `d` (diameter to the neutral axis), `t` and `length` (the argument `d_o` of the task text is the
/// diameter `D` of the formulas). A strain factor from a design chart is another quantity.
///
/// # Errors
/// `OutOfRange` for an argument outside its range.
///
/// ```
/// use ricemath_pressure::external::external_strain_factor;
/// let f = external_strain_factor(0.3, 1.0, 0.01, 1000.0).unwrap();
/// assert!((f - 1e-4 / 0.91).abs() < 1e-12);
/// ```
pub fn external_strain_factor(nu: f64, d: f64, t: f64, length: f64) -> Result<f64, Error> {
    Ok(ev_strain(&[nu, d, t, length], None)?.v[0])
}

/// The `_u` form of [`external_strain_factor`]. A length near the point where the two formulas are
/// equal gives the larger standard deviation and the warning `near_limit: length`.
///
/// # Errors
/// The errors of the plain call, and `BadStdDev`.
pub fn external_strain_factor_u(
    nu: Measured<f64>,
    d: Measured<f64>,
    t: Measured<f64>,
    length: Measured<f64>,
) -> Result<Uncertain<f64>, UncertainError> {
    Ok(external_strain_factor_propagate(
        &[nu.value(), d.value(), t.value(), length.value()],
        &[nu.std_dev(), d.std_dev(), t.std_dev(), length.std_dev()],
        None,
    )?
    .output)
}

/// The `_propagate` form of [`external_strain_factor`]: inputs `nu, d, t, length`. Where the two formulas
/// meet (within 2 standard deviations) the value is continuous; the result takes the branch with the
/// larger standard deviation and the warning `near_limit: length`.
///
/// # Errors
/// The errors of the plain call, `BadStdDev` and `BadCorrelation`.
pub fn external_strain_factor_propagate(
    values: &[f64; 4],
    std_devs: &[f64; 4],
    correlation: Option<&[[f64; 4]; 4]>,
) -> Result<Propagated<f64, 4>, UncertainError> {
    let names = ["nu", "d", "t", "length"];
    let ranges = [NU, POS, POS, POS];
    let run = |m| {
        one(propagate::<4, 1>(
            &names,
            &ranges,
            values,
            std_devs,
            correlation,
            &move |v| ev_strain(v, m),
        )?)
    };
    let main = run(None)?;
    let (Ok(long), Ok(fin)) = (
        run(Some(CollapseMode::LongTube)),
        run(Some(CollapseMode::FiniteLength)),
    ) else {
        return Ok(main);
    };
    let gap = (long.output.value - fin.output.value).abs();
    let reach = 2.0 * long.output.std_dev.max(fin.output.std_dev);
    if gap <= reach {
        let mut pick = if fin.output.std_dev > long.output.std_dev {
            fin
        } else {
            long
        };
        pick.output.value = main.output.value;
        if pick.output.warning.is_none() {
            pick.output.warning = Some(Warning {
                kind: WarningKind::NearLimit,
                input: "length",
            });
        }
        return Ok(pick);
    }
    Ok(main)
}
