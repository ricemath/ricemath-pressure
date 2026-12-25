//! Tests of `spec/exact.md`: the module `exact`, fractions in config text and the gate check.
//! The reference bits come from `tools/oracle/exact_numbers.py`.

use ricemath_pressure::exact::fraction;
use ricemath_pressure::settings::Settings;
use ricemath_pressure::uncertain::Measured;
use std::fs;

struct Line {
    id: String,
    num: Option<i64>,
    den: Option<i64>,
    bits: u64,
}

fn lines() -> Vec<Line> {
    let text = fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/tests/fixtures/exact_numbers.tsv"
    ))
    .expect("read fixture");
    text.lines()
        .skip(1)
        .map(|l| {
            let c: Vec<&str> = l.split('\t').collect();
            Line {
                id: c[0].to_string(),
                num: c[1].parse().ok(),
                den: c[2].parse().ok(),
                bits: u64::from_str_radix(c[3], 16).unwrap(),
            }
        })
        .collect()
}

const fn made(num: i64, den: i64) -> f64 {
    match fraction(num, den) {
        Some(v) => v,
        None => panic!("refused"),
    }
}

#[test]
fn fraction_gives_the_bits_of_each_line() {
    let all = lines();
    assert!(all.len() >= 15);
    for l in all.iter().filter(|l| l.num.is_some()) {
        let v = fraction(l.num.unwrap(), l.den.unwrap()).unwrap();
        assert_eq!(v.to_bits(), l.bits, "{}", l.id);
    }
}

#[test]
fn a_const_made_with_the_function_has_the_same_bits() {
    const A: f64 = made(1, 3);
    const B: f64 = made(4, 405);
    const C: f64 = made(743, 336);
    const D: f64 = made(46, 25515);
    let all = lines();
    for (id, v) in [("1/3", A), ("4/405", B), ("743/336", C), ("46/25515", D)] {
        let l = all.iter().find(|l| l.id == id).unwrap();
        assert_eq!(v.to_bits(), l.bits, "{id}");
    }
}

#[test]
fn the_default_of_the_computed_constant_has_the_bits_of_its_line() {
    let all = lines();
    let l = all
        .iter()
        .find(|l| l.id == "stefan_boltzmann_constant")
        .unwrap();
    let v = Settings::DEFAULT
        .get("constants.stefan_boltzmann_constant")
        .unwrap()
        .value();
    assert_eq!(v.to_bits(), l.bits, "value {v:e}");
}

#[test]
fn fraction_refuses_what_it_must() {
    assert_eq!(fraction(1, 0), None);
    assert_eq!(fraction(1, -3), None);
    assert_eq!(fraction(i64::MIN, 1), None);
    assert_eq!(fraction(1, i64::MIN), None);
    assert_eq!(fraction(i64::MAX, 1), None);
    assert_eq!(fraction((1 << 53) + 1, 1), None);
    assert_eq!(fraction(1, (1 << 53) + 1), None);
    assert_eq!(fraction(-(1 << 53) - 1, 1), None);
    assert_eq!(fraction(0, 5), Some(0.0));
    assert_eq!(fraction(-(1 << 53), 1), Some(-9_007_199_254_740_992.0));
}

#[test]
fn set_fraction_cases() {
    let mut s = Settings::DEFAULT;
    s.set_fraction("constants.gravitational_constant", 1, 3)
        .unwrap();
    let m = s.get("constants.gravitational_constant").unwrap();
    assert_eq!((m.value(), m.std_dev()), (1.0 / 3.0, 0.0));
    let before = s;
    let kind = |e: ricemath_pressure::ConfigError| format!("{:?}", e.kind);
    let e = s
        .set_fraction("constants.speed_of_light", 1, 0)
        .unwrap_err();
    assert_eq!(kind(e), "BadNumber");
    let e = s.set_fraction("constants.nope", 1, 2).unwrap_err();
    assert_eq!(kind(e), "UnknownKey");
    let e = s
        .set_fraction("constants.speed_of_light", -1, 3)
        .unwrap_err();
    assert_eq!(kind(e), "OutOfRange");
    assert_eq!(s, before);
}

fn value(s: &Settings) -> Measured<f64> {
    s.get("constants.gravitational_constant").unwrap()
}

#[test]
fn written_text_uses_a_fraction_only_when_it_helps() {
    for (p, q, text) in [
        (1, 3, "1/3"),
        (743, 336, "743/336"),
        (46, 25515, "46/25515"),
    ] {
        let mut s = Settings::DEFAULT;
        s.set_fraction("constants.gravitational_constant", p, q)
            .unwrap();
        let out = s.yaml().to_string();
        assert!(
            out.contains(&format!("  constants.gravitational_constant: {text}  #"))
                || out.contains(&format!("    gravitational_constant: {text}  #")),
            "{text}\n{out}"
        );
        let back = Settings::from_yaml(&out).unwrap();
        assert_eq!(value(&back).value().to_bits(), value(&s).value().to_bits());
        assert_eq!(back, s);
    }
    for (p, q, text) in [(1, 10, "0.1"), (691, 100, "6.91")] {
        let mut s = Settings::DEFAULT;
        s.set_fraction("constants.gravitational_constant", p, q)
            .unwrap();
        let out = s.yaml().to_string();
        assert!(
            out.contains(&format!("gravitational_constant: {text}  #")),
            "{text}\n{out}"
        );
        assert_eq!(Settings::from_yaml(&out).unwrap(), s);
    }
    // a value with a standard deviation is written as before
    let mut s = Settings::DEFAULT;
    s.set_fraction("constants.gravitational_constant", 1, 3)
        .unwrap();
    s.set("constants.gravitational_constant_sd", Measured::exact(0.5))
        .unwrap();
    let out = s.yaml().to_string();
    assert!(
        out.contains("gravitational_constant: 0.3333333333333333  #"),
        "{out}"
    );
    assert_eq!(Settings::from_yaml(&out).unwrap(), s);
}

#[test]
fn the_check_names_file_line_and_literal() {
    let dir = std::env::temp_dir().join(format!("exact_check_{}", std::process::id()));
    fs::create_dir_all(&dir).unwrap();
    fs::write(
        dir.join("bad.rs"),
        "fn f() -> f64 {\n    0.3333333333333333\n}\n",
    )
    .unwrap();
    let script = concat!(env!("CARGO_MANIFEST_DIR"), "/tools/check_exact_numbers.py");
    let out = std::process::Command::new("python3")
        .args(["-I", script, "--src"])
        .arg(&dir)
        .output()
        .expect("run python3");
    let text = String::from_utf8_lossy(&out.stdout).to_string();
    let _ = fs::remove_dir_all(&dir);
    assert!(!out.status.success());
    assert!(text.contains("bad.rs:2:"), "{text}");
    assert!(text.contains("0.3333333333333333"), "{text}");
}
