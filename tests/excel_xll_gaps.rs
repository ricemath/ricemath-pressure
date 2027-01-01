//! Given the XLL source tree, its requested C functions are registered and documented.
use std::{fs, path::Path};

#[test]
fn requested_xll_functions_are_registered_and_documented() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("excel-xll").is_dir() {
        eprintln!("XLL source folder absent; skipping repository coverage test");
        return;
    }
    let lists = ["udf_list.h", "udf_u_list.h", "udf_s_list.h", "udf_b_list.h"]
        .into_iter()
        .map(|name| fs::read_to_string(root.join("excel-xll/src").join(name)).unwrap_or_default())
        .collect::<String>();
    let page = fs::read_to_string(root.join("excel-xll/README.md")).unwrap();
    let gaps = fs::read_to_string(root.join("tools/language_gaps/excel-xll.txt")).unwrap();
    for name in [
        "cylinder_pressure_hoop_batch",
        "cylinder_thickness_hoop_batch",
        "pipe_bending_stress_batch",
        "pipe_displacement_stress_batch",
        "pipe_pressure_thickness_batch",
        "pipe_pressure_thickness_simple_batch",
        "saddle_longitudinal_stress_batch",
        "saddle_shear_stress_batch",
        "settings_fingerprint",
        "settings_set_fraction",
        "settings_set_named",
        "settings_validate",
    ] {
        assert!(
            lists.contains(&format!("RMX_UDF({name},")),
            "unregistered: {name}"
        );
        assert!(
            page.contains(&format!("PRESSURE_{}(", name.to_uppercase())),
            "undocumented: {name}"
        );
        assert!(
            !gaps.lines().any(|line| line == name),
            "remaining gap: {name}"
        );
    }
}
