//! Exact numbers: a fraction of two integers, rounded to `f64` one time only.
//!
//! The rule is in `spec/exact.md`.

/// The largest size of a numerator or a denominator: 2^53.
const LIMIT: i64 = 1 << 53;

/// The `f64` nearest to the fraction `num/den`.
///
/// Returns `None` when `den` is below 1, or when `num` or `den` is above 2^53 in size. With these
/// limits the two conversions are exact and the one division is correctly rounded.
///
/// ```
/// use ricemath_pressure::exact::fraction;
/// assert_eq!(fraction(1, 4), Some(0.25));
/// assert_eq!(fraction(1, 0), None);
/// assert_eq!(fraction(i64::MIN, 1), None);
/// ```
#[must_use]
#[expect(
    clippy::cast_precision_loss,
    reason = "both parts are at most 2^53 in size: the casts are exact"
)]
pub const fn fraction(num: i64, den: i64) -> Option<f64> {
    if den < 1 || den > LIMIT || num > LIMIT || num < -LIMIT {
        return None;
    }
    Some(num as f64 / den as f64)
}

/// The same value as [`fraction`], for a `const` item. A fraction that `fraction` refuses stops the build.
#[expect(
    clippy::panic,
    reason = "a refused fraction in a const item stops the build"
)]
pub(crate) const fn ratio(num: i64, den: i64) -> f64 {
    match fraction(num, den) {
        Some(v) => v,
        None => panic!("exact::ratio: the fraction is refused"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const HALF: f64 = ratio(1, 2);

    #[test]
    #[expect(
        clippy::float_cmp_const,
        reason = "the exact constant is compared bit for bit"
    )]
    fn limits() {
        assert_eq!(fraction(LIMIT, 1), Some(9_007_199_254_740_992.0));
        assert_eq!(fraction(LIMIT + 1, 1), None);
        assert_eq!(fraction(1, -1), None);
        assert_eq!(fraction(-LIMIT - 1, 1), None);
        assert_eq!(HALF, 0.5);
    }
}
