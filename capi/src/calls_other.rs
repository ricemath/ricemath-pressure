//! The plain calls of the modules `external`, `limit` and `piping`. No function of these modules
//! uses a setting, so there are no `_with` calls. Each export has the inputs of the Rust function in
//! the same order, then `out` (a `double` or a struct) and `detail`, and returns the status. After an
//! error `out` is unchanged. An enum is an `int32_t`; a value that is not named gives
//! `RM_PRESSURE_ERR_OUT_OF_RANGE`.

#![expect(
    clippy::many_single_char_names,
    clippy::similar_names,
    clippy::too_many_arguments,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]

use super::{Fail, RM_PRESSURE_ERR_OUT_OF_RANGE, fail, from_error, out, rm_pressure_detail, run};
use ricemath_pressure::external::{self, CollapseMode};
use ricemath_pressure::limit::{self, Criterion, LengthLimit};
use ricemath_pressure::piping;

/// Collapse formula: the long-tube formula governs.
pub const RM_PRESSURE_COLLAPSE_LONG_TUBE: i32 = 0;
/// Collapse formula: the finite-length formula governs.
pub const RM_PRESSURE_COLLAPSE_FINITE_LENGTH: i32 = 1;
/// Yield criterion: Tresca.
pub const RM_PRESSURE_CRITERION_TRESCA: i32 = 0;
/// Yield criterion: von Mises for a wall that does not get longer.
pub const RM_PRESSURE_CRITERION_VON_MISES_CLOSED_ENDS: i32 = 1;
/// Length limit: any length is allowed.
pub const RM_PRESSURE_LENGTH_ANY: i32 = 0;
/// Length limit: the `length` field holds the longest unsupported length.
pub const RM_PRESSURE_LENGTH_LIMITED: i32 = 1;

/// Collapse pressure in Pa and the governing formula (`RM_PRESSURE_COLLAPSE_*`).
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_collapse_result {
    /// The pressure.
    pub pressure: f64,
    /// The governing.
    pub governing: i32,
}

/// Answer of the length limit: a `RM_PRESSURE_LENGTH_*` kind and the length in m (0 for any length).
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_length_limit {
    /// The kind.
    pub kind: i32,
    /// The length.
    pub length: f64,
}

/// Residual stresses in Pa after autofrettage, and 1 when the bore yields again on unloading.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_autofrettage_residual {
    /// The radial.
    pub radial: f64,
    /// The hoop.
    pub hoop: f64,
    /// The bore reyields.
    pub bore_reyields: i32,
}

/// Thermal stresses of a thick cylinder in Pa.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_thermal_stresses {
    /// The radial.
    pub radial: f64,
    /// The hoop.
    pub hoop: f64,
    /// The axial.
    pub axial: f64,
}

/// Ratio of the sustained stress to the permitted stress (no unit) and the margin in Pa.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_sustained_check {
    /// The ratio.
    pub ratio: f64,
    /// The margin.
    pub margin: f64,
}

/// Bending moments in N m at midspan and at the saddle.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_saddle_moments {
    /// The midspan.
    pub midspan: f64,
    /// The saddle.
    pub saddle: f64,
}

pub(crate) fn to_criterion(v: i32) -> Result<Criterion, Fail> {
    match v {
        RM_PRESSURE_CRITERION_TRESCA => Ok(Criterion::Tresca),
        RM_PRESSURE_CRITERION_VON_MISES_CLOSED_ENDS => Ok(Criterion::VonMisesClosedEnds),
        _ => Err(fail(
            RM_PRESSURE_ERR_OUT_OF_RANGE,
            "criterion",
            &"not a named value",
            (0, 0, 0),
        )),
    }
}

/// Runs `f` and writes its result to `out` when it succeeds.
unsafe fn put<T>(
    detail: *mut rm_pressure_detail,
    dst: *mut T,
    f: impl FnOnce() -> Result<T, Fail>,
) -> i32 {
    // SAFETY: the caller keeps the promises of the export that calls this function.
    unsafe {
        run(detail, || {
            let p = out(dst, "out")?;
            let v = f()?;
            // SAFETY: `p` is not NULL and the caller promises it is writable.
            p.write(v);
            Ok(())
        })
    }
}

/// Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_external_collapse_long(
    e: f64,
    nu: f64,
    t: f64,
    d: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            external::external_collapse_long(e, nu, t, d).map_err(|e| from_error(&e))
        })
    }
}

/// Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_external_collapse_finite(
    e: f64,
    nu: f64,
    t: f64,
    d: f64,
    length: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            external::external_collapse_finite(e, nu, t, d, length).map_err(|e| from_error(&e))
        })
    }
}

/// The larger of the two collapse pressures in Pa, and the formula that governs.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_external_collapse(
    e: f64,
    nu: f64,
    t: f64,
    d: f64,
    length: f64,
    out: *mut rm_pressure_collapse_result,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            external::external_collapse(e, nu, t, d, length)
                .map(|s| rm_pressure_collapse_result {
                    pressure: s.pressure,
                    governing: match s.governing {
                        CollapseMode::LongTube => RM_PRESSURE_COLLAPSE_LONG_TUBE,
                        CollapseMode::FiniteLength => RM_PRESSURE_COLLAPSE_FINITE_LENGTH,
                    },
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_external_strain_factor(
    nu: f64,
    d: f64,
    t: f64,
    length: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            external::external_strain_factor(nu, d, t, length).map_err(|e| from_error(&e))
        })
    }
}

