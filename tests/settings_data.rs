//! Compares the code with the data files of `spec/` and runs the config cases.
//! This is a test of the repository: it is not in the package.

use ricemath_pressure::settings::{Settings, named_set_value};
use std::fs;

fn rows(path: &str) -> Vec<Vec<String>> {
    let text = fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR")))
        .expect("read data file");
    text.lines()
        .filter(|l| !l.is_empty() && !l.starts_with('#'))
        .skip(usize::from(!path.ends_with("config_cases.tsv")))
        .map(|l| l.split('\t').map(str::to_string).collect())
        .collect()
}

fn dash(s: &str) -> &str {
    if s == "-" { "" } else { s }
}

#[test]
fn constants_equal_the_file() {
    let rows = rows("spec/constants.tsv");
    assert_eq!(rows.len(), 6);
    for r in rows {
        let m = named_set_value(&r[0], &r[1]).unwrap_or_else(|| panic!("no value for {}", r[1]));
        assert_eq!(m.value(), r[2].parse::<f64>().unwrap(), "value of {}", r[1]);
        assert_eq!(m.std_dev(), r[3].parse::<f64>().unwrap(), "sd of {}", r[1]);
        let key = format!("constants.{}", r[1]);
        assert_eq!(Settings::DEFAULT.get(&key), Some(m), "default of {key}");
    }
}

#[test]
fn settings_info_equals_the_file() {
    let rows = rows("spec/settings.tsv");
    let info = Settings::info();
    assert_eq!(info.len(), rows.len());
    for (i, r) in info.iter().zip(&rows) {
        assert_eq!(i.key, r[0]);
        assert_eq!(i.unit, dash(&r[4]));
        assert_eq!(i.citation, dash(&r[7]));
        assert_eq!(i.locator, dash(&r[8]));
        assert_eq!(i.text, r[9]);
    }
    assert_eq!(Settings::DEFAULT.constants.key, rows[0][2]);
}

#[test]
fn shipped_calibration_rows_equal_the_code() {
    for r in rows("spec/calibrations/shipped.tsv") {
        let m = named_set_value(&r[0], &r[1]).expect("coefficient in the code");
        assert_eq!(m.value(), r[2].parse::<f64>().unwrap());
        assert_eq!(m.std_dev(), r[3].parse::<f64>().unwrap());
    }
}

fn unescape(s: &str) -> String {
    s.replace("\\n", "\n")
        .replace("\\r", "\r")
        .replace("\\t", "\t")
}

#[test]
fn config_cases_give_the_stated_result() {
    let cases = rows("spec/config_cases.tsv");
    assert!(cases.len() >= 41);
    for c in cases {
        let (id, form, text, expect) = (&c[0], &c[1], unescape(&c[2]), &c[3]);
        let checks = c.get(4).map_or("", String::as_str);
        let mut s = Settings::DEFAULT;
        let result = if form == "yaml" {
            s.apply_yaml(&text)
        } else {
            s.apply_env_text(&text)
        };
        let words: Vec<&str> = expect.split(' ').collect();
        match (words[0], &result) {
            ("ok", Ok(n)) => assert_eq!(n.to_string(), words[1], "{id}"),
            ("error", Err(e)) => {
                assert_eq!(format!("{:?}", e.kind), words[1], "{id}");
                assert_eq!(e.line.to_string(), words[2], "{id}");
            }
            _ => panic!("{id}: expected {expect}, got {result:?}"),
        }
        for check in checks.split(';').filter(|c| !c.is_empty()) {
            let (key, rest) = check.split_once('=').unwrap();
            let (v, sd) = rest.split_once(' ').unwrap();
            let m = s.get(key).unwrap_or_else(|| panic!("{id}: no key {key}"));
            assert_eq!(m.value(), v.parse::<f64>().unwrap(), "{id} {key}");
            assert_eq!(m.std_dev(), sd.parse::<f64>().unwrap(), "{id} {key} sd");
        }
    }
}
