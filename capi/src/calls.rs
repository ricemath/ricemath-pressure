//! The plain calls of the modules `cylinder` and `thickness`. Neither module uses a setting, so
//! there are no `_with` calls. Each export has the inputs of the Rust function in the same order,
//! then `out` (a `double` or a struct) and `detail`, and returns the status. After an error `out`
//! is unchanged. An enum is an `int32_t`; a value that is not named gives `RM_PRESSURE_ERR_OUT_OF_RANGE`.

#![expect(
    clippy::many_single_char_names,
    clippy::similar_names,
    clippy::too_many_arguments,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]

use super::{Fail, RM_PRESSURE_ERR_OUT_OF_RANGE, fail, from_error, out, rm_pressure_detail, run};
use ricemath_pressure::cylinder::{self, EndCondition, Shape};
use ricemath_pressure::thickness::{self, CoverEdge};

/// Shape: a long circular cylinder.
pub const RM_PRESSURE_SHAPE_CYLINDER: i32 = 0;
/// Shape: a sphere.
pub const RM_PRESSURE_SHAPE_SPHERE: i32 = 1;
/// End condition: open ends.
pub const RM_PRESSURE_ENDS_OPEN: i32 = 0;
/// End condition: closed ends.
pub const RM_PRESSURE_ENDS_CLOSED: i32 = 1;
/// End condition: plane strain.
pub const RM_PRESSURE_ENDS_PLANE_STRAIN: i32 = 2;
/// Cover edge: clamped.
pub const RM_PRESSURE_COVER_EDGE_CLAMPED: i32 = 0;
/// Cover edge: free to turn.
pub const RM_PRESSURE_COVER_EDGE_FREE_TURNING: i32 = 1;

/// Stresses of a thin wall in Pa.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_membrane {
    /// The hoop.
    pub hoop: f64,
    /// The axial.
    pub axial: f64,
    /// The radial.
    pub radial: f64,
}

/// Stresses of a thick sphere in Pa.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_thick_sphere {
    /// The radial.
    pub radial: f64,
    /// The hoop.
    pub hoop: f64,
}

/// Stresses at the bore in Pa, and the safety factor (no unit).
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_bore_check {
    /// The radial.
    pub radial: f64,
    /// The hoop.
    pub hoop: f64,
    /// The axial.
    pub axial: f64,
    /// The von mises.
    pub von_mises: f64,
    /// The tresca.
    pub tresca: f64,
    /// The safety factor.
    pub safety_factor: f64,
}

/// Stresses of a compound cylinder in Pa.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_compound_stresses {
    /// The radial.
    pub radial: f64,
    /// The hoop.
    pub hoop: f64,
}

/// Stresses of an ellipsoidal head in Pa.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_head_stresses {
    /// The crown.
    pub crown: f64,
    /// The equator meridian.
    pub equator_meridian: f64,
    /// The equator hoop.
    pub equator_hoop: f64,
}

/// Stresses of a cone in Pa.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_cone_stresses {
    /// The hoop.
    pub hoop: f64,
    /// The meridian.
    pub meridian: f64,
}

/// Areas of an opening in m^2.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_opening_balance {
    /// The removed.
    pub removed: f64,
    /// The shell.
    pub shell: f64,
    /// The nozzle.
    pub nozzle: f64,
    /// The extra.
    pub extra: f64,
    /// The spare.
    pub spare: f64,
    /// The difference.
    pub difference: f64,
}

/// Loads in N and the bolt area in m^2.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_bolt_loads {
    /// The operating.
    pub operating: f64,
    /// The seating.
    pub seating: f64,
    /// The governing.
    pub governing: f64,
    /// The bolt area.
    pub bolt_area: f64,
}

fn bad(argument: &str) -> Fail {
    fail(
        RM_PRESSURE_ERR_OUT_OF_RANGE,
        argument,
        &"not a named value",
        (0, 0, 0),
    )
}

pub(crate) fn to_shape(v: i32) -> Result<Shape, Fail> {
    match v {
        RM_PRESSURE_SHAPE_CYLINDER => Ok(Shape::Cylinder),
        RM_PRESSURE_SHAPE_SPHERE => Ok(Shape::Sphere),
        _ => Err(bad("shape")),
    }
}

pub(crate) fn to_ends(v: i32) -> Result<EndCondition, Fail> {
    match v {
        RM_PRESSURE_ENDS_OPEN => Ok(EndCondition::Open),
        RM_PRESSURE_ENDS_CLOSED => Ok(EndCondition::Closed),
        RM_PRESSURE_ENDS_PLANE_STRAIN => Ok(EndCondition::PlaneStrain),
        _ => Err(bad("ends")),
    }
}

