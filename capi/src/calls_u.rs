//! The calls with uncertainty: the `_u` and `_propagate` forms of the modules `cylinder`,
//! `thickness`, `external`, `limit` and `piping`.
//!
//! One table at the end of this file gives every export. The macros `single!` and `multi!` write the
//! exports from a table row, and `tools/gen_capi.py` writes the header from the same rows, so no form
//! is forgotten. A test compares the table with the public functions of the crate.
//!
//! The crate has no `_budget` function yet, so the table has no budget row. When one is added, the
//! comparison test fails until a row is written.
//!
//! * `_u`: each input is an `rm_pressure_measured` passed by value, in the order of the Rust call;
//!   an enum is an `int32_t` at the place it has in the Rust call. A single output goes to an
//!   `rm_pressure_uncertain`; several outputs go to an array of `rm_pressure_field`.
//! * `_propagate`: `values` and `std_devs` are arrays of the inputs; `correlation` is the matrix row by
//!   row (N x N doubles) or NULL for none; `gradient` gets N doubles for a single output, or M rows
//!   of N doubles (one row for each output) for several outputs.
//!
//! A warning is a field of the result and never an error. An output that is not available has the
//! field status `RM_PRESSURE_ERR_UNAVAILABLE`; the detail struct then has the name of the first such
//! field in `argument` and the reason in `reason`, and the return value stays 0. After an error the
//! outputs are unchanged.

#![expect(
    missing_docs,
    clippy::many_single_char_names,
    clippy::similar_names,
    clippy::too_many_arguments,
    clippy::missing_panics_doc,
    clippy::missing_safety_doc,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]

use crate::calls::{put, to_edge, to_ends, to_shape};
use crate::calls_other::to_criterion;
use crate::{
    Fail, RM_PRESSURE_ERR_UNAVAILABLE, RM_PRESSURE_OK, fail, from_uncertain, null,
    rm_pressure_detail, rm_pressure_measured, rm_pressure_uncertain, run, uncertain_parts,
};
use ricemath_pressure::uncertain::{Field, Measured};
use ricemath_pressure::{cylinder, external, limit, piping, thickness};

/// One output of a call with several outputs.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_field {
    /// `RM_PRESSURE_OK`, or `RM_PRESSURE_ERR_UNAVAILABLE` when the output cannot be given.
    pub status: i32,
    /// The value (0 when not available).
    pub value: f64,
    /// The standard deviation (0 when not available).
    pub std_dev: f64,
    /// The warning kind (`RM_PRESSURE_WARN_*`).
    pub warning_kind: i32,
    /// The name of the input of the warning (NUL-terminated).
    pub warning_input: [u8; 48],
}

/// Checks a measured number and makes the Rust type.
fn measured(m: rm_pressure_measured) -> Result<Measured<f64>, Fail> {
    Measured::new(m.value, m.std_dev).map_err(|e| from_uncertain(&e))
}

/// Reads `N` doubles from a pointer.
unsafe fn read_vec<const N: usize>(p: *const f64, name: &str) -> Result<[f64; N], Fail> {
    if p.is_null() {
        return Err(null(name));
    }
    // SAFETY: the caller promises that `p` points to `N` readable doubles.
    Ok(unsafe { p.cast::<[f64; N]>().read_unaligned() })
}

/// Reads an optional `N` x `N` matrix (row by row); NULL gives `None`.
unsafe fn read_matrix<const N: usize>(p: *const f64) -> Option<[[f64; N]; N]> {
    if p.is_null() {
        return None;
    }
    // SAFETY: the caller promises that a non-NULL `p` points to `N * N` readable doubles.
    Some(unsafe { p.cast::<[[f64; N]; N]>().read_unaligned() })
}

/// The C form of one output.
fn field_parts(f: Field<f64>) -> rm_pressure_field {
    match f {
        Ok(u) => {
            let p = uncertain_parts(u.value, u.std_dev, u.warning);
            rm_pressure_field {
                status: RM_PRESSURE_OK,
                value: p.value,
                std_dev: p.std_dev,
                warning_kind: p.warning_kind,
                warning_input: p.warning_input,
            }
        }
        Err(_) => rm_pressure_field {
            status: RM_PRESSURE_ERR_UNAVAILABLE,
            value: 0.0,
            std_dev: 0.0,
            warning_kind: 0,
            warning_input: [0; 48],
        },
    }
}