/// Longest unsupported length in m for the external pressure `p` in Pa and a design factor.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_largest_unsupported_length(
    p: f64,
    e: f64,
    nu: f64,
    t: f64,
    d: f64,
    design_factor: f64,
    out: *mut rm_pressure_length_limit,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            limit::largest_unsupported_length(p, e, nu, t, d, design_factor)
                .map(|s| match s {
                    LengthLimit::AnyLength => rm_pressure_length_limit {
                        kind: RM_PRESSURE_LENGTH_ANY,
                        length: 0.0,
                    },
                    LengthLimit::Length(l) => rm_pressure_length_limit {
                        kind: RM_PRESSURE_LENGTH_LIMITED,
                        length: l,
                    },
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_autofrettage_pressure(
    r_i: f64,
    r_o: f64,
    c: f64,
    sy: f64,
    criterion: i32,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let criterion_ = to_criterion(criterion)?;
            limit::autofrettage_pressure(r_i, r_o, c, sy, criterion_).map_err(|e| from_error(&e))
        })
    }
}

/// Residual stresses in Pa at radius `r` in m after autofrettage.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_autofrettage_residual_stresses(
    r_i: f64,
    r_o: f64,
    c: f64,
    sy: f64,
    criterion: i32,
    r: f64,
    out: *mut rm_pressure_autofrettage_residual,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let criterion_ = to_criterion(criterion)?;
            limit::autofrettage_residual_stresses(r_i, r_o, c, sy, criterion_, r)
                .map(|s| rm_pressure_autofrettage_residual {
                    radial: s.radial,
                    hoop: s.hoop,
                    bore_reyields: i32::from(s.bore_reyields),
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_full_yield_pressure(
    r_i: f64,
    r_o: f64,
    sy: f64,
    criterion: i32,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let criterion_ = to_criterion(criterion)?;
            limit::full_yield_pressure(r_i, r_o, sy, criterion_).map_err(|e| from_error(&e))
        })
    }
}

/// Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_thick_cylinder_thermal_stress(
    e: f64,
    alpha: f64,
    nu: f64,
    r_i: f64,
    r_o: f64,
    dt: f64,
    r: f64,
    out: *mut rm_pressure_thermal_stresses,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            limit::thick_cylinder_thermal_stress(e, alpha, nu, r_i, r_o, dt, r)
                .map(|s| rm_pressure_thermal_stresses {
                    radial: s.radial,
                    hoop: s.hoop,
                    axial: s.axial,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Pipe wall in m for `p` and `s` in Pa and `d_o` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_pressure_thickness(
    p: f64,
    d_o: f64,
    s: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_pressure_thickness(p, d_o, s).map_err(|e| from_error(&e))
        })
    }
}

/// Pipe wall in m, `p d_o / (2 s)`.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_pressure_thickness_simple(
    p: f64,
    d_o: f64,
    s: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_pressure_thickness_simple(p, d_o, s).map_err(|e| from_error(&e))
        })
    }
}

/// Pressure in Pa of a pipe wall `t` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_pressure_from_thickness(
    t: f64,
    d_o: f64,
    s: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_pressure_from_thickness(t, d_o, s).map_err(|e| from_error(&e))
        })
    }
}

/// Wall plus allowances in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_thickness_with_allowances(
    t: f64,
    c: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_thickness_with_allowances(t, c).map_err(|e| from_error(&e))
        })
    }
}

/// Thickness in m to order for a mill tolerance `tol` (a fraction).
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_order_thickness(
    t_m: f64,
    tol: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_order_thickness(t_m, tol).map_err(|e| from_error(&e))
        })
    }
}

/// Bending stress in Pa from moments in N m and section modulus `z` in m^3.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_bending_stress(
    m_in: f64,
    m_out: f64,
    i_in: f64,
    i_out: f64,
    z: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_bending_stress(m_in, m_out, i_in, i_out, z).map_err(|e| from_error(&e))
        })
    }
}

/// Torsion stress in Pa: `m_t` in N m, `z` in m^3.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_torsion_stress(
    m_t: f64,
    z: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_torsion_stress(m_t, z).map_err(|e| from_error(&e))
        })
    }
}

/// Displacement stress range in Pa.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_displacement_stress(
    s_a: f64,
    s_b: f64,
    s_t: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_displacement_stress(s_a, s_b, s_t).map_err(|e| from_error(&e))
        })
    }
}

/// Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_sustained_stress(
    p: f64,
    d: f64,
    t: f64,
    f_axial: f64,
    m_in: f64,
    m_out: f64,
    m_t: f64,
    i_in: f64,
    i_out: f64,
    area: f64,
    z: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_sustained_stress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z)
                .map_err(|e| from_error(&e))
        })
    }
}

/// Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa).
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_sustained_check(
    s_l: f64,
    s_h: f64,
    out: *mut rm_pressure_sustained_check,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::pipe_sustained_check(s_l, s_h)
                .map(|s| rm_pressure_sustained_check {
                    ratio: s.ratio,
                    margin: s.margin,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_saddle_bending_moments(
    q: f64,
    l: f64,
    r: f64,
    h: f64,
    a: f64,
    out: *mut rm_pressure_saddle_moments,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::saddle_bending_moments(q, l, r, h, a)
                .map(|s| rm_pressure_saddle_moments {
                    midspan: s.midspan,
                    saddle: s.saddle,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_saddle_longitudinal_stress(
    m: f64,
    r: f64,
    t: f64,
    k1: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::saddle_longitudinal_stress(m, r, t, k1).map_err(|e| from_error(&e))
        })
    }
}

/// Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_saddle_shear_stress(
    v: f64,
    r: f64,
    t: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            piping::saddle_shear_stress(v, r, t).map_err(|e| from_error(&e))
        })
    }
}
