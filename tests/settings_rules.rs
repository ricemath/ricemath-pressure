//! Tests of spec/settings.md section 6 and spec/uncertainty.md section 1.

use ricemath_pressure::Error;
use ricemath_pressure::config::ConfigErrorKind as K;
use ricemath_pressure::settings::{Constants, Settings, named_set_value};
use ricemath_pressure::uncertain::{
    Measured, Unavailable, Uncertain, UncertainError, Warning, WarningKind, linear_from_log10,
    log10_from_linear,
};

fn env_err(text: &str) -> ricemath_pressure::ConfigError {
    let mut settings = Settings::DEFAULT;
    settings.apply_env_text(text).unwrap_err()
}

fn err_of(text: &str) -> ricemath_pressure::ConfigError {
    Settings::from_yaml(text).unwrap_err()
}

#[test]
#[expect(
    clippy::cognitive_complexity,
    reason = "one test lists every error kind with its line and byte range"
)]
fn error_kinds_give_line_and_byte_range() {
    let t = "pressure:\n  constants.gravity: 1\n";
    let e = err_of(t);
    assert_eq!((e.kind, e.line), (K::UnknownKey, 2));
    assert_eq!(&t[e.start as usize..e.end as usize], "constants.gravity");

    let t = "pressure:\n  constants: codata1900\n";
    let e = err_of(t);
    assert_eq!(e.kind, K::UnknownSet);
    assert_eq!(&t[e.start as usize..e.end as usize], "codata1900");

    let t = "pressure:\n  constants.speed_of_light: fast\n";
    let e = err_of(t);
    assert_eq!(e.kind, K::BadNumber);
    assert_eq!(&t[e.start as usize..e.end as usize], "fast");

    let t = "pressure:\n  constants.speed_of_light: -5\n";
    let e = err_of(t);
    assert_eq!(e.kind, K::OutOfRange);
    assert_eq!(&t[e.start as usize..e.end as usize], "-5");

    let t = "pressure:\n  constants.speed_of_light_sd: -5\n";
    let e = err_of(t);
    assert_eq!(e.kind, K::NegativeStdDev);
    assert_eq!(&t[e.start as usize..e.end as usize], "-5");

    let t = "pressure:\n  constants.speed_of_light: 3\n  constants.speed_of_light: 4\n";
    let e = err_of(t);
    assert_eq!((e.kind, e.line), (K::DuplicateKey, 3));
    assert_eq!(
        &t[e.start as usize..e.end as usize],
        "constants.speed_of_light"
    );

    let t = "pressure:\npressure:\n";
    let e = err_of(t);
    assert_eq!((e.kind, e.line), (K::DuplicateSection, 2));
    assert_eq!(&t[e.start as usize..e.end as usize], "pressure");

    let t = "pressure:\n\tconstants: codata2022\n";
    assert_eq!(err_of(t).kind, K::BadSyntax);

    let t = "pressure:\n  constants:\n    set:\n      deep: 1\n";
    let e = err_of(t);
    assert_eq!((e.kind, e.line), (K::TooDeep, 4));
    assert_eq!(&t[e.start as usize..e.end as usize], "deep: 1");

    for t in [
        "pressure:\n  constants:\n    - a\n",
        "pressure: {a: 1}\n",
        "pressure:\n  a: &x 1\n",
        "pressure:\n  a: [1]\n",
    ] {
        assert_eq!(err_of(t).kind, K::NotSupported, "{t:?}");
    }
    assert_eq!(
        err_of("pressure:\n  constants.speed_of_light 3\n").kind,
        K::BadSyntax
    );
    assert_eq!(err_of("pressure:\n  constants:\n").kind, K::BadSyntax);
}