/// Writes the first unavailable output (name and reason) to the detail of a call that succeeded.
unsafe fn note_unavailable(
    code: i32,
    detail: *mut rm_pressure_detail,
    first: Option<(&'static str, &'static str)>,
) {
    if let (RM_PRESSURE_OK, false, Some((name, reason))) = (code, detail.is_null(), first) {
        let d = fail(RM_PRESSURE_ERR_UNAVAILABLE, name, &reason, (0, 0, 0)).detail;
        // SAFETY: the caller promises that a non-NULL `detail` points to a writable struct.
        unsafe { detail.write(d) };
    }
}

/// Writes the exports of a function with one output.
macro_rules! single {
    ($name:ident, $ru:path, $rp:path,
     [$($a:ident),+], [$($e:ident = $conv:path),*], [$($z:ident),*]) => {
        pub mod $name {
            use super::*;
            const N: usize = [$(stringify!($a),)+ $(stringify!($z),)*].len();

            #[unsafe(export_name = concat!("rm_pressure_", stringify!($name), "_u"))]
            pub unsafe extern "C" fn u(
                $($a: rm_pressure_measured,)+ $($e: i32,)* $($z: rm_pressure_measured,)*
                out: *mut rm_pressure_uncertain,
                detail: *mut rm_pressure_detail,
            ) -> i32 {
                // SAFETY: the caller keeps the promises of this export.
                unsafe {
                    put(detail, out, || {
                        $(let $a = measured($a)?;)+
                        $(let $e = $conv($e)?;)*
                        $(let $z = measured($z)?;)*
                        let res = $ru($($a,)+ $($e,)* $($z),*).map_err(|e| from_uncertain(&e))?;
                        Ok(uncertain_parts(res.value, res.std_dev, res.warning))
                    })
                }
            }

            #[unsafe(export_name = concat!("rm_pressure_", stringify!($name), "_propagate"))]
            pub unsafe extern "C" fn propagate(
                values: *const f64,
                std_devs: *const f64,
                correlation: *const f64,
                $($e: i32,)*
                out: *mut rm_pressure_uncertain,
                gradient: *mut f64,
                detail: *mut rm_pressure_detail,
            ) -> i32 {
                // SAFETY: the caller keeps the promises of this export.
                unsafe {
                    run(detail, || {
                        let dst = crate::out(out, "out")?;
                        let grad = crate::out(gradient, "gradient")?;
                        let v = read_vec::<N>(values, "values")?;
                        let s = read_vec::<N>(std_devs, "std_devs")?;
                        let c = read_matrix::<N>(correlation);
                        $(let $e = $conv($e)?;)*
                        let res = $rp(&v, &s, c.as_ref(), $($e),*).map_err(|e| from_uncertain(&e))?;
                        // SAFETY: both pointers are not NULL; the caller promises they are writable.
                        dst.write(uncertain_parts(
                            res.output.value,
                            res.output.std_dev,
                            res.output.warning,
                        ));
                        grad.cast::<[f64; N]>().write_unaligned(res.gradient);
                        Ok(())
                    })
                }
            }
        }
    };
}

