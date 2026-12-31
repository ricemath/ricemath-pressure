//! The workflow files of `.github/workflows/`: all present, every action pinned by a full commit id,
//! no call of another repository, no retired macOS runner, package names as in the Cargo files.
//! This is a test of the repository: it is not in the package.

use std::fs;
use std::path::Path;

const FILES: [&str; 11] = [
    "ci.yml",
    "cpan.yml",
    "npm.yml",
    "release.yml",
    "release-ci.yml",
    "wheels.yml",
    "platform-tests.yml",
    "platform-wheels.yml",
    "c-release.yml",
    "nuget.yml",
    "maven.yml",
];

fn read(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    fs::read_to_string(root.join(path)).unwrap_or_else(|e| panic!("{path}: {e}"))
}

fn workflow(name: &str) -> String {
    read(&format!(".github/workflows/{name}"))
}

fn package_name(manifest: &str) -> String {
    let text = read(manifest);
    for line in text.lines() {
        if let Some(rest) = line.strip_prefix("name = \"") {
            return rest.trim_end_matches('"').to_string();
        }
    }
    panic!("{manifest}: no name");
}

#[test]
fn all_workflow_files_exist() {
    for f in FILES {
        assert!(!workflow(f).is_empty(), "{f} is empty");
    }
}

#[test]
fn every_action_has_a_full_commit_id() {
    for f in FILES {
        for line in workflow(f).lines() {
            let t = line.trim_start().trim_start_matches("- ");
            let Some(spec) = t.strip_prefix("uses:") else {
                continue;
            };
            let spec = spec.trim();
            if spec.starts_with("./") {
                continue;
            }
            let (_, id) = spec
                .split_once('@')
                .unwrap_or_else(|| panic!("{f}: unpinned: {line}"));
            let id = id.split_whitespace().next().unwrap_or("");
            assert!(
                id.len() == 40 && id.bytes().all(|b| b.is_ascii_hexdigit()),
                "{f}: not a 40-digit commit id: {line}"
            );
        }
    }
}

#[test]
fn no_call_of_another_repository_and_no_old_macos_runner() {
    for f in FILES {
        let text = workflow(f);
        for line in text.lines() {
            assert!(!line.contains("uses: ricemath/"), "{f}: {line}");
            assert!(
                !line.contains("macos-13") && !line.contains("macos-14"),
                "{f}: {line}"
            );
        }
    }
}

#[test]
fn package_names_are_those_of_the_cargo_files() {
    let root = package_name("Cargo.toml");
    let capi = package_name("capi/Cargo.toml");
    let wasm = package_name("wasm/Cargo.toml");
    let stem = capi.replace('-', "_");
    let header = format!("{}.h", root.replace('-', "_"));
    let tests = workflow("release-ci.yml");
    assert!(tests.contains(&format!("crate-name: {root}\n")));
    assert!(tests.contains(&format!("c-library-package: {capi}\n")));
    assert!(tests.contains(&format!("wasm-package: {wasm}\n")));
    let wheels = workflow("wheels.yml");
    assert!(wheels.contains(&format!("c-library-package: {capi}\n")));
    assert!(wheels.contains(&format!("library-stem: {stem}\n")));
    assert!(wheels.contains("package-kind: ctypes\n"));
    assert!(wheels.contains("c-library-dir: capi\n"));
    assert!(
        wheels.contains("publish:\n"),
        "wheels.yml has no publish job"
    );
    let c = workflow("c-release.yml");
    assert!(c.contains(&format!("LIB_CAPI_PACKAGE: {capi}\n")));
    assert!(c.contains(&format!("LIB_CAPI_FILE: {stem}\n")));
    assert!(c.contains(&format!("LIB_HEADER: {header}\n")));
    assert!(!c.contains("roots"), "c-release.yml names another library");
}
