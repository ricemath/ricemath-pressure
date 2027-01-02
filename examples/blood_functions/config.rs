//! Table lines for the six public functions of src/config.rs; Rust gives the results.
#![expect(clippy::print_stdout, reason = "the table is printed for the replay")]
use ricemath_pressure::config::ConfigError;
use ricemath_pressure::settings::Settings;

/// The six numeric keys of the settings table, in table order.
const KEYS: [&str; 6] = [
    "constants.gravitational_constant",
    "constants.speed_of_light",
    "constants.planck_constant",
    "constants.boltzmann_constant",
    "constants.elementary_charge",
    "constants.stefan_boltzmann_constant",
];

/// `.yml` texts: normal cases, every error kind, and number forms.
const YAML_CASES: [&str; 22] = [
    "pressure:\n  constants.speed_of_light: 3e8\n",
    "pressure:\n  constants:\n    speed_of_light: 1/4 # q\n    planck_constant_sd: 2e-40\n    set: \"codata2022\"\n",
    "---\nother:\n  x: 1\npressure: # c\n  constants.boltzmann_constant: 5\n",
    "",
    "pressure:\n  constants.gravity: 1\n",
    "pressure:\n  constants.speed_of_light: abc\n",
    "pressure:\n  constants.speed_of_light: -1\n",
    "pressure:\n  constants.speed_of_light_sd: -1\n",
    "pressure:\n  constants: other\n",
    "pressure:\n  constants.speed_of_light 1\n",
    "pressure:\n  a:\n    b:\n      c: 1\n",
    "pressure:\n  constants.speed_of_light: 1\n  constants.speed_of_light: 2\n",
    "pressure:\n  constants.speed_of_light: 1\npressure:\n",
    "pressure:\n  - a\n",
    "pressure: {a: 1}\n",
    "pressure:\n  constants:\n",
    "pressure:\n  constants.speed_of_light: 1 2\n",
    "pressure:\n  constants.speed_of_light: 1_0\n",
    "pressure:\n  constants.speed_of_light: .5\n",
    "pressure:\n  constants.speed_of_light: 1e400\n",
    "pressure:\n  constants.speed_of_light: +.5e1\n",
    "pressure:\n  constants.speed_of_light: 1e\n",
];

/// `.env` texts: normal cases and every error kind.
const ENV_CASES: [&str; 13] = [
    "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=3e8\nPATH=/bin\n",
    "# c\n\nexport RICEMATH_PRESSURE_CONSTANTS__PLANCK_CONSTANT = '2'\nRICEMATH_PRESSURE_CONSTANTS__PLANCK_CONSTANT_SD=\"1e-3\"\nRICEMATH_PRESSURE_CONSTANTS=codata2022\n",
    "",
    "HOME=/root\n",
    "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT\n",
    "RICEMATH_PRESSURE_=1\n",
    "RICEMATH_PRESSURE_A-B=1\n",
    "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=x\n",
    "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=0\n",
    "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT_SD=-1\n",
    "RICEMATH_PRESSURE_CONSTANTS=other\n",
    "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=\"1\n",
    "RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=\n",
];

/// Single variables: (name, value).
const VAR_CASES: [(&str, &str); 10] = [
    ("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "3e8"),
    ("HOME", "/root"),
    ("RICEMATH_PRESSURE_", "1"),
    ("RICEMATH_PRESSURE_NOPE", "1"),
    ("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "x"),
    ("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "-2"),
    ("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT_SD", "-2"),
    ("RICEMATH_PRESSURE_CONSTANTS", "other"),
    (
        "RICEMATH_PRESSURE_CONSTANTS__STEFAN_BOLTZMANN_CONSTANT_SD",
        "1e-9",
    ),
    ("RICEMATH_PRESSURE_CONSTANTS", "codata2022"),
];

/// `.yml` texts that apply: the settings they make are written by `yaml` and hashed by `fingerprint`.
const FORM_CASES: [&str; 9] = [
    "",
    "pressure:\n  constants.speed_of_light: 3e8\n",
    "pressure:\n  constants.speed_of_light: 1/3\n",
    "pressure:\n  constants.boltzmann_constant: 0.1\n  constants.planck_constant_sd: 2e-40\n",
    "pressure:\n  constants.elementary_charge: 743/336\n  constants.gravitational_constant: 46/25515\n",
    "pressure:\n  constants.speed_of_light: 1e300\n  constants.planck_constant: 1e-300\n",
    "pressure:\n  constants.speed_of_light: 6.91\n  constants.boltzmann_constant_sd: 0\n",
    "pressure:\n  constants.speed_of_light: 1/5\n  constants.stefan_boltzmann_constant: -0\n",
    "pressure:\n  constants.speed_of_light: 99999999999999999/3\n  constants.planck_constant: 2/3\n",
];

/// A text in one table column: a newline is the two characters `\n`.
fn esc(text: &str) -> String {
    text.replace('\n', "\\n")
}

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

fn failed(e: &ConfigError) -> String {
    format!("Err:{:?}:{}:{}:{}", e.kind, e.line, e.start, e.end)
}

pub(crate) fn emit() {
    for (i, text) in YAML_CASES.iter().enumerate() {
        let mut s = Settings::DEFAULT;
        let out = match s.apply_yaml(text) {
            Ok(n) => format!("Ok:{n}:{}", state(&s)),
            Err(e) => failed(&e),
        };
        println!("apply_yaml\t{i}\t{}\t{out}", esc(text));
    }
    for (i, text) in ENV_CASES.iter().enumerate() {
        let mut s = Settings::DEFAULT;
        let out = match s.apply_env_text(text) {
            Ok(n) => format!("Ok:{n}:{}", state(&s)),
            Err(e) => failed(&e),
        };
        println!("apply_env_text\t{i}\t{}\t{out}", esc(text));
    }
    for (i, (name, value)) in VAR_CASES.iter().enumerate() {
        let mut s = Settings::DEFAULT;
        let out = match s.apply_env_var(name, value) {
            Ok(b) => format!("Ok:{b}:{}", state(&s)),
            Err(e) => failed(&e),
        };
        println!("apply_env_var\t{i}\t{}\t{}\t{out}", esc(name), esc(value));
    }
    for (i, text) in YAML_CASES.iter().enumerate() {
        let out = match Settings::from_yaml(text) {
            Ok(s) => format!("Ok:{}", state(&s)),
            Err(e) => failed(&e),
        };
        println!("from_yaml\t{i}\t{}\t{out}", esc(text));
    }
    for (i, text) in FORM_CASES.iter().enumerate() {
        if let Ok(s) = Settings::from_yaml(text) {
            println!("yaml\t{i}\t{}\t{}", esc(text), esc(&s.yaml().to_string()));
        }
    }
    for (i, text) in FORM_CASES.iter().enumerate() {
        if let Ok(s) = Settings::from_yaml(text) {
            println!("fingerprint\t{i}\t{}\t{:016x}", esc(text), s.fingerprint());
        }
    }
}