#[test]
fn env_errors_and_forms() {
    let t = "# c\nexport RICEMATH_PRESSURE_NOPE=1\n";
    let e = env_err(t);
    assert_eq!((e.kind, e.line), (K::UnknownKey, 2));
    assert_eq!(
        &t[e.start as usize..e.end as usize],
        "RICEMATH_PRESSURE_NOPE"
    );
    let e = env_err("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT\n");
    assert_eq!(e.kind, K::BadSyntax);
    let e = env_err("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=\"3\n");
    assert_eq!(e.kind, K::BadSyntax);
    let mut s = Settings::DEFAULT;
    assert!(
        s.apply_env_var("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT_SD", "5")
            .unwrap()
    );
    assert_eq!(s.get("constants.speed_of_light").unwrap().std_dev(), 5.0);
    assert_eq!(
        s.apply_env_var("RICEMATH_PRESSURE_BAD", "1")
            .unwrap_err()
            .kind,
        K::UnknownKey
    );
    assert_eq!(
        s.apply_env_var("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "x")
            .unwrap_err()
            .kind,
        K::BadNumber
    );
    assert!(!s.apply_env_var("OTHER", "1").unwrap());
}

#[test]
fn yaml_forms_accepted() {
    let text = "---\n# top\nother:\n  - a\npressure:   # section\n  constants:\n    set: codata2022\n    speed_of_light: 3e8   # c\n    speed_of_light_sd: 2\n";
    let settings = Settings::from_yaml(text).unwrap();
    let speed = settings.get("constants.speed_of_light").unwrap();
    assert_eq!((speed.value(), speed.std_dev()), (3e8, 2.0));
    // No section: nothing is set, and it is not an error.
    assert_eq!(
        Settings::from_yaml("other:\n  a: 1\n").unwrap(),
        Settings::DEFAULT
    );
    assert_eq!(Settings::from_yaml("").unwrap(), Settings::DEFAULT);
    // Order of lines: a set replaces first, then the coefficients.
    let a = Settings::from_yaml(
        "pressure:\n  constants.speed_of_light: 3e8\n  constants: codata2022\n",
    )
    .unwrap();
    let b = Settings::from_yaml(
        "pressure:\n  constants: codata2022\n  constants.speed_of_light: 3e8\n",
    )
    .unwrap();
    assert_eq!(a, b);
}

#[test]
fn error_leaves_settings_unchanged() {
    let mut s = Settings::DEFAULT;
    assert!(
        s.apply_yaml("pressure:\n  constants.speed_of_light: 3e8\n  constants.gravity: 1\n")
            .is_err()
    );
    assert_eq!(s, Settings::DEFAULT);
    assert!(
        s.apply_env_text(
            "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=3e8\nRICEMATH_PRESSURE_X=1\n"
        )
        .is_err()
    );
    assert_eq!(s, Settings::DEFAULT);
}

#[test]
fn access_by_name() {
    let mut s = Settings::DEFAULT;
    s.set("constants.speed_of_light", Measured::new(3e8, 1.0).unwrap())
        .unwrap();
    assert_eq!(
        s.get("constants.speed_of_light"),
        Some(Measured::new(3e8, 1.0).unwrap())
    );
    s.set("constants.speed_of_light_sd", Measured::exact(7.0))
        .unwrap();
    assert_eq!(s.get("constants.speed_of_light_sd").unwrap().value(), 7.0);
    assert_eq!(
        s.set("constants.speed_of_light_sd", Measured::exact(-1.0))
            .unwrap_err()
            .kind,
        K::NegativeStdDev
    );
    assert_eq!(
        s.set("constants.speed_of_light", Measured::exact(f64::NAN))
            .unwrap_err()
            .kind,
        K::OutOfRange
    );
    assert_eq!(
        s.set("nope", Measured::exact(1.0)).unwrap_err().kind,
        K::UnknownKey
    );
    assert_eq!(
        s.set_named("constants", "x").unwrap_err().kind,
        K::UnknownSet
    );
    assert_eq!(
        s.set_named("nope", "codata2022").unwrap_err().kind,
        K::UnknownKey
    );
    s.set_named("constants", "codata2022").unwrap();
    assert_eq!(s, Settings::DEFAULT);
    assert!(named_set_value("codata2022", "speed_of_light").is_some());
    assert!(named_set_value("nope", "speed_of_light").is_none());
}

#[test]
fn validate_checks_public_fields() {
    let mut s = Settings::DEFAULT;
    assert!(s.validate().is_ok());
    s.constants.planck_constant = Measured::exact(0.0);
    assert_eq!(s.validate().unwrap_err().kind, K::OutOfRange);
    s.constants.planck_constant = Measured::exact(f64::INFINITY);
    assert!(s.validate().is_err());
    s = Settings::DEFAULT;
    s.constants.speed_of_light = Measured::exact(f64::NAN);
    assert!(s.validate().is_err());
}

#[test]
fn written_text_reads_back_and_fingerprint_follows() {
    let d = Settings::DEFAULT;
    assert_eq!(Settings::from_yaml(&d.yaml().to_string()).unwrap(), d);
    let mut c = d;
    c.apply_yaml("pressure:\n  constants.speed_of_light: 3e8\n  constants.speed_of_light_sd: 1.5\n  constants.planck_constant: 6.6e-34\n").unwrap();
    assert_eq!(Settings::from_yaml(&c.yaml().to_string()).unwrap(), c);
    assert_eq!(d.fingerprint(), Settings::DEFAULT.fingerprint());
    assert_ne!(d.fingerprint(), c.fingerprint());
    assert!(
        d.yaml()
            .to_string()
            .lines()
            .all(|l| l.ends_with(':') || l.contains("# "))
    );
    assert_eq!(Constants::KEYS, ["codata2022"]);
}

#[test]
fn uncertain_types() {
    assert_eq!(
        Measured::new(1.0, -1.0),
        Err(UncertainError::BadStdDev { input: "" })
    );
    assert!(Measured::new(1.0, f64::NAN).is_err());
    assert!(Measured::new(1.0, f64::INFINITY).is_err());
    assert_eq!(Measured::new(f64::NAN, 0.0).unwrap().std_dev(), 0.0);
    assert_eq!(
        UncertainError::BadStdDev { input: "" }.to_string(),
        "std_dev is negative, infinite or NaN"
    );
    assert_eq!(
        UncertainError::BadCorrelation {
            reason: "is not symmetric"
        }
        .to_string(),
        "correlation matrix is not symmetric"
    );
    assert_eq!(
        UncertainError::from(Error::NotFinite { argument: "d" }),
        UncertainError::Plain(Error::NotFinite { argument: "d" })
    );
    assert_eq!(
        UncertainError::Unavailable(Unavailable { reason: "seam" }).to_string(),
        "unavailable: seam"
    );
    let w = Warning {
        kind: WarningKind::OutsideCalibration,
        input: "d",
    };
    assert_eq!(w.to_string(), "outside_calibration: d");
    let u = Uncertain {
        value: 1.5,
        std_dev: 0.25,
        warning: Some(w),
    };
    assert_eq!(
        u.to_string(),
        "1.5 +/- 0.25 (warning: outside_calibration: d)"
    );
    assert_eq!(
        Error::OutOfRange { argument: "p" }.to_string(),
        "argument `p` is outside its range"
    );
    assert!(
        Error::NotFinite { argument: "p" }
            .to_string()
            .contains("`p`")
    );
}

#[test]
fn log_helpers() {
    let (v, lo, hi) = linear_from_log10(Measured::new(2.0, 0.5).unwrap());
    assert!((v - 100.0).abs() < 1e-10);
    assert!((lo - 100.0 / 10f64.sqrt()).abs() < 1e-9 && (hi - 100.0 * 10f64.sqrt()).abs() < 1e-8);
    let m = log10_from_linear(1000.0, 10.0).unwrap();
    assert!((m.value() - 3.0).abs() < 1e-15);
    assert!((m.std_dev() - 10.0 / (1000.0 * 10f64.ln())).abs() < 1e-15);
    assert!(log10_from_linear(0.0, 1.0).is_err());
    assert!(log10_from_linear(-1.0, 1.0).is_err());
    assert!(log10_from_linear(1.0, -1.0).is_err());
    assert!(log10_from_linear(f64::NAN, 1.0).is_err());
}
