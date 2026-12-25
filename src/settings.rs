//! Settings: cited constants that the user can change.
//!
//! The rules are in `spec/settings.md`. The values here are the lines of `spec/constants.tsv`
//! and `spec/settings.tsv`; the test `tests/settings_data.rs` compares them.

use crate::config::{ConfigError, ConfigErrorKind};
use crate::uncertain::Measured;

const CODATA_CITATION: &str = "CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII; read: direct";

/// The physical constants, in SI units. Each is finite and above 0.
///
/// ```
/// use ricemath_pressure::settings::Constants;
/// assert_eq!(Constants::CODATA2022.speed_of_light.value(), 299_792_458.0);
/// assert_eq!(Constants::by_key("codata2022"), Some(Constants::CODATA2022));
/// ```
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Constants {
    /// Newtonian constant of gravitation, m^3 kg^-1 s^-2.
    pub gravitational_constant: Measured<f64>,
    /// Speed of light in vacuum, m s^-1.
    pub speed_of_light: Measured<f64>,
    /// Planck constant, J s.
    pub planck_constant: Measured<f64>,
    /// Boltzmann constant, J K^-1.
    pub boltzmann_constant: Measured<f64>,
    /// Elementary charge, C.
    pub elementary_charge: Measured<f64>,
    /// Stefan-Boltzmann constant, W m^-2 K^-4.
    pub stefan_boltzmann_constant: Measured<f64>,
    /// The key of the set.
    pub key: &'static str,
    /// The source, the locator and the read value of the set.
    pub citation: &'static str,
}

impl Constants {
    /// The CODATA 2022 recommended values (Table XXXII of the adjustment paper).
    ///
    /// ```
    /// # use ricemath_pressure::settings::Constants;
    /// assert_eq!(Constants::CODATA2022.key, "codata2022");
    /// ```
    pub const CODATA2022: Self = Self {
        gravitational_constant: Measured::from_parts(6.67430e-11, 0.00015e-11),
        speed_of_light: Measured::exact(299_792_458.0),
        planck_constant: Measured::exact(6.626_070_15e-34),
        boltzmann_constant: Measured::exact(1.380_649e-23),
        elementary_charge: Measured::exact(1.602_176_634e-19),
        stefan_boltzmann_constant: Measured::exact(5.670_374_419_184_429_4e-8),
        key: "codata2022",
        citation: CODATA_CITATION,
    };

    /// The keys of the named sets.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Constants;
    /// assert_eq!(Constants::KEYS, &["codata2022"]);
    /// ```
    pub const KEYS: &'static [&'static str] = &["codata2022"];

    /// Finds a named set.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Constants;
    /// assert!(Constants::by_key("none").is_none());
    /// ```
    #[must_use]
    pub fn by_key(key: &str) -> Option<Self> {
        if key == "codata2022" {
            Some(Self::CODATA2022)
        } else {
            None
        }
    }

    fn coefficient(&self, name: &str) -> Option<Measured<f64>> {
        Some(match name {
            "gravitational_constant" => self.gravitational_constant,
            "speed_of_light" => self.speed_of_light,
            "planck_constant" => self.planck_constant,
            "boltzmann_constant" => self.boltzmann_constant,
            "elementary_charge" => self.elementary_charge,
            "stefan_boltzmann_constant" => self.stefan_boltzmann_constant,
            _ => return None,
        })
    }
}

/// All settings of the library.
///
/// ```
/// use ricemath_pressure::settings::Settings;
/// let mut s = Settings::DEFAULT;
/// assert_eq!(s, Settings::default());
/// s.constants.speed_of_light = ricemath_pressure::uncertain::Measured::exact(3.0e8);
/// assert_ne!(s, Settings::DEFAULT);
/// ```
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Settings {
    /// The physical constants.
    pub constants: Constants,
}

impl Default for Settings {
    fn default() -> Self {
        Self::DEFAULT
    }
}

/// One line of `spec/settings.tsv`: the description of a setting.
///
/// ```
/// use ricemath_pressure::settings::Settings;
/// assert_eq!(Settings::info()[0].key, "constants");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SettingInfo {
    /// The key (the field name).
    pub key: &'static str,
    /// The unit; empty for a set.
    pub unit: &'static str,
    /// The citation key or the file of the citations.
    pub citation: &'static str,
    /// The locator; empty when none.
    pub locator: &'static str,
    /// True when the default is exact.
    pub exact: bool,
    /// The description.
    pub text: &'static str,
}

