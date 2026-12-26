//! The emulated job of platform-tests.yml (called by release-ci.yml) runs the s390x and
//! powerpc64le tests natively through the QEMU handlers of the runner, not the QEMU 5.1.0 of
//! the cross image. This test reads .github/cross.toml and .github/workflows/platform-tests.yml.

#![expect(
    clippy::panic,
    clippy::expect_used,
    reason = "a test of the repository: its helpers stop the test with a message"
)]

use std::fs;
use std::path::Path;

fn read(relative: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
    fs::read_to_string(root.join(relative)).unwrap_or_else(|e| panic!("{relative}: {e}"))
}

fn job(text: &str, name: &str) -> String {
    let head = format!("\n  {name}:\n");
    let start = text
        .find(&head)
        .unwrap_or_else(|| panic!("job {name} missing"));
    let rest = &text[start + head.len()..];
    let end = rest.find("\n\n  ").unwrap_or(rest.len());
    rest[..end].to_string()
}

/// The text of a `[target.NAME]` table: from its header to the next table header.
fn table(config: &str, target: &str) -> String {
    let head = format!("[target.{target}]");
    let start = config
        .find(&head)
        .unwrap_or_else(|| panic!("table {head} missing"));
    let rest = &config[start + head.len()..];
    let end = rest.find("\n[").unwrap_or(rest.len());
    rest[..end].to_string()
}

fn matrix_targets(body: &str) -> Vec<String> {
    let line = body
        .lines()
        .find(|l| l.trim_start().starts_with("target: ["))
        .expect("emulated job has a target matrix");
    let inner = line
        .split_once('[')
        .and_then(|(_, rest)| rest.rsplit_once(']'))
        .map(|(inner, _)| inner)
        .expect("matrix list");
    inner.split(',').map(|t| t.trim().to_string()).collect()
}

#[test]
fn s390x_and_powerpc64le_run_on_the_native_runner() {
    let config = read(".github/cross.toml");
    for target in ["s390x-unknown-linux-gnu", "powerpc64le-unknown-linux-gnu"] {
        assert!(
            table(&config, target).contains("runner = \"native\""),
            "{target} lost runner = \"native\""
        );
    }
}

#[test]
fn every_target_of_the_emulated_job_has_a_table() {
    let config = read(".github/cross.toml");
    let workflow = read(".github/workflows/platform-tests.yml");
    let targets = matrix_targets(&job(&workflow, "emulated"));
    assert_eq!(targets.len(), 5, "{targets:?}");
    for target in &targets {
        assert!(config.contains(&format!("[target.{target}]")), "{target}");
    }
}

#[test]
fn emulated_job_sets_cross_config_and_installs_the_handlers_first() {
    let workflow = read(".github/workflows/platform-tests.yml");
    let body = job(&workflow, "emulated");
    assert!(
        body.contains("export CROSS_CONFIG=\"$GITHUB_WORKSPACE/.github/cross.toml\""),
        "CROSS_CONFIG not set to .github/cross.toml"
    );
    let handlers = body
        .find("Install QEMU handlers and cross")
        .expect("QEMU handler step missing");
    let test = body.find("cross test").expect("cross test step missing");
    assert!(handlers < test, "handler step must come before cross test");
}
