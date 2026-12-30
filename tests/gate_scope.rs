//! The gate scope program passes its own self-test (skipped when python3 or the file is missing).

use std::path::Path;
use std::process::Command;

#[test]
fn gate_scope_self_test_passes() {
    let script = Path::new(env!("CARGO_MANIFEST_DIR")).join("tools/gate_scope.py");
    if !script.exists() {
        eprintln!("skipped: tools/gate_scope.py is not here");
        return;
    }
    let Ok(run) = Command::new("python3")
        .arg("-I")
        .arg(&script)
        .arg("--self-test")
        .output()
    else {
        eprintln!("skipped: python3 is not here");
        return;
    };
    assert!(
        run.status.success(),
        "self-test failed: {}",
        String::from_utf8_lossy(&run.stdout)
    );
}
