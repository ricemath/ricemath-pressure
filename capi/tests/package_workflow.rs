//! release-ci.yml calls platform-tests.yml: each of its three jobs must test the unpacked package.
//! This is a test of the repository: it reads .github/ and tools/.
#![expect(
    clippy::unwrap_used,
    clippy::panic,
    clippy::indexing_slicing,
    reason = "a test of the repository: its helpers stop the test with a message"
)]

use std::fs;
use std::path::Path;

fn job(text: &str, name: &str) -> String {
    let head = format!("\n  {name}:\n");
    let start = text
        .find(&head)
        .unwrap_or_else(|| panic!("job {name} missing"));
    let rest = &text[start + head.len()..];
    let end = rest.find("\n\n  ").unwrap_or(rest.len());
    rest[..end].to_string()
}

fn workflow() -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
    let release = fs::read_to_string(root.join(".github/workflows/release-ci.yml")).unwrap();
    assert!(release.contains("platform-tests.yml"));
    fs::read_to_string(root.join(".github/workflows/platform-tests.yml")).unwrap()
}

#[test]
fn every_job_tests_the_unpacked_package() {
    let text = workflow();
    for name in ["native", "musl", "emulated"] {
        let body = job(&text, name);
        assert!(
            body.contains("cargo package --no-verify --allow-dirty --locked"),
            "{name}"
        );
        assert!(body.contains("tar -xzf"), "{name}");
        assert!(body.contains("package-test"), "{name}");
    }
}

#[test]
fn native_and_alpine_check_for_one_crate_file() {
    let text = workflow();
    for name in ["native", "musl", "emulated"] {
        assert!(
            job(&text, name).contains("expected exactly one .crate file"),
            "{name}"
        );
    }
}

#[test]
fn windows_path_goes_through_cygpath() {
    assert!(job(&workflow(), "native").contains("cygpath -u"));
}

#[test]
fn gate_runs_the_package_test() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
    let gate = fs::read_to_string(root.join("tools/gate.sh")).unwrap();
    assert!(gate.contains(r#""package", "--no-verify", "--allow-dirty", "--offline""#));
}
