//! The check of the user pages (`tools/check_pages.py`): the repository passes, and a page without the
//! footer fails and is named. This is a test of the repository: it is not in the package.

use std::fs;
use std::path::Path;
use std::process::{Command, Output};

fn run(script: &Path) -> Option<Output> {
    Command::new("python3").arg("-I").arg(script).output().ok()
}

#[test]
fn repository_pages_pass() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let Some(out) = run(&root.join("tools/check_pages.py")) else {
        eprintln!("python3 not found: test skipped");
        return;
    };
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    assert!(text.starts_with("user pages: ok"), "{text}");
}

#[test]
fn page_without_footer_fails_and_is_named() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let dir = std::env::temp_dir().join(format!("user-pages-{}", std::process::id()));
    fs::create_dir_all(dir.join("tools")).expect("make folder");
    fs::copy(
        root.join("tools/check_pages.py"),
        dir.join("tools/check_pages.py"),
    )
    .expect("copy");
    fs::write(
        dir.join("README.md"),
        "# x\n\n**Languages:** none\n\n## Release notes\n",
    )
    .expect("write");
    let Some(out) = run(&dir.join("tools/check_pages.py")) else {
        eprintln!("python3 not found: test skipped");
        return;
    };
    let err = String::from_utf8_lossy(&out.stderr).to_string();
    drop(fs::remove_dir_all(&dir));
    assert!(
        !out.status.success(),
        "the check passed a page without the footer"
    );
    assert!(err.contains("README.md: missing: justanyone.com"), "{err}");
}
