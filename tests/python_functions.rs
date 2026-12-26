//! The Python package `pyrmathpressure` (folder `python/`) over the C library, the formula wrappers: runs
//! `tools/check_python_functions.py`. This is a test of the repository: it is not in the package.

use std::process::Command;

#[test]
fn python_package_formula_wrappers() {
    let root = env!("CARGO_MANIFEST_DIR");
    let cargo = std::env::var("CARGO").unwrap_or_else(|_| "cargo".into());
    let built = Command::new(cargo)
        .args([
            "build",
            "--offline",
            "--locked",
            "-j",
            "2",
            "-p",
            "ricemath-pressure-capi",
        ])
        .current_dir(root)
        .status()
        .expect("run cargo");
    assert!(built.success(), "build of the C library");
    let Ok(out) = Command::new("python3")
        .args(["-I", "tools/check_python_functions.py"])
        .current_dir(root)
        .output()
    else {
        eprintln!("python3 not found: test skipped");
        return;
    };
    assert!(
        out.status.success(),
        "{}{}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    );
}
