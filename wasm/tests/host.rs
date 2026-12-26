//! Host tests of the WebAssembly crate. `expected_bits` runs the exports of the crate natively on
//! the rows of tests/data/*.tsv and writes `target/wasm-expected.tsv` (status and bits per row);
//! `wasm/node/replay.mjs` replays the same rows through the `.wasm` file and compares.

#![expect(
    clippy::too_many_lines,
    clippy::indexing_slicing,
    clippy::undocumented_unsafe_blocks,
    reason = "a host test: the rows are read in order, and each unsafe call is a plain export call"
)]

use core::fmt::Write as _;
use core::ptr::null_mut;
use ricemath_pressure_wasm::*;
use std::fs;

/// The number of outputs and the status of one native call.
fn call(name: &str, x: &[f64], o: &mut [f64; 12]) -> Option<(usize, i32)> {
    Some(match name {
        "lame_radial_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_lame_radial_stress(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "lame_hoop_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_lame_hoop_stress(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "thick_sphere_stresses" => (
            2,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_thick_sphere_stresses(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "compound_cylinder_interface_pressure" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_compound_cylinder_interface_pressure(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    x[5],
                    x[6],
                    x[7],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "compound_cylinder_stresses" => (
            2,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_compound_cylinder_stresses(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    x[5],
                    x[6],
                    x[7],
                    x[8],
                    x[9],
                    x[10],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "external_collapse_long" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_external_collapse_long(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "external_collapse_finite" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_external_collapse_finite(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "external_strain_factor" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_external_strain_factor(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "thick_cylinder_thermal_stress" => (
            3,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_thick_cylinder_thermal_stress(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    x[5],
                    x[6],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_pressure_thickness" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_pressure_thickness(
                    x[0],
                    x[1],
                    x[2],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_pressure_thickness_simple" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_pressure_thickness_simple(
                    x[0],
                    x[1],
                    x[2],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_pressure_from_thickness" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_pressure_from_thickness(
                    x[0],
                    x[1],
                    x[2],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_thickness_with_allowances" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_thickness_with_allowances(
                    x[0],
                    x[1],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_order_thickness" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_order_thickness(x[0], x[1], o.as_mut_ptr().cast(), null_mut())
            },
        ),
        "pipe_bending_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_bending_stress(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_torsion_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_torsion_stress(x[0], x[1], o.as_mut_ptr().cast(), null_mut())
            },
        ),
        "pipe_displacement_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_displacement_stress(
                    x[0],
                    x[1],
                    x[2],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_sustained_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_sustained_stress(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    x[5],
                    x[6],
                    x[7],
                    x[8],
                    x[9],
                    x[10],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "pipe_sustained_check" => (
            2,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_pipe_sustained_check(x[0], x[1], o.as_mut_ptr().cast(), null_mut())
            },
        ),
        "saddle_bending_moments" => (
            2,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_saddle_bending_moments(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "saddle_longitudinal_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_saddle_longitudinal_stress(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "saddle_shear_stress" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_saddle_shear_stress(x[0], x[1], x[2], o.as_mut_ptr().cast(), null_mut())
            },
        ),
        "cylinder_thickness_hoop" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_cylinder_thickness_hoop(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "cylinder_thickness_axial" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_cylinder_thickness_axial(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "sphere_thickness" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_sphere_thickness(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "cylinder_pressure_hoop" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_cylinder_pressure_hoop(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "cylinder_pressure_axial" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_cylinder_pressure_axial(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "sphere_pressure" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_sphere_pressure(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "ellipsoidal_head_stresses" => (
            3,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_ellipsoidal_head_stresses(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "ellipsoidal_head_thickness" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_ellipsoidal_head_thickness(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "ellipsoidal_head_pressure" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_ellipsoidal_head_pressure(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "conical_shell_stresses" => (
            2,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_conical_shell_stresses(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "conical_shell_thickness" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_conical_shell_thickness(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "conical_shell_pressure" => (
            1,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_conical_shell_pressure(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "opening_area_balance" => (
            6,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_opening_area_balance(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    x[5],
                    x[6],
                    x[7],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        "flange_bolt_loads" => (
            4,
            // SAFETY: `o` has room for every output of the export.
            unsafe {
                rm_pressure_flange_bolt_loads(
                    x[0],
                    x[1],
                    x[2],
                    x[3],
                    x[4],
                    x[5],
                    o.as_mut_ptr().cast(),
                    null_mut(),
                )
            },
        ),
        _ => return None,
    })
}

#[test]
fn expected_bits() {
    let root = env!("CARGO_MANIFEST_DIR");
    let mut text = String::new();
    let mut rows = 0;
    for file in ["cylinder", "external", "piping", "thickness"] {
        let data = fs::read_to_string(format!("{root}/../tests/data/{file}.tsv")).unwrap();
        let mut seen = std::collections::HashSet::new();
        for line in data.lines().skip(1).filter(|l| !l.is_empty()) {
            let c: Vec<&str> = line.split('\t').collect();
            if c[2] != "-" || !seen.insert((c[0], c[1])) {
                continue;
            }
            let x: Vec<f64> = c[3].split(';').map(|v| v.parse().unwrap()).collect();
            let mut o = [0.0_f64; 12];
            let Some((n, status)) = call(c[0], &x, &mut o) else {
                panic!("no native call for {}", c[0]);
            };
            let _ = write!(text, "{file}\t{}\t{}\t{status}", c[0], c[1]);
            for v in &o[..n] {
                let _ = write!(text, "\t{:016x}", v.to_bits());
            }
            text.push('\n');
            rows += 1;
        }
    }
    assert!(rows > 100, "rows: {rows}");
    fs::create_dir_all(format!("{root}/../target")).unwrap();
    fs::write(format!("{root}/../target/wasm-expected.tsv"), text).unwrap();
}

// The block counter is global: the two block tests must not overlap.
static BLOCKS: std::sync::Mutex<()> = std::sync::Mutex::new(());

#[test]
fn block_roundtrip() {
    let _g = BLOCKS
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    let before = rm_pressure_wasm_live_blocks();
    let p = rm_pressure_wasm_alloc(100);
    assert!(!p.is_null());
    assert_eq!(p as usize % 8, 0);
    assert_eq!(rm_pressure_wasm_live_blocks(), before + 1);
    assert_eq!(rm_pressure_wasm_free(p, 100), RM_PRESSURE_WASM_OK);
    assert_eq!(rm_pressure_wasm_live_blocks(), before);
}

#[test]
fn wrong_length_gives_an_error() {
    let _g = BLOCKS
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    let p = rm_pressure_wasm_alloc(64);
    assert_eq!(
        rm_pressure_wasm_free(p, 63),
        RM_PRESSURE_WASM_ERR_BAD_LENGTH
    );
    assert_eq!(
        rm_pressure_wasm_free(p, 65),
        RM_PRESSURE_WASM_ERR_BAD_LENGTH
    );
    assert_eq!(rm_pressure_wasm_free(p, 64), RM_PRESSURE_WASM_OK);
    // A second free and a foreign pointer are errors, not traps.
    assert_eq!(
        rm_pressure_wasm_free(p, 64),
        RM_PRESSURE_WASM_ERR_BAD_POINTER
    );
    assert_eq!(
        rm_pressure_wasm_free(null_mut(), 0),
        RM_PRESSURE_WASM_ERR_BAD_POINTER
    );
    assert!(rm_pressure_wasm_alloc(0).is_null());
    assert!(rm_pressure_wasm_alloc(usize::MAX).is_null());
    assert!(rm_pressure_wasm_alloc(RM_PRESSURE_WASM_MAX_BLOCK + 1).is_null());
}

#[test]
fn settings_text_round_trip() {
    let mut size = 0_usize;
    // SAFETY: `size` is writable.
    assert_eq!(unsafe { rm_pressure_settings_size(&raw mut size) }, 0);
    let mut block = vec![0_u64; size.div_ceil(8)];
    // SAFETY: the block has `size` bytes and 8-byte alignment.
    assert_eq!(
        unsafe { rm_pressure_settings_default(block.as_mut_ptr().cast(), size, null_mut()) },
        0
    );
    let text = b"pressure:\n  constants.speed_of_light: 3e8\n";
    let mut applied = 0_usize;
    // SAFETY: all pointers are valid for their use.
    let st = unsafe {
        rm_pressure_settings_apply_yaml(
            block.as_mut_ptr().cast(),
            text.as_ptr().cast(),
            text.len(),
            &raw mut applied,
            null_mut(),
        )
    };
    assert_eq!((st, applied), (0, 1));
}
