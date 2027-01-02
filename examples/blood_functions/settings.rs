//! Table lines for the eight public functions of src/settings.rs; Rust gives the results.
#![expect(clippy::print_stdout, reason = "the table is printed for the replay")]
use ricemath_pressure::settings::{Constants, Settings, named_set_value};
use ricemath_pressure::uncertain::Measured;

/// The six numeric keys of the settings table, in table order.
const KEYS: [&str; 6] = [
    "constants.gravitational_constant",
    "constants.speed_of_light",
    "constants.planck_constant",
    "constants.boltzmann_constant",
    "constants.elementary_charge",
    "constants.stefan_boltzmann_constant",
];

/// One case: the function name and its inputs. A float is 16 hexadecimal digits of its bits; an
/// integer is a decimal number. The fractions are the lines of `tests/fixtures/exact_numbers.tsv`.
const CASES: [(&str, &[&str]); 84] = [
    ("Constants_by_key", &["codata2022"]),
    ("Constants_by_key", &["none"]),
    ("Constants_by_key", &[""]),
    ("Constants_by_key", &["CODATA2022"]),
    ("Settings_info", &["0"]),
    ("Settings_info", &["1"]),
    ("Settings_info", &["2"]),
    ("Settings_get", &["constants.gravitational_constant"]),
    ("Settings_get", &["constants.speed_of_light"]),
    ("Settings_get", &["constants.planck_constant"]),
    ("Settings_get", &["constants.boltzmann_constant"]),
    ("Settings_get", &["constants.elementary_charge"]),
    ("Settings_get", &["constants.stefan_boltzmann_constant"]),
    ("Settings_get", &["constants.speed_of_light_sd"]),
    ("Settings_get", &["constants.gravitational_constant_sd"]),
    ("Settings_get", &["constants.stefan_boltzmann_constant_sd"]),
    ("Settings_get", &["nope"]),
    ("Settings_get", &["constants"]),
    ("Settings_get", &["nope_sd"]),
    ("Settings_get", &["_sd"]),
    ("Settings_get", &["constants.speed_of_light_sd_sd"]),
    (
        "Settings_set",
        &["constants.speed_of_light", "41b1e1a300000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light", "bff0000000000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light", "0000000000000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light", "7ff0000000000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light", "7ff8000000000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light", "8000000000000000"],
    ),
    (
        "Settings_set",
        &["constants.planck_constant", "01a56e1fc2f8f359"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light_sd", "37b16c262777579c"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light_sd", "0000000000000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light_sd", "bff0000000000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light_sd", "7ff8000000000000"],
    ),
    (
        "Settings_set",
        &["constants.speed_of_light_sd", "7ff0000000000000"],
    ),
    ("Settings_set", &["nope", "3ff0000000000000"]),
    ("Settings_set", &["nope_sd", "3ff0000000000000"]),
    ("Settings_set", &["_sd", "3ff0000000000000"]),
    ("Settings_set", &["constants", "3ff0000000000000"]),
    (
        "Settings_set_fraction",
        &["constants.gravitational_constant", "1", "4"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "1", "0"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "1", "-2"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "9007199254740993", "1"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "-1", "2"],
    ),
    ("Settings_set_fraction", &["nope", "1", "2"]),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light_sd", "1", "8"],
    ),
    (
        "Settings_set_fraction",
        &["constants.planck_constant", "2", "3"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "9007199254740992", "1"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "1", "9007199254740992"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "1", "9007199254740993"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "0", "1"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "1", "3"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "2", "3"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "-1", "5"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "1", "10"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "4", "405"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "743", "336"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "46", "25515"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "9007199254740992", "1"],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "1", "9007199254740992"],
    ),
    (
        "Settings_set_fraction",
        &[
            "constants.speed_of_light",
            "9007199254740991",
            "9007199254740992",
        ],
    ),
    (
        "Settings_set_fraction",
        &[
            "constants.speed_of_light",
            "8106479329266893",
            "6004799503160661",
        ],
    ),
    (
        "Settings_set_fraction",
        &["constants.speed_of_light", "-9007199254740991", "7"],
    ),
    (
        "Settings_set_fraction",
        &[
            "constants.speed_of_light",
            "1234567890123457",
            "9007199254740989",
        ],
    ),
    (
        "Settings_set_fraction",
        &[
            "constants.speed_of_light",
            "6369051672525773",
            "4503599627370497",
        ],
    ),
    ("Settings_set_named", &["constants", "codata2022"]),
    ("Settings_set_named", &["constants", "other"]),
    ("Settings_set_named", &["nope", "codata2022"]),
    (
        "Settings_set_named",
        &["constants.speed_of_light", "codata2022"],
    ),
    ("Settings_set_named", &["constants", ""]),
    ("Settings_validate", &["none", "0000000000000000"]),
    ("Settings_validate", &["speed_of_light", "bff0000000000000"]),
    ("Settings_validate", &["speed_of_light", "7ff0000000000000"]),
    ("Settings_validate", &["speed_of_light", "7ff8000000000000"]),
    ("Settings_validate", &["speed_of_light", "0000000000000000"]),
    (
        "Settings_validate",
        &["elementary_charge", "3ff0000000000000"],
    ),
    ("Settings_validate", &["speed_of_light", "7e37e43c8800759c"]),
    ("named_set_value", &["codata2022", "gravitational_constant"]),
    ("named_set_value", &["codata2022", "speed_of_light"]),
    ("named_set_value", &["codata2022", "planck_constant"]),
    ("named_set_value", &["codata2022", "boltzmann_constant"]),
    ("named_set_value", &["codata2022", "elementary_charge"]),
    (
        "named_set_value",
        &["codata2022", "stefan_boltzmann_constant"],
    ),
    ("named_set_value", &["codata2022", "nope"]),
    ("named_set_value", &["none", "planck_constant"]),
    ("named_set_value", &["", "speed_of_light"]),
];

