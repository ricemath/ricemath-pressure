//! The ten Perl pressure API additions must stay out of the language gap list.
use std::path::Path;

#[test]
fn perl_pressure_batch_and_metadata_gaps_are_closed() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let path = root.join("tools/language_gaps/perl.txt");
    if !root.join("perl").is_dir() || !path.is_file() {
        println!("Perl repository coverage is absent from the packaged crate; skipping");
        return;
    }
    let gaps = std::fs::read_to_string(path).expect("read the Perl gap list");
    for name in [
        "cylinder_pressure_hoop_batch",
        "cylinder_thickness_hoop_batch",
        "pipe_bending_stress_batch",
        "pipe_displacement_stress_batch",
        "pipe_pressure_thickness_batch",
        "pipe_pressure_thickness_simple_batch",
        "saddle_longitudinal_stress_batch",
        "saddle_shear_stress_batch",
        "settings_info",
        "settings_info_count",
    ] {
        assert!(!gaps.lines().any(|line| line == name), "Perl lacks {name}");
    }
}