/// A numeric key of the table: the functions that read and write one number, and its range.
pub(crate) struct NumEntry {
    pub(crate) key: &'static str,
    pub(crate) get: fn(&Settings) -> Measured<f64>,
    pub(crate) put: fn(&mut Settings, Measured<f64>),
    pub(crate) min: f64,
    pub(crate) max: f64,
    pub(crate) min_open: bool,
}

impl NumEntry {
    pub(crate) fn in_range(&self, v: f64) -> bool {
        v.is_finite()
            && v <= self.max
            && if self.min_open {
                v > self.min
            } else {
                v >= self.min
            }
    }
}

/// A set field of the table: selects a named set by key (false when the key is unknown).
pub(crate) struct SetEntry {
    pub(crate) key: &'static str,
    pub(crate) select: fn(&mut Settings, &str) -> bool,
    /// The key of the set that the settings hold now.
    pub(crate) current: fn(&Settings) -> &'static str,
}

macro_rules! constant_entry {
    ($key:literal, $field:ident) => {
        NumEntry {
            key: concat!("constants.", $key),
            get: |s| s.constants.$field,
            put: |s, m| s.constants.$field = m,
            min: 0.0,
            max: f64::INFINITY,
            min_open: true,
        }
    };
}

/// The table of numeric keys. A task that adds a setting adds entries here.
pub(crate) static NUM_TABLE: &[NumEntry] = &[
    constant_entry!("gravitational_constant", gravitational_constant),
    constant_entry!("speed_of_light", speed_of_light),
    constant_entry!("planck_constant", planck_constant),
    constant_entry!("boltzmann_constant", boltzmann_constant),
    constant_entry!("elementary_charge", elementary_charge),
    constant_entry!("stefan_boltzmann_constant", stefan_boltzmann_constant),
];

/// The table of set fields.
pub(crate) static SET_TABLE: &[SetEntry] = &[SetEntry {
    key: "constants",
    select: |s, name| match Constants::by_key(name) {
        Some(c) => {
            s.constants = c;
            true
        }
        None => false,
    },
    current: |s| s.constants.key,
}];

static INFO: &[SettingInfo] = &[SettingInfo {
    key: "constants",
    unit: "",
    citation: "spec/constants.tsv",
    locator: "",
    exact: false,
    text: "The physical constants. Each constant is finite and above 0.",
}];

pub(crate) fn num_entry(key: &str) -> Option<&'static NumEntry> {
    NUM_TABLE.iter().find(|e| e.key == key)
}

pub(crate) fn set_entry(key: &str) -> Option<&'static SetEntry> {
    SET_TABLE.iter().find(|e| e.key == key)
}

fn err(kind: ConfigErrorKind) -> ConfigError {
    ConfigError {
        kind,
        line: 0,
        start: 0,
        end: 0,
    }
}

impl Settings {
    /// The default settings.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Settings;
    /// assert_eq!(Settings::DEFAULT.constants.key, "codata2022");
    /// ```
    pub const DEFAULT: Self = Self {
        constants: Constants::CODATA2022,
    };