/// The value and the standard deviation of each numeric key, as bits.
fn state(s: &Settings) -> String {
    let mut parts = Vec::new();
    for k in KEYS {
        let v = s.get(k).map_or(0, |m| m.value().to_bits());
        let sd = s.get(&format!("{k}_sd")).map_or(0, |m| m.value().to_bits());
        parts.push(format!("{v:016x}"));
        parts.push(format!("{sd:016x}"));
    }
    parts.join(",")
}

fn bits(text: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(text, 16).unwrap_or(0))
}

fn int(text: &str) -> i64 {
    text.parse().unwrap_or(0)
}

fn failed<T>(
    r: Result<T, ricemath_pressure::config::ConfigError>,
    ok: impl FnOnce(T) -> String,
) -> String {
    match r {
        Ok(v) => ok(v),
        Err(e) => format!("Err:{:?}:{}:{}:{}", e.kind, e.line, e.start, e.end),
    }
}

fn pair(m: Option<Measured<f64>>) -> String {
    m.map_or_else(
        || "None".into(),
        |m| {
            format!(
                "Some:{:016x}:{:016x}",
                m.value().to_bits(),
                m.std_dev().to_bits()
            )
        },
    )
}

pub(crate) fn emit() {
    let mut counts = std::collections::BTreeMap::new();
    for (name, inputs) in CASES {
        let i = counts.entry(name).or_insert(0_u32);
        let mut s = Settings::DEFAULT;
        let out = match (name, inputs) {
            ("Constants_by_key", [k]) => Constants::by_key(k).map_or_else(
                || "None".into(),
                |c| {
                    let s = Settings { constants: c };
                    format!("Some:{}:{}", c.key, state(&s))
                },
            ),
            ("Settings_info", [n]) => usize::try_from(int(n))
                .ok()
                .and_then(|i| Settings::info().get(i))
                .map_or_else(
                    || "None".into(),
                    |e| {
                        format!(
                            "Some:{}|{}|{}|{}|{}|{}",
                            e.key, e.unit, e.citation, e.locator, e.exact, e.text
                        )
                    },
                ),
            ("Settings_get", [k]) => pair(s.get(k)),
            ("Settings_set", [k, v]) => failed(s.set(k, Measured::exact(bits(v))), |()| {
                format!("Ok:{}", state(&s))
            }),
            ("Settings_set_fraction", [k, n, d]) => {
                failed(s.set_fraction(k, int(n), int(d)), |()| {
                    format!("Ok:{}", state(&s))
                })
            }
            ("Settings_set_named", [k, set]) => {
                failed(s.set_named(k, set), |()| format!("Ok:{}", state(&s)))
            }
            ("Settings_validate", [field, v]) => {
                match *field {
                    "speed_of_light" => s.constants.speed_of_light = Measured::exact(bits(v)),
                    "elementary_charge" => s.constants.elementary_charge = Measured::exact(bits(v)),
                    _ => {}
                }
                failed(s.validate(), |()| "Ok".into())
            }
            ("named_set_value", [set, c]) => pair(named_set_value(set, c)),
            _ => unreachable!("every case names one function with its inputs"),
        };
        println!("{name}\t{i}\t{}\t{out}", inputs.join("\t"));
        *i += 1;
    }
}
