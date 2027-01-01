//! Regression coverage for the public settings method names in the language coverage table.

use std::{fs, path::Path};

#[test]
fn settings_methods_have_language_coverage_names() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
    if !root.join("docs/language-coverage.md").is_file() {
        println!("skipping language coverage: repository documentation is absent");
        return;
    }
    let table = fs::read_to_string(root.join("docs/language-coverage.md")).unwrap();
    let source = fs::read_to_string(root.join("wasm/js/settings.js")).unwrap();
    for (function, method) in [
        ("settings_fingerprint", "fingerprint"),
        ("settings_set", "set"),
        ("settings_set_fraction", "setFraction"),
        ("settings_set_named", "setNamed"),
        ("settings_validate", "validate"),
    ] {
        assert!(
            table.lines().any(
                |line| line == format!("| wasm | {function} | the name is Settings.{method} |")
            ),
            "missing WebAssembly method mapping for {function}"
        );
        assert!(source.contains(&format!("\n  {method}(")));
    }
}
