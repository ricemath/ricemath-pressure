//! Formulas for pressure vessels, thick cylinders and process piping with stated limits and uncertainty.
//!
//! This library holds the short formulas for vessels and pipes under pressure: thin and thick
//! cylinders, shrink fits, code-type thickness formulas, external pressure, autofrettage, burst,
//! thermal stress, pipe stress and saddle supports.
//!
//! Three rules make it different from code that is written again for each paper:
//!
//! 1. A function holds only the form of a formula. Each number that a paper measured, fitted or chose is a
//!    setting with a citation, and the caller can change it.
//! 2. Each number is measured (a value and a standard deviation) or exact, and each result can carry its
//!    standard deviation.
//! 3. The library is `no_std`, does not allocate memory and has one dependency (`libm`).
//!
//! For a system without the standard library, set this dependency in `Cargo.toml`:
//!
//! ```toml
//! [dependencies]
//! ricemath-pressure = { version = "0.1.0", default-features = false }
//! ```
//!
//! The `std` feature adds `std::error::Error` for the error types. The `simd` feature enables opt-in
//! SIMD kernels for batch calls.
//!
//! Status: in development. The first functions are not yet in this version.
#![cfg_attr(not(feature = "std"), no_std)]
#![forbid(unsafe_code)]

pub mod batch;
pub mod config;
pub mod cylinder;
pub mod error;
pub mod exact;
pub mod external;
pub mod limit;
pub mod piping;
pub mod settings;
pub mod thickness;
pub mod uncertain;

pub use config::{ConfigError, ConfigErrorKind};
pub use error::Error;
pub use settings::{Constants, SettingInfo, Settings};
pub use uncertain::{
    Budget, Field, Measured, Propagated, Unavailable, Uncertain, UncertainError, Warning,
    WarningKind,
};

// All transcendental mathematics of this library goes through `libm`.
use libm as _;