/// Writes the exports of a function with several outputs.
macro_rules! multi {
    ($name:ident, $ru:path, $rp:path,
     [$($a:ident),+], [$($e:ident = $conv:path),*], [$($z:ident),*], [$($f:ident),+]) => {
        pub mod $name {
            use super::*;
            const N: usize = [$(stringify!($a),)+ $(stringify!($z),)*].len();

            #[unsafe(export_name = concat!("rm_pressure_", stringify!($name), "_u"))]
            pub unsafe extern "C" fn u(
                $($a: rm_pressure_measured,)+ $($e: i32,)* $($z: rm_pressure_measured,)*
                outputs: *mut rm_pressure_field,
                detail: *mut rm_pressure_detail,
            ) -> i32 {
                let mut first: Option<(&'static str, &'static str)> = None;
                // SAFETY: the caller keeps the promises of this export.
                let code = unsafe {
                    run(detail, || {
                        let dst = crate::out(outputs, "outputs")?;
                        $(let $a = measured($a)?;)+
                        $(let $e = $conv($e)?;)*
                        $(let $z = measured($z)?;)*
                        let res = $ru($($a,)+ $($e,)* $($z),*).map_err(|e| from_uncertain(&e))?;
                        let fields = [$(res.$f),+];
                        let names = [$(stringify!($f)),+];
                        for (k, f) in fields.iter().enumerate() {
                            if let (None, Err(un)) = (first, f) {
                                first = Some((names[k], un.reason));
                            }
                            // SAFETY: the caller promises room for one field for each output.
                            dst.add(k).write(field_parts(*f));
                        }
                        Ok(())
                    })
                };
                // SAFETY: the caller keeps the promises of this export.
                unsafe { note_unavailable(code, detail, first) };
                code
            }

            #[unsafe(export_name = concat!("rm_pressure_", stringify!($name), "_propagate"))]
            pub unsafe extern "C" fn propagate(
                values: *const f64,
                std_devs: *const f64,
                correlation: *const f64,
                $($e: i32,)*
                outputs: *mut rm_pressure_field,
                gradient: *mut f64,
                detail: *mut rm_pressure_detail,
            ) -> i32 {
                let mut first: Option<(&'static str, &'static str)> = None;
                // SAFETY: the caller keeps the promises of this export.
                let code = unsafe {
                    run(detail, || {
                        let dst = crate::out(outputs, "outputs")?;
                        let grad = crate::out(gradient, "gradient")?;
                        let v = read_vec::<N>(values, "values")?;
                        let s = read_vec::<N>(std_devs, "std_devs")?;
                        let c = read_matrix::<N>(correlation);
                        $(let $e = $conv($e)?;)*
                        let res = $rp(&v, &s, c.as_ref(), $($e),*).map_err(|e| from_uncertain(&e))?;
                        let fields = [$(res.outputs.$f),+];
                        let names = [$(stringify!($f)),+];
                        for (k, f) in fields.iter().enumerate() {
                            if let (None, Err(un)) = (first, f) {
                                first = Some((names[k], un.reason));
                            }
                            // SAFETY: the caller promises room for one field for each output.
                            dst.add(k).write(field_parts(*f));
                        }
                        for (k, row) in res.gradient.iter().enumerate() {
                            // SAFETY: the caller promises room for N doubles for each output.
                            grad.add(k * N).cast::<[f64; N]>().write_unaligned(*row);
                        }
                        Ok(())
                    })
                };
                // SAFETY: the caller keeps the promises of this export.
                unsafe { note_unavailable(code, detail, first) };
                code
            }
        }
    };
}