    /// One entry for each numeric field and each set field, in the order of `spec/settings.tsv`.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Settings;
    /// assert_eq!(Settings::info().len(), 1);
    /// ```
    #[must_use]
    pub fn info() -> &'static [SettingInfo] {
        INFO
    }

    /// Reads a number by key. `name_sd` reads the standard deviation of `name` (as the `value`).
    ///
    /// ```
    /// # use ricemath_pressure::settings::Settings;
    /// let s = Settings::DEFAULT;
    /// assert_eq!(s.get("constants.speed_of_light").unwrap().value(), 299_792_458.0);
    /// assert_eq!(s.get("constants.gravitational_constant_sd").unwrap().value(), 0.00015e-11);
    /// assert!(s.get("nope").is_none());
    /// ```
    #[must_use]
    pub fn get(&self, key: &str) -> Option<Measured<f64>> {
        if let Some(e) = num_entry(key) {
            return Some((e.get)(self));
        }
        let base = key.strip_suffix("_sd")?;
        let e = num_entry(base)?;
        Some(Measured::exact((e.get)(self).std_dev()))
    }

    /// Sets a number by key. For `name_sd` the `value` of the argument becomes the standard deviation.
    ///
    /// # Errors
    /// A [`ConfigError`] (line 0) of kind `UnknownKey`, `OutOfRange` or `NegativeStdDev`.
    /// The settings are not changed when it fails.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Settings;
    /// # use ricemath_pressure::uncertain::Measured;
    /// let mut s = Settings::DEFAULT;
    /// s.set("constants.speed_of_light", Measured::exact(3.0e8)).unwrap();
    /// assert_eq!(s.get("constants.speed_of_light").unwrap().value(), 3.0e8);
    /// assert!(s.set("constants.speed_of_light", Measured::exact(-1.0)).is_err());
    /// ```
    pub fn set(&mut self, key: &str, value: Measured<f64>) -> Result<(), ConfigError> {
        if let Some(e) = num_entry(key) {
            if !e.in_range(value.value()) {
                return Err(err(ConfigErrorKind::OutOfRange));
            }
            (e.put)(self, value);
            return Ok(());
        }
        let e = key
            .strip_suffix("_sd")
            .and_then(num_entry)
            .ok_or_else(|| err(ConfigErrorKind::UnknownKey))?;
        let sd = value.value();
        if sd.is_nan() || sd < 0.0 {
            return Err(err(ConfigErrorKind::NegativeStdDev));
        }
        if !sd.is_finite() {
            return Err(err(ConfigErrorKind::OutOfRange));
        }
        let old = (e.get)(self);
        (e.put)(self, Measured::from_parts(old.value(), sd));
        Ok(())
    }

    /// Sets a number by key to the fraction `num/den`, with a standard deviation of 0.
    ///
    /// # Errors
    /// `BadNumber` (line 0) for a fraction that [`crate::exact::fraction`] refuses; the errors of
    /// [`Settings::set`] for the key and the range. The settings are not changed when it fails.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Settings;
    /// let mut s = Settings::DEFAULT;
    /// s.set_fraction("constants.gravitational_constant", 1, 4).unwrap();
    /// assert_eq!(s.get("constants.gravitational_constant").unwrap().value(), 0.25);
    /// assert!(s.set_fraction("constants.speed_of_light", 1, 0).is_err());
    /// ```
    pub fn set_fraction(&mut self, key: &str, num: i64, den: i64) -> Result<(), ConfigError> {
        let v = crate::exact::fraction(num, den).ok_or_else(|| err(ConfigErrorKind::BadNumber))?;
        self.set(key, Measured::exact(v))
    }

    /// Selects a named set for a set field.
    ///
    /// # Errors
    /// `UnknownKey` when `key` is not a set field; `UnknownSet` when `set_key` is not a named set of that field.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Settings;
    /// let mut s = Settings::DEFAULT;
    /// s.set_named("constants", "codata2022").unwrap();
    /// assert!(s.set_named("constants", "other").is_err());
    /// ```
    pub fn set_named(&mut self, key: &str, set_key: &str) -> Result<(), ConfigError> {
        let e = set_entry(key).ok_or_else(|| err(ConfigErrorKind::UnknownKey))?;
        if (e.select)(self, set_key) {
            Ok(())
        } else {
            Err(err(ConfigErrorKind::UnknownSet))
        }
    }

    /// Checks that each value is finite and in its range (the ranges of `spec/settings.tsv`).
    ///
    /// # Errors
    /// `OutOfRange` (line 0) for a value outside its range, `NegativeStdDev` for a bad standard deviation.
    ///
    /// ```
    /// # use ricemath_pressure::settings::Settings;
    /// assert!(Settings::DEFAULT.validate().is_ok());
    /// ```
    pub fn validate(&self) -> Result<(), ConfigError> {
        for e in NUM_TABLE {
            let m = (e.get)(self);
            if !e.in_range(m.value()) {
                return Err(err(ConfigErrorKind::OutOfRange));
            }
            if !(m.std_dev().is_finite() && m.std_dev() >= 0.0) {
                return Err(err(ConfigErrorKind::NegativeStdDev));
            }
        }
        Ok(())
    }
}

/// One coefficient of a named set of any kind.
///
/// ```
/// use ricemath_pressure::settings::named_set_value;
/// assert_eq!(named_set_value("codata2022", "planck_constant").unwrap().value(), 6.626_070_15e-34);
/// assert!(named_set_value("codata2022", "nope").is_none());
/// ```
#[must_use]
pub fn named_set_value(set_key: &str, coefficient: &str) -> Option<Measured<f64>> {
    Constants::by_key(set_key)?.coefficient(coefficient)
}
