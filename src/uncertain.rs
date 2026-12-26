//! Measured and exact numbers, results with a standard deviation and the budget of an estimate.
//!
//! The rules are in `spec/uncertainty.md`. The library is `f64` only.

use crate::error::Error;
use core::fmt;

/// A number with its standard deviation. A standard deviation of 0 means the number is exact.
///
/// ```
/// use ricemath_pressure::uncertain::Measured;
/// let g = Measured::new(6.6743e-11, 1.5e-15).unwrap();
/// assert_eq!(g.value(), 6.6743e-11);
/// assert_eq!(Measured::exact(2.0).std_dev(), 0.0);
/// assert!(Measured::new(1.0, -1.0).is_err());
/// ```
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Measured<T> {
    value: T,
    std_dev: T,
}

impl Measured<f64> {
    /// Makes a measured number. The standard deviation must be finite and not negative.
    ///
    /// The value is not checked here: the function that receives it checks its range.
    ///
    /// # Errors
    /// [`UncertainError::BadStdDev`] with an empty `input` when `std_dev` is negative, infinite or NaN.
    ///
    /// ```
    /// use ricemath_pressure::uncertain::Measured;
    /// assert_eq!(Measured::new(3.0, 0.5).unwrap().std_dev(), 0.5);
    /// ```
    pub fn new(value: f64, std_dev: f64) -> Result<Self, UncertainError> {
        if std_dev.is_finite() && std_dev >= 0.0 {
            Ok(Self { value, std_dev })
        } else {
            Err(UncertainError::BadStdDev { input: "" })
        }
    }

    /// Makes an exact number (standard deviation 0).
    ///
    /// ```
    /// use ricemath_pressure::uncertain::Measured;
    /// const C: Measured<f64> = Measured::exact(299_792_458.0);
    /// assert_eq!(C.value(), 299_792_458.0);
    /// ```
    #[must_use]
    pub const fn exact(value: f64) -> Self {
        Self {
            value,
            std_dev: 0.0,
        }
    }

    /// The value.
    ///
    /// ```
    /// # use ricemath_pressure::uncertain::Measured;
    /// assert_eq!(Measured::exact(1.5).value(), 1.5);
    /// ```
    #[must_use]
    pub const fn value(&self) -> f64 {
        self.value
    }

    /// The standard deviation (0 for an exact number).
    ///
    /// ```
    /// # use ricemath_pressure::uncertain::Measured;
    /// assert_eq!(Measured::new(1.5, 0.25).unwrap().std_dev(), 0.25);
    /// ```
    #[must_use]
    pub const fn std_dev(&self) -> f64 {
        self.std_dev
    }

    /// Crate-private: a value and a standard deviation that the caller has checked.
    pub(crate) const fn from_parts(value: f64, std_dev: f64) -> Self {
        Self { value, std_dev }
    }
}

/// The kind of a warning on a result.
///
/// ```
/// use ricemath_pressure::uncertain::WarningKind;
/// assert_ne!(WarningKind::NearLimit, WarningKind::OutsideCalibration);
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[non_exhaustive]
pub enum WarningKind {
    /// The nominal value plus or minus 2 standard deviations leaves the range of an input.
    NearLimit,
    /// An input is outside the range where the calibration set was fitted.
    OutsideCalibration,
}

/// A warning that names the input it is about.
///
/// ```
/// use ricemath_pressure::uncertain::{Warning, WarningKind};
/// let w = Warning { kind: WarningKind::NearLimit, input: "diameter" };
/// assert_eq!(w.to_string(), "near_limit: diameter");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Warning {
    /// The kind of the warning.
    pub kind: WarningKind,
    /// The name of the input.
    pub input: &'static str,
}

impl fmt::Display for Warning {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let kind = match self.kind {
            WarningKind::NearLimit => "near_limit",
            WarningKind::OutsideCalibration => "outside_calibration",
        };
        write!(f, "{kind}: {}", self.input)
    }
}

/// A result with its standard deviation and an optional warning.
///
/// ```
/// use ricemath_pressure::uncertain::Uncertain;
/// let u = Uncertain { value: 2.0, std_dev: 0.5, warning: None };
/// assert_eq!(u.to_string(), "2 +/- 0.5");
/// ```
#[must_use]
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Uncertain<T> {
    /// The value.
    pub value: T,
    /// The standard deviation.
    pub std_dev: T,
    /// A warning, when one applies.
    pub warning: Option<Warning>,
}

