//! Batch calls: slices in, a slice out.
//!
//! A batch call takes one slice for each input and writes the results into a slice of the caller. The
//! result of element `i` has the same bits as the plain function called with element `i` of each input.
//! The calls do not allocate memory; they work in chunks of at most 64 elements.
//!
//! All slices have the length of the result slice; a different length is a [`BatchError`] and nothing is
//! written. An element with an invalid input gets NaN. The call goes on with the other elements and
//! returns `Ok(Some(ElementError))` with the first such index and the error of the plain function. When
//! all elements are valid it returns `Ok(None)`.
//!
//! The kernel is [`batch_kernel`], today `"scalar"`: a loop of the plain function.

use crate::error::Error;
use core::fmt;

mod kernel;

/// The error of a batch call with slices of different lengths.
///
/// ```
/// use ricemath_pressure::batch::{BatchError, saddle_shear_stress_batch};
/// let mut out = [0.0; 2];
/// let e = saddle_shear_stress_batch(&[1.0, 2.0], &[1.0], &[1.0, 1.0], &mut out).unwrap_err();
/// assert_eq!(e, BatchError::LengthMismatch { argument: "r", expected: 2, found: 1 });
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[non_exhaustive]
pub enum BatchError {
    /// The slice of an argument has not the length of the result slice.
    LengthMismatch {
        /// The name of the argument .
        argument: &'static str,
        /// The length of the result slice.
        expected: usize,
        /// The length of the slice of the argument.
        found: usize,
    },
}

impl fmt::Display for BatchError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::LengthMismatch {
                argument,
                expected,
                found,
            } => write!(
                f,
                "slice of argument `{argument}` has length {found}, the result slice has length {expected}"
            ),
        }
    }
}

#[cfg(feature = "std")]
impl core::error::Error for BatchError {}

/// The first element of a batch call with an invalid input.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ElementError {
    /// The index of the element. Its result is NaN.
    pub index: usize,
    /// The error of the plain function for this element.
    pub error: Error,
}

/// The name of the kernel set of the batch calls: `"scalar"`.
///
/// ```
/// assert_eq!(ricemath_pressure::batch::batch_kernel(), "scalar");
/// ```
#[must_use]
pub fn batch_kernel() -> &'static str {
    kernel::NAME
}

fn check_len(argument: &'static str, found: usize, expected: usize) -> Result<(), BatchError> {
    if found == expected {
        Ok(())
    } else {
        Err(BatchError::LengthMismatch {
            argument,
            expected,
            found,
        })
    }
}

macro_rules! batch_body {
    ($kernel:ident, $out:ident, [$($a:ident),+]) => {{
        let n = $out.len();
        $( check_len(stringify!($a), $a.len(), n)?; )+
        let mut first = None;
        let mut start = 0;
        while start < n {
            let end = if n - start > kernel::CHUNK { start + kernel::CHUNK } else { n };
            let bad = kernel::$kernel($(&$a[start..end],)+ &mut $out[start..end]);
            if first.is_none() {
                if let Some((i, error)) = bad {
                    first = Some(ElementError { index: start + i, error });
                }
            }
            start = end;
        }
        Ok(first)
    }};
}

/// Batch form of [`pipe_pressure_thickness`](crate::piping::pipe_pressure_thickness).
///
/// Slices `p` (Pa), `d_o` (m), `s` (Pa) and the result `out` (m) have the same length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::pipe_pressure_thickness_batch;
/// use ricemath_pressure::piping::pipe_pressure_thickness;
/// let (p, d, s) = ([1e6, 5e6], [0.1, 0.2], [1e8, 1.4e8]);
/// let mut out = [0.0; 2];
/// assert!(pipe_pressure_thickness_batch(&p, &d, &s, &mut out).unwrap().is_none());
/// assert_eq!(out[1].to_bits(), pipe_pressure_thickness(p[1], d[1], s[1]).unwrap().to_bits());
/// ```
pub fn pipe_pressure_thickness_batch(
    p: &[f64],
    d_o: &[f64],
    s: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(pipe_pressure_thickness, out, [p, d_o, s])
}

/// Batch form of [`pipe_pressure_thickness_simple`](crate::piping::pipe_pressure_thickness_simple).
///
/// Slices `p` (Pa), `d_o` (m), `s` (Pa) and the result `out` (m) have the same length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::pipe_pressure_thickness_simple_batch;
/// use ricemath_pressure::piping::pipe_pressure_thickness_simple;
/// let (p, d, s) = ([1e6, 5e6], [0.1, 0.2], [1e8, 1.4e8]);
/// let mut out = [0.0; 2];
/// assert!(pipe_pressure_thickness_simple_batch(&p, &d, &s, &mut out).unwrap().is_none());
/// let one = pipe_pressure_thickness_simple(p[0], d[0], s[0]).unwrap();
/// assert_eq!(out[0].to_bits(), one.to_bits());
/// ```
pub fn pipe_pressure_thickness_simple_batch(
    p: &[f64],
    d_o: &[f64],
    s: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(pipe_pressure_thickness_simple, out, [p, d_o, s])
}