// The table. One row for each function of the crate that has the forms `_u` and `_propagate`.
// `tools/gen_capi.py` reads these lines; keep one row on one line.
// single!(name, rust _u, rust _propagate, [inputs], [enum = converter], [inputs after the enum]);
// multi!(name, rust _u, rust _propagate, [inputs], [enum = converter], [inputs after the enum], [outputs]);
#[rustfmt::skip]
single!(lame_radial_stress, cylinder::lame_radial_stress_u, cylinder::lame_radial_stress_propagate, [p_i, p_o, r_i, r_o, r], [], []);
#[rustfmt::skip]
single!(lame_hoop_stress, cylinder::lame_hoop_stress_u, cylinder::lame_hoop_stress_propagate, [p_i, p_o, r_i, r_o, r], [], []);
#[rustfmt::skip]
single!(thick_cylinder_axial_stress, cylinder::thick_cylinder_axial_stress_u, cylinder::thick_cylinder_axial_stress_propagate, [p_i, p_o, r_i, r_o, nu], [ends = to_ends], []);
#[rustfmt::skip]
single!(lame_radial_displacement, cylinder::lame_radial_displacement_u, cylinder::lame_radial_displacement_propagate, [p_i, p_o, r_i, r_o, r, e_modulus, nu], [ends = to_ends], []);
#[rustfmt::skip]
single!(thin_wall_required_thickness, cylinder::thin_wall_required_thickness_u, cylinder::thin_wall_required_thickness_propagate, [p, r, sigma_allow, joint_efficiency], [shape = to_shape], []);
#[rustfmt::skip]
single!(compound_cylinder_interface_pressure, cylinder::compound_cylinder_interface_pressure_u, cylinder::compound_cylinder_interface_pressure_propagate, [delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer], [], []);
#[rustfmt::skip]
multi!(thin_wall_membrane_stresses, cylinder::thin_wall_membrane_stresses_u, cylinder::thin_wall_membrane_stresses_propagate, [p, r, t], [shape = to_shape, ends = to_ends], [], [hoop, axial, radial]);
#[rustfmt::skip]
multi!(thick_sphere_stresses, cylinder::thick_sphere_stresses_u, cylinder::thick_sphere_stresses_propagate, [p_i, p_o, r_i, r_o, r], [], [], [radial, hoop]);
#[rustfmt::skip]
multi!(thick_cylinder_bore_check, cylinder::thick_cylinder_bore_check_u, cylinder::thick_cylinder_bore_check_propagate, [p_i, p_o, r_i, r_o, nu, sy], [ends = to_ends], [], [radial, hoop, axial, von_mises, tresca, safety_factor]);
#[rustfmt::skip]
multi!(compound_cylinder_stresses, cylinder::compound_cylinder_stresses_u, cylinder::compound_cylinder_stresses_propagate, [delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r], [], [], [radial, hoop]);
#[rustfmt::skip]
single!(cylinder_thickness_hoop, thickness::cylinder_thickness_hoop_u, thickness::cylinder_thickness_hoop_propagate, [p, r, s, e], [], []);
#[rustfmt::skip]
single!(cylinder_thickness_axial, thickness::cylinder_thickness_axial_u, thickness::cylinder_thickness_axial_propagate, [p, r, s, e], [], []);
#[rustfmt::skip]
single!(sphere_thickness, thickness::sphere_thickness_u, thickness::sphere_thickness_propagate, [p, r, s, e], [], []);
#[rustfmt::skip]
single!(cylinder_pressure_hoop, thickness::cylinder_pressure_hoop_u, thickness::cylinder_pressure_hoop_propagate, [t, r, s, e], [], []);
#[rustfmt::skip]
single!(cylinder_pressure_axial, thickness::cylinder_pressure_axial_u, thickness::cylinder_pressure_axial_propagate, [t, r, s, e], [], []);
#[rustfmt::skip]
single!(sphere_pressure, thickness::sphere_pressure_u, thickness::sphere_pressure_propagate, [t, r, s, e], [], []);
#[rustfmt::skip]
single!(ellipsoidal_head_thickness, thickness::ellipsoidal_head_thickness_u, thickness::ellipsoidal_head_thickness_propagate, [p, a, b, s, e], [], []);
#[rustfmt::skip]
single!(ellipsoidal_head_pressure, thickness::ellipsoidal_head_pressure_u, thickness::ellipsoidal_head_pressure_propagate, [t, a, b, s, e], [], []);
#[rustfmt::skip]
single!(conical_shell_thickness, thickness::conical_shell_thickness_u, thickness::conical_shell_thickness_propagate, [p, r, s, e, alpha], [], []);
#[rustfmt::skip]
single!(conical_shell_pressure, thickness::conical_shell_pressure_u, thickness::conical_shell_pressure_propagate, [t, r, s, e, alpha], [], []);
#[rustfmt::skip]
single!(flat_circular_cover_thickness, thickness::flat_circular_cover_thickness_u, thickness::flat_circular_cover_thickness_propagate, [p, a, s, e, nu], [edge = to_edge], []);
#[rustfmt::skip]
single!(flat_circular_cover_pressure, thickness::flat_circular_cover_pressure_u, thickness::flat_circular_cover_pressure_propagate, [t, a, s, e, nu], [edge = to_edge], []);
#[rustfmt::skip]
multi!(ellipsoidal_head_stresses, thickness::ellipsoidal_head_stresses_u, thickness::ellipsoidal_head_stresses_propagate, [p, a, b, t], [], [], [crown, equator_meridian, equator_hoop]);
#[rustfmt::skip]
multi!(conical_shell_stresses, thickness::conical_shell_stresses_u, thickness::conical_shell_stresses_propagate, [p, r, t, alpha], [], [], [hoop, meridian]);
#[rustfmt::skip]
multi!(opening_area_balance, thickness::opening_area_balance_u, thickness::opening_area_balance_propagate, [d, t_r, t, width, t_n, t_rn, height, extra], [], [], [removed, shell, nozzle, extra, spare, difference]);
#[rustfmt::skip]
multi!(flange_bolt_loads, thickness::flange_bolt_loads_u, thickness::flange_bolt_loads_propagate, [g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress], [], [], [operating, seating, governing, bolt_area]);
#[rustfmt::skip]
single!(external_collapse_long, external::external_collapse_long_u, external::external_collapse_long_propagate, [e, nu, t, d], [], []);
#[rustfmt::skip]
single!(external_collapse_finite, external::external_collapse_finite_u, external::external_collapse_finite_propagate, [e, nu, t, d, length], [], []);
#[rustfmt::skip]
single!(external_strain_factor, external::external_strain_factor_u, external::external_strain_factor_propagate, [nu, d, t, length], [], []);
#[rustfmt::skip]
single!(autofrettage_pressure, limit::autofrettage_pressure_u, limit::autofrettage_pressure_propagate, [r_i, r_o, c, sy], [criterion = to_criterion], []);
#[rustfmt::skip]
single!(full_yield_pressure, limit::full_yield_pressure_u, limit::full_yield_pressure_propagate, [r_i, r_o, sy], [criterion = to_criterion], []);
#[rustfmt::skip]
multi!(autofrettage_residual_stresses, limit::autofrettage_residual_stresses_u, limit::autofrettage_residual_stresses_propagate, [r_i, r_o, c, sy], [criterion = to_criterion], [r], [radial, hoop]);
#[rustfmt::skip]
multi!(thick_cylinder_thermal_stress, limit::thick_cylinder_thermal_stress_u, limit::thick_cylinder_thermal_stress_propagate, [e, alpha, nu, r_i, r_o, dt, r], [], [], [radial, hoop, axial]);
#[rustfmt::skip]
single!(pipe_pressure_thickness, piping::pipe_pressure_thickness_u, piping::pipe_pressure_thickness_propagate, [p, d_o, s], [], []);
#[rustfmt::skip]
single!(pipe_pressure_thickness_simple, piping::pipe_pressure_thickness_simple_u, piping::pipe_pressure_thickness_simple_propagate, [p, d_o, s], [], []);
#[rustfmt::skip]
single!(pipe_pressure_from_thickness, piping::pipe_pressure_from_thickness_u, piping::pipe_pressure_from_thickness_propagate, [t, d_o, s], [], []);
#[rustfmt::skip]
single!(pipe_thickness_with_allowances, piping::pipe_thickness_with_allowances_u, piping::pipe_thickness_with_allowances_propagate, [t, c], [], []);
#[rustfmt::skip]
single!(pipe_order_thickness, piping::pipe_order_thickness_u, piping::pipe_order_thickness_propagate, [t_m, tol], [], []);
#[rustfmt::skip]
single!(pipe_bending_stress, piping::pipe_bending_stress_u, piping::pipe_bending_stress_propagate, [m_in, m_out, i_in, i_out, z], [], []);
#[rustfmt::skip]
single!(pipe_torsion_stress, piping::pipe_torsion_stress_u, piping::pipe_torsion_stress_propagate, [m_t, z], [], []);
#[rustfmt::skip]
single!(pipe_displacement_stress, piping::pipe_displacement_stress_u, piping::pipe_displacement_stress_propagate, [s_a, s_b, s_t], [], []);
#[rustfmt::skip]
single!(pipe_sustained_stress, piping::pipe_sustained_stress_u, piping::pipe_sustained_stress_propagate, [p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z], [], []);
#[rustfmt::skip]
single!(saddle_longitudinal_stress, piping::saddle_longitudinal_stress_u, piping::saddle_longitudinal_stress_propagate, [m, r, t, k1], [], []);
#[rustfmt::skip]
single!(saddle_shear_stress, piping::saddle_shear_stress_u, piping::saddle_shear_stress_propagate, [v, r, t], [], []);
#[rustfmt::skip]
multi!(pipe_sustained_check, piping::pipe_sustained_check_u, piping::pipe_sustained_check_propagate, [s_l, s_h], [], [], [ratio, margin]);
#[rustfmt::skip]
multi!(saddle_bending_moments, piping::saddle_bending_moments_u, piping::saddle_bending_moments_propagate, [q, l, r, h, a], [], [], [midspan, saddle]);
