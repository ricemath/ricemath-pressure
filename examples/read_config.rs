//! Reads `ricemath.yml` with the standard library and applies the section `pressure`.
//!
//! Run: `cargo run --example read_config -- ricemath.yml`

#![expect(
    clippy::print_stdout,
    clippy::print_stderr,
    reason = "an example: it prints its result and stops on a bad input"
)]

use ricemath_pressure::settings::Settings;

fn main() {
    let path = std::env::args()
        .nth(1)
        .unwrap_or_else(|| "ricemath.yml".to_string());
    let mut settings = Settings::DEFAULT;
    match std::fs::read_to_string(&path) {
        Ok(text) => match settings.apply_yaml(&text) {
            Ok(n) => println!("applied {n} lines from {path}"),
            Err(e) => {
                eprintln!("{path}: {e} (bytes {}..{})", e.start, e.end);
                std::process::exit(1);
            }
        },
        Err(e) => println!("no config file ({e}); using the defaults"),
    }
    println!("{}", settings.yaml());
    println!("fingerprint {:016x}", settings.fingerprint());
}