/// Batch form of [`pipe_bending_stress`](crate::piping::pipe_bending_stress).
///
/// Slices `m_in`, `m_out` (N m), `i_in`, `i_out`, `z` (m^3) and the result `out` (Pa) have the same
/// length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::pipe_bending_stress_batch;
/// use ricemath_pressure::piping::pipe_bending_stress;
/// let mut out = [0.0; 2];
/// let r = pipe_bending_stress_batch(
///     &[3000.0, 1.0], &[4000.0, 1.0], &[1.0, 1.0], &[1.0, 1.0], &[1e-4, 0.0], &mut out,
/// );
/// assert_eq!(r.unwrap().unwrap().index, 1);
/// assert_eq!(out[0].to_bits(), pipe_bending_stress(3000.0, 4000.0, 1.0, 1.0, 1e-4).unwrap().to_bits());
/// assert!(out[1].is_nan());
/// ```
pub fn pipe_bending_stress_batch(
    m_in: &[f64],
    m_out: &[f64],
    i_in: &[f64],
    i_out: &[f64],
    z: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(pipe_bending_stress, out, [m_in, m_out, i_in, i_out, z])
}

/// Batch form of [`pipe_displacement_stress`](crate::piping::pipe_displacement_stress).
///
/// Slices `s_a`, `s_b`, `s_t` (Pa) and the result `out` (Pa) have the same length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::pipe_displacement_stress_batch;
/// use ricemath_pressure::piping::pipe_displacement_stress;
/// let mut out = [0.0; 1];
/// assert!(pipe_displacement_stress_batch(&[-1e7], &[2e7], &[2e7], &mut out).unwrap().is_none());
/// assert_eq!(out[0].to_bits(), pipe_displacement_stress(-1e7, 2e7, 2e7).unwrap().to_bits());
/// ```
pub fn pipe_displacement_stress_batch(
    s_a: &[f64],
    s_b: &[f64],
    s_t: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(pipe_displacement_stress, out, [s_a, s_b, s_t])
}

/// Batch form of [`saddle_shear_stress`](crate::piping::saddle_shear_stress).
///
/// Slices `v` (N), `r`, `t` (m) and the result `out` (Pa) have the same length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::saddle_shear_stress_batch;
/// use ricemath_pressure::piping::saddle_shear_stress;
/// let mut out = [0.0; 1];
/// assert!(saddle_shear_stress_batch(&[5e4], &[1.0], &[0.01], &mut out).unwrap().is_none());
/// assert_eq!(out[0].to_bits(), saddle_shear_stress(5e4, 1.0, 0.01).unwrap().to_bits());
/// ```
pub fn saddle_shear_stress_batch(
    v: &[f64],
    r: &[f64],
    t: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(saddle_shear_stress, out, [v, r, t])
}

/// Batch form of [`saddle_longitudinal_stress`](crate::piping::saddle_longitudinal_stress).
///
/// Slices `m` (N m), `r`, `t` (m), `k1` and the result `out` (Pa) have the same length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::saddle_longitudinal_stress_batch;
/// use ricemath_pressure::piping::saddle_longitudinal_stress;
/// let mut out = [0.0; 1];
/// assert!(saddle_longitudinal_stress_batch(&[1e5], &[1.0], &[0.01], &[1.0], &mut out)
///     .unwrap().is_none());
/// assert_eq!(out[0].to_bits(), saddle_longitudinal_stress(1e5, 1.0, 0.01, 1.0).unwrap().to_bits());
/// ```
pub fn saddle_longitudinal_stress_batch(
    m: &[f64],
    r: &[f64],
    t: &[f64],
    k1: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(saddle_longitudinal_stress, out, [m, r, t, k1])
}

/// Batch form of [`cylinder_thickness_hoop`](crate::thickness::cylinder_thickness_hoop).
///
/// Slices `p` (Pa), `r` (m), `s` (Pa), `e` and the result `out` (m) have the same length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::cylinder_thickness_hoop_batch;
/// use ricemath_pressure::thickness::cylinder_thickness_hoop;
/// let mut out = [0.0; 1];
/// assert!(cylinder_thickness_hoop_batch(&[2e6], &[0.5], &[1.38e8], &[0.85], &mut out)
///     .unwrap().is_none());
/// let one = cylinder_thickness_hoop(2e6, 0.5, 1.38e8, 0.85).unwrap();
/// assert_eq!(out[0].to_bits(), one.to_bits());
/// ```
pub fn cylinder_thickness_hoop_batch(
    p: &[f64],
    r: &[f64],
    s: &[f64],
    e: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(cylinder_thickness_hoop, out, [p, r, s, e])
}

/// Batch form of [`cylinder_pressure_hoop`](crate::thickness::cylinder_pressure_hoop).
///
/// Slices `t`, `r` (m), `s` (Pa), `e` and the result `out` (Pa) have the same length.
///
/// # Errors
/// [`BatchError::LengthMismatch`] for a slice of another length. An element with an invalid input
/// gets NaN and the first such element is in the `Ok(Some(..))` value.
///
/// ```
/// use ricemath_pressure::batch::cylinder_pressure_hoop_batch;
/// use ricemath_pressure::thickness::cylinder_pressure_hoop;
/// let mut out = [0.0; 1];
/// assert!(cylinder_pressure_hoop_batch(&[0.01], &[0.5], &[1.38e8], &[0.85], &mut out)
///     .unwrap().is_none());
/// let one = cylinder_pressure_hoop(0.01, 0.5, 1.38e8, 0.85).unwrap();
/// assert_eq!(out[0].to_bits(), one.to_bits());
/// ```
pub fn cylinder_pressure_hoop_batch(
    t: &[f64],
    r: &[f64],
    s: &[f64],
    e: &[f64],
    out: &mut [f64],
) -> Result<Option<ElementError>, BatchError> {
    batch_body!(cylinder_pressure_hoop, out, [t, r, s, e])
}
