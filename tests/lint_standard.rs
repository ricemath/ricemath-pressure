//! A test of the repository: `tools/lint/check_lints.py` accepts the repository and fails, with the
//! file name, for an `#[allow]` line in src/. It runs the check on a copy in a temporary folder.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};

const CHECK: &str = "tools/lint/check_lints.py";

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).to_path_buf()
}

fn run(folder: &Path) -> Output {
    Command::new("python3")
        .arg("-I")
        .arg(folder.join(CHECK))
        .output()
        .expect("python3 runs")
}

fn copy(from: &str, to: &Path) {
    let target = to.join(from);
    fs::create_dir_all(target.parent().unwrap()).unwrap();
    fs::copy(root().join(from), target).unwrap();
}

fn mini(name: &str) -> PathBuf {
    let dir = root().join("target").join("lint-standard-test").join(name);
    drop(fs::remove_dir_all(&dir));
    for file in [CHECK, "Cargo.toml"] {
        copy(file, &dir);
    }
    fs::write(
        dir.join("tools/lint/baseline.txt"),
        "# Lint exceptions: path and count.\n",
    )
    .unwrap();
    fs::create_dir_all(dir.join("src")).unwrap();
    fs::write(dir.join("src/lib.rs"), "#![forbid(unsafe_code)]\n").unwrap();
    for member in ["capi", "wasm"] {
        fs::create_dir_all(dir.join(member)).unwrap();
        copy(&format!("{member}/Cargo.toml"), &dir);
    }
    dir
}

#[test]
fn the_repository_passes_the_lint_check() {
    let out = run(&root());
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
}

#[test]
fn an_allow_line_in_src_fails_and_names_the_file() {
    let dir = mini("allow");
    let ok = run(&dir);
    assert!(
        ok.status.success(),
        "{}",
        String::from_utf8_lossy(&ok.stderr)
    );
    fs::write(
        dir.join("src/extra.rs"),
        concat!("#[al", "low(dead_code)]\nfn f() {}\n"),
    )
    .unwrap();
    let out = run(&dir);
    assert!(!out.status.success());
    let text = String::from_utf8_lossy(&out.stderr);
    assert!(text.contains("src/extra.rs"), "{text}");
}