impl<T: fmt::Display> fmt::Display for Uncertain<T> {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{} +/- {}", self.value, self.std_dev)?;
        if let Some(w) = &self.warning {
            write!(f, " (warning: {w})")?;
        }
        Ok(())
    }
}

/// One output of a function that could not be given, with the reason.
///
/// ```
/// use ricemath_pressure::uncertain::Unavailable;
/// assert_eq!(Unavailable { reason: "seam" }.to_string(), "unavailable: seam");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Unavailable {
    /// Why the output is not available.
    pub reason: &'static str,
}

impl fmt::Display for Unavailable {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "unavailable: {}", self.reason)
    }
}

/// One output of a function with more than one output.
///
/// ```
/// use ricemath_pressure::uncertain::{Field, Unavailable};
/// let f: Field<f64> = Err(Unavailable { reason: "seam" });
/// assert!(f.is_err());
/// ```
pub type Field<T> = Result<Uncertain<T>, Unavailable>;

/// The error of the forms with uncertainty.
///
/// ```
/// use ricemath_pressure::uncertain::UncertainError;
/// let e = UncertainError::BadStdDev { input: "d" };
/// assert_eq!(e.to_string(), "std_dev of input `d` is negative, infinite or NaN");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[non_exhaustive]
pub enum UncertainError {
    /// A standard deviation is negative, infinite or NaN. `input` is empty when it is not known.
    BadStdDev {
        /// The name of the input.
        input: &'static str,
    },
    /// The correlation matrix is refused.
    BadCorrelation {
        /// What is wrong (for example "is not symmetric").
        reason: &'static str,
    },
    /// An output is not available.
    Unavailable(Unavailable),
    /// The plain error of the same call.
    Plain(Error),
}

impl fmt::Display for UncertainError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::BadStdDev { input: "" } => {
                write!(f, "std_dev is negative, infinite or NaN")
            }
            Self::BadStdDev { input } => {
                write!(f, "std_dev of input `{input}` is negative, infinite or NaN")
            }
            Self::BadCorrelation { reason } => write!(f, "correlation matrix {reason}"),
            Self::Unavailable(u) => u.fmt(f),
            Self::Plain(e) => e.fmt(f),
        }
    }
}

impl From<Error> for UncertainError {
    fn from(e: Error) -> Self {
        Self::Plain(e)
    }
}

#[cfg(feature = "std")]
impl core::error::Error for UncertainError {}

/// The result of a `_propagate` form with one output: the result and the gradient.
///
/// ```
/// use ricemath_pressure::uncertain::{Propagated, Uncertain};
/// let p = Propagated { output: Uncertain { value: 1.0, std_dev: 0.1, warning: None }, gradient: [2.0, 3.0] };
/// assert_eq!(p.gradient[1], 3.0);
/// ```
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Propagated<T, const N: usize> {
    /// The result.
    pub output: Uncertain<T>,
    /// The partial derivative for each input.
    pub gradient: [T; N],
}

/// The result of a `_budget` form: the three parts of the uncertainty and their total.
///
/// ```
/// use ricemath_pressure::uncertain::Budget;
/// let b = Budget { value: 1.0, from_inputs: 3.0, from_settings: 0.0, scatter: 4.0, total: 5.0, warning: None };
/// assert_eq!(b.total, 5.0);
/// ```
#[must_use]
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Budget<T> {
    /// The value.
    pub value: T,
    /// The part from the inputs of the caller.
    pub from_inputs: T,
    /// The part from the coefficients and other settings.
    pub from_settings: T,
    /// The intrinsic scatter of the relation.
    pub scatter: T,
    /// The square root of the sum of the squares of the three parts.
    pub total: T,
    /// A warning, when one applies.
    pub warning: Option<Warning>,
}