pub(crate) fn to_edge(v: i32) -> Result<CoverEdge, Fail> {
    match v {
        RM_PRESSURE_COVER_EDGE_CLAMPED => Ok(CoverEdge::Clamped),
        RM_PRESSURE_COVER_EDGE_FREE_TURNING => Ok(CoverEdge::FreeTurning),
        _ => Err(bad("edge")),
    }
}

/// Runs `f` and writes its result to `out` when it succeeds.
pub(crate) unsafe fn put<T>(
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

/// Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_thin_wall_membrane_stresses(
    p: f64,
    r: f64,
    t: f64,
    shape: i32,
    ends: i32,
    out: *mut rm_pressure_membrane,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let shape_ = to_shape(shape)?;
            let ends_ = to_ends(ends)?;
            cylinder::thin_wall_membrane_stresses(p, r, t, shape_, ends_)
                .map(|s| rm_pressure_membrane {
                    hoop: s.hoop,
                    axial: s.axial,
                    radial: s.radial,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_thin_wall_required_thickness(
    p: f64,
    r: f64,
    sigma_allow: f64,
    joint_efficiency: f64,
    shape: i32,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let shape_ = to_shape(shape)?;
            cylinder::thin_wall_required_thickness(p, r, sigma_allow, joint_efficiency, shape_)
                .map_err(|e| from_error(&e))
        })
    }
}

/// Lame radial stress in Pa at radius `r` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_lame_radial_stress(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    r: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            cylinder::lame_radial_stress(p_i, p_o, r_i, r_o, r).map_err(|e| from_error(&e))
        })
    }
}

/// Lame hoop stress in Pa at radius `r` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_lame_hoop_stress(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    r: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            cylinder::lame_hoop_stress(p_i, p_o, r_i, r_o, r).map_err(|e| from_error(&e))
        })
    }
}

/// Axial stress of a thick cylinder in Pa.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_thick_cylinder_axial_stress(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    nu: f64,
    ends: i32,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let ends_ = to_ends(ends)?;
            cylinder::thick_cylinder_axial_stress(p_i, p_o, r_i, r_o, nu, ends_)
                .map_err(|e| from_error(&e))
        })
    }
}

/// Radial movement in m at radius `r`; `e_modulus` in Pa.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_lame_radial_displacement(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    r: f64,
    e_modulus: f64,
    nu: f64,
    ends: i32,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let ends_ = to_ends(ends)?;
            cylinder::lame_radial_displacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends_)
                .map_err(|e| from_error(&e))
        })
    }
}

/// Stresses at the bore of a thick cylinder; `sy` in Pa.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_thick_cylinder_bore_check(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    nu: f64,
    sy: f64,
    ends: i32,
    out: *mut rm_pressure_bore_check,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let ends_ = to_ends(ends)?;
            cylinder::thick_cylinder_bore_check(p_i, p_o, r_i, r_o, nu, sy, ends_)
                .map(|s| rm_pressure_bore_check {
                    radial: s.radial,
                    hoop: s.hoop,
                    axial: s.axial,
                    von_mises: s.von_mises,
                    tresca: s.tresca,
                    safety_factor: s.safety_factor,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Stresses of a thick sphere at radius `r` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_thick_sphere_stresses(
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_o: f64,
    r: f64,
    out: *mut rm_pressure_thick_sphere,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            cylinder::thick_sphere_stresses(p_i, p_o, r_i, r_o, r)
                .map(|s| rm_pressure_thick_sphere {
                    radial: s.radial,
                    hoop: s.hoop,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_compound_cylinder_interface_pressure(
    delta: f64,
    r_i: f64,
    r_c: f64,
    r_o: f64,
    e_inner: f64,
    nu_inner: f64,
    e_outer: f64,
    nu_outer: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            cylinder::compound_cylinder_interface_pressure(
                delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer,
            )
            .map_err(|e| from_error(&e))
        })
    }
}

/// Stresses of a compound cylinder at radius `r` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_compound_cylinder_stresses(
    delta: f64,
    p_i: f64,
    p_o: f64,
    r_i: f64,
    r_c: f64,
    r_o: f64,
    e_inner: f64,
    nu_inner: f64,
    e_outer: f64,
    nu_outer: f64,
    r: f64,
    out: *mut rm_pressure_compound_stresses,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            cylinder::compound_cylinder_stresses(
                delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r,
            )
            .map(|s| rm_pressure_compound_stresses {
                radial: s.radial,
                hoop: s.hoop,
            })
            .map_err(|e| from_error(&e))
        })
    }
}

/// Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_cylinder_thickness_hoop(
    p: f64,
    r: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::cylinder_thickness_hoop(p, r, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_cylinder_pressure_hoop(
    t: f64,
    r: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::cylinder_pressure_hoop(t, r, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Wall thickness in m of a closed-end cylinder for the axial stress limit.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_cylinder_thickness_axial(
    p: f64,
    r: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::cylinder_thickness_axial(p, r, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_cylinder_pressure_axial(
    t: f64,
    r: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::cylinder_pressure_axial(t, r, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Wall thickness in m of a sphere.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_sphere_thickness(
    p: f64,
    r: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::sphere_thickness(p, r, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Pressure in Pa of a sphere wall `t` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_sphere_pressure(
    t: f64,
    r: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::sphere_pressure(t, r, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Membrane stresses of an ellipsoidal head; `a` and `b` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_ellipsoidal_head_stresses(
    p: f64,
    a: f64,
    b: f64,
    t: f64,
    out: *mut rm_pressure_head_stresses,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::ellipsoidal_head_stresses(p, a, b, t)
                .map(|s| rm_pressure_head_stresses {
                    crown: s.crown,
                    equator_meridian: s.equator_meridian,
                    equator_hoop: s.equator_hoop,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Thickness in m of an ellipsoidal head.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_ellipsoidal_head_thickness(
    p: f64,
    a: f64,
    b: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::ellipsoidal_head_thickness(p, a, b, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Pressure in Pa of an ellipsoidal head of wall `t` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_ellipsoidal_head_pressure(
    t: f64,
    a: f64,
    b: f64,
    s: f64,
    e: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::ellipsoidal_head_pressure(t, a, b, s, e).map_err(|e| from_error(&e))
        })
    }
}

/// Stresses of a cone; `alpha` in rad.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_conical_shell_stresses(
    p: f64,
    r: f64,
    t: f64,
    alpha: f64,
    out: *mut rm_pressure_cone_stresses,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::conical_shell_stresses(p, r, t, alpha)
                .map(|s| rm_pressure_cone_stresses {
                    hoop: s.hoop,
                    meridian: s.meridian,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Thickness in m of a cone; `alpha` in rad.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_conical_shell_thickness(
    p: f64,
    r: f64,
    s: f64,
    e: f64,
    alpha: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::conical_shell_thickness(p, r, s, e, alpha).map_err(|e| from_error(&e))
        })
    }
}

/// Pressure in Pa of a cone of wall `t` in m; `alpha` in rad.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_conical_shell_pressure(
    t: f64,
    r: f64,
    s: f64,
    e: f64,
    alpha: f64,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::conical_shell_pressure(t, r, s, e, alpha).map_err(|e| from_error(&e))
        })
    }
}

/// Thickness in m of a flat circular cover.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_flat_circular_cover_thickness(
    p: f64,
    a: f64,
    s: f64,
    e: f64,
    nu: f64,
    edge: i32,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let edge_ = to_edge(edge)?;
            thickness::flat_circular_cover_thickness(p, a, s, e, nu, edge_)
                .map_err(|e| from_error(&e))
        })
    }
}

/// Pressure in Pa of a flat circular cover of wall `t` in m.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_flat_circular_cover_pressure(
    t: f64,
    a: f64,
    s: f64,
    e: f64,
    nu: f64,
    edge: i32,
    out: *mut f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            let edge_ = to_edge(edge)?;
            thickness::flat_circular_cover_pressure(t, a, s, e, nu, edge_)
                .map_err(|e| from_error(&e))
        })
    }
}

/// Area balance of an opening in m^2.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_opening_area_balance(
    d: f64,
    t_r: f64,
    t: f64,
    width: f64,
    t_n: f64,
    t_rn: f64,
    height: f64,
    extra: f64,
    out: *mut rm_pressure_opening_balance,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::opening_area_balance(d, t_r, t, width, t_n, t_rn, height, extra)
                .map(|s| rm_pressure_opening_balance {
                    removed: s.removed,
                    shell: s.shell,
                    nozzle: s.nozzle,
                    extra: s.extra,
                    spare: s.spare,
                    difference: s.difference,
                })
                .map_err(|e| from_error(&e))
        })
    }
}

/// Flange bolt loads in N and the bolt area in m^2.
///
/// # Safety
/// `out` and `detail` must be NULL or point to writable values of their type.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_flange_bolt_loads(
    g: f64,
    b: f64,
    p: f64,
    gasket_stress_operation: f64,
    gasket_stress_seating: f64,
    bolt_stress: f64,
    out: *mut rm_pressure_bolt_loads,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        put(detail, out, || {
            thickness::flange_bolt_loads(
                g,
                b,
                p,
                gasket_stress_operation,
                gasket_stress_seating,
                bolt_stress,
            )
            .map(|s| rm_pressure_bolt_loads {
                operating: s.operating,
                seating: s.seating,
                governing: s.governing,
                bolt_area: s.bolt_area,
            })
            .map_err(|e| from_error(&e))
        })
    }
}
