//! Repository coverage for the MATLAB pressure language gap task.
use std::fs;
use std::path::Path;

#[test]
fn matlab_pressure_gap_names_are_resolved() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("matlab").is_dir() || !root.join("tools/language_gaps").is_dir() {
        println!("MATLAB repository coverage skipped: language or tools folder absent");
        return;
    }
    let gaps = fs::read_to_string(root.join("tools/language_gaps/matlab.txt"))
        .unwrap_or_default();
    for name in [
        "cylinder_pressure_hoop_batch",
        "cylinder_thickness_hoop_batch",
        "pipe_bending_stress_batch",
        "pipe_displacement_stress_batch",
        "pipe_pressure_thickness_batch",
        "pipe_pressure_thickness_simple_batch",
        "saddle_longitudinal_stress_batch",
        "saddle_shear_stress_batch",
        "settings_set_fraction",
    ] {
        assert!(!gaps.lines().any(|line| line == name), "MATLAB gap: {name}");
    }
}