/// Changes a value in log10 (with its standard deviation in dex) to linear form.
///
/// Returns `(value, lower, upper)`: the value and the bounds at one standard deviation.
///
/// ```
/// use ricemath_pressure::uncertain::{linear_from_log10, Measured};
/// let (v, lo, hi) = linear_from_log10(Measured::new(2.0, 0.0).unwrap());
/// assert!((v - 100.0).abs() < 1e-12 && lo == v && hi == v);
/// ```
#[must_use]
pub fn linear_from_log10(value_dex: Measured<f64>) -> (f64, f64, f64) {
    let v = value_dex.value();
    let s = value_dex.std_dev();
    (libm::exp10(v), libm::exp10(v - s), libm::exp10(v + s))
}

/// Changes a linear value and its standard deviation to log10 with a standard deviation in dex.
///
/// The standard deviation is first order: `std_dev / (value ln 10)`.
///
/// # Errors
/// [`Error::OutOfRange`] for `value` that is not finite or not above 0, and for a `std_dev` that is
/// negative or not finite (`BadStdDev` is not used here: the inputs are plain numbers).
///
/// ```
/// use ricemath_pressure::uncertain::log10_from_linear;
/// let m = log10_from_linear(100.0, 0.0).unwrap();
/// assert!((m.value() - 2.0).abs() < 1e-15 && m.std_dev() == 0.0);
/// ```
pub fn log10_from_linear(value: f64, std_dev: f64) -> Result<Measured<f64>, Error> {
    if !(value.is_finite() && value > 0.0) {
        return Err(Error::OutOfRange { argument: "value" });
    }
    if !(std_dev.is_finite() && std_dev >= 0.0) {
        return Err(Error::OutOfRange {
            argument: "std_dev",
        });
    }
    Ok(Measured::from_parts(
        libm::log10(value),
        std_dev / (value * core::f64::consts::LN_10),
    ))
}

/// Crate-private: the square root of a sum of squares, without overflow in the middle.
#[cfg_attr(
    not(test),
    expect(
        dead_code,
        reason = "used by the function tasks that follow and by the tests"
    )
)]
pub(crate) fn root_sum_squares(parts: &[f64]) -> f64 {
    let mut scale = 0.0_f64;
    for p in parts {
        scale = scale.max(p.abs());
    }
    if scale == 0.0 || !scale.is_finite() {
        return scale;
    }
    let mut sum = 0.0;
    for p in parts {
        let r = p / scale;
        sum += r * r;
    }
    scale * libm::sqrt(sum)
}

/// Crate-private: the scatter part of a budget (spec/uncertainty.md section 4).
/// For a result in log10 it is `scatter`; for a linear result it is `ln(10) * value * scatter`.
#[cfg_attr(
    not(test),
    expect(
        dead_code,
        reason = "used by the function tasks that follow and by the tests"
    )
)]
pub(crate) fn scatter_part(value: f64, scatter: f64, result_is_log10: bool) -> f64 {
    if result_is_log10 {
        scatter
    } else {
        core::f64::consts::LN_10 * value.abs() * scatter
    }
}

/// Crate-private: builds a budget from its three parts; `total` is their root sum of squares.
#[cfg_attr(
    not(test),
    expect(
        dead_code,
        reason = "used by the function tasks that follow and by the tests"
    )
)]
pub(crate) fn budget_from_parts(
    value: f64,
    from_inputs: f64,
    from_settings: f64,
    scatter: f64,
    warning: Option<Warning>,
) -> Budget<f64> {
    Budget {
        value,
        from_inputs,
        from_settings,
        scatter,
        total: root_sum_squares(&[from_inputs, from_settings, scatter]),
        warning,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn budget_total_is_root_sum_of_squares() {
        let b = budget_from_parts(1.0, 3.0, 0.0, 4.0, None);
        assert_eq!(b.total, 5.0);
        assert_eq!(budget_from_parts(1.0, 0.0, 0.0, 0.0, None).total, 0.0);
        assert!(
            (root_sum_squares(&[1e200, 1e200]) - 1e200 * core::f64::consts::SQRT_2).abs() < 1e186
        );
    }

    #[test]
    fn scatter_part_log_and_linear() {
        assert_eq!(scatter_part(5.0, 0.2, true), 0.2);
        assert!(
            (scatter_part(-5.0, 0.2, false) - 5.0 * 0.2 * core::f64::consts::LN_10).abs() < 1e-15
        );
        assert_eq!(scatter_part(5.0, 0.0, false), 0.0);
    }
}
