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
            // SAFETY: `o` has room for every output of the export
KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 7553 bytes)
