//! The error type of the library.
//!
//! Each variant names the argument that caused it, so a caller can show the user what to change.

use core::fmt;

/// The plain error of the library.
///
/// The enum is `#[non_exhaustive]`: later versions can add variants.
///
/// ```
/// use ricemath_pressure::Error;
/// let e = Error::OutOfRange { argument: "pressure" };
/// assert_eq!(e.to_string(), "argument `pressure` is outside its range");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[non_exhaustive]
pub enum Error {
    /// An argument is outside the range where the formula is defined.
    OutOfRange {
        /// The name of the argument.
        argument: &'static str,
    },
    /// A result is not a finite number.
    NotFinite {
        /// The name of the argument whose value led to the result.
        argument: &'static str,
    },
    /// A value in the settings is invalid (not finite or outside its range).
    BadSetting {
        /// The key of the setting (for example `constants.speed_of_light`).
        setting: &'static str,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::OutOfRange { argument } => {
                write!(f, "argument `{argument}` is outside its range")
            }
            Self::NotFinite { argument } => {
                write!(f, "the result is not finite for argument `{argument}`")
            }
            Self::BadSetting { setting } => write!(f, "setting `{setting}` is not valid"),
        }
    }
}

#[cfg(feature = "std")]
impl core::error::Error for Error {}
