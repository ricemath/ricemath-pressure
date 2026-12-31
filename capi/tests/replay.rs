//! Replays tests/data/cylinder.tsv and tests/data/thickness.tsv through the C exports. Each export
//! must give the same bits as the Rust call, and the same status for an invalid input. The
//! modules `cylinder` and `thickness` have no `_with` calls: no function takes a settings block.

type TestResult<T> = Result<T, Box<dyn std::error::Error>>;
type CallOutput = (Vec<&'static str>, Pair);
type Row = (String, String, Vec<f64>, Vec<(String, f64)>);
type Case = (String, String, String, Vec<f64>, Vec<(String, f64)>);

use core::ptr::null_mut;
use ricemath_pressure::Error;
use ricemath_pressure::cylinder::{self, EndCondition, Shape};
use ricemath_pressure::thickness::{self, CoverEdge};
use ricemath_pressure_capi::calls::*;
use ricemath_pressure_capi::*;

fn ends_of(s: &str) -> (i32, EndCondition) {
    match s {
        "open" => (RM_PRESSURE_ENDS_OPEN, EndCondition::Open),
        "closed" => (RM_PRESSURE_ENDS_CLOSED, EndCondition::Closed),
        _ => (RM_PRESSURE_ENDS_PLANE_STRAIN, EndCondition::PlaneStrain),
    }
}

fn shape_of(s: &str) -> (i32, Shape) {
    if s == "sphere" {
        (RM_PRESSURE_SHAPE_SPHERE, Shape::Sphere)
    } else {
        (RM_PRESSURE_SHAPE_CYLINDER, Shape::Cylinder)
    }
}

fn edge_of(s: &str) -> (i32, CoverEdge) {
    if s == "free" {
        (RM_PRESSURE_COVER_EDGE_FREE_TURNING, CoverEdge::FreeTurning)
    } else {
        (RM_PRESSURE_COVER_EDGE_CLAMPED, CoverEdge::Clamped)
    }
}

fn code(e: &Error) -> i32 {
    match e {
        Error::OutOfRange { .. } => RM_PRESSURE_ERR_OUT_OF_RANGE,
        Error::NotFinite { .. } => RM_PRESSURE_ERR_NOT_FINITE,
        _ => RM_PRESSURE_ERR_BAD_SETTING,
    }
}

/// The status and the output of the C export, and the result of the Rust call.
type Pair = (i32, Vec<f64>, Result<Vec<f64>, Error>);

fn call(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    match function {
        "thin_wall_membrane_stresses" | "thin_wall_required_thickness" => {
            call_group_0(function, opt, x)
        }
        "lame_radial_stress" | "lame_hoop_stress" => call_group_1(function, opt, x),
        "thick_cylinder_axial_stress" | "lame_radial_displacement" => {
            call_group_2(function, opt, x)
        }
        "thick_cylinder_bore_check" | "thick_sphere_stresses" => call_group_3(function, opt, x),
        "compound_cylinder_interface_pressure" | "compound_cylinder_stresses" => {
            call_group_4(function, opt, x)
        }
        "cylinder_thickness_hoop" | "cylinder_pressure_hoop" => call_group_5(function, opt, x),
        "cylinder_thickness_axial" | "cylinder_pressure_axial" => call_group_6(function, opt, x),
        "sphere_thickness" | "sphere_pressure" => call_group_7(function, opt, x),
        "ellipsoidal_head_stresses" | "ellipsoidal_head_thickness" => {
            call_group_8(function, opt, x)
        }
        "ellipsoidal_head_pressure" | "conical_shell_stresses" => call_group_9(function, opt, x),
        "conical_shell_thickness" | "conical_shell_pressure" => call_group_10(function, opt, x),
        "flat_circular_cover_thickness" | "flat_circular_cover_pressure" => {
            call_group_11(function, opt, x)
        }
        "opening_area_balance" | "flange_bolt_loads" => call_group_12(function, opt, x),
        other => Err(format!("unknown function {other}").into()),
    }
}

fn call_group_0(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "thin_wall_membrane_stresses" => {
            let [x0, x1, x2, ..] = x else {
                return Err("missing input".into());
            };
            let (sh, en) = opt.split_once(':').ok_or("missing shape and ends")?;
            let (cs, rs) = shape_of(sh);
            let (ce, re) = ends_of(en);
            let mut o = rm_pressure_membrane {
                hoop: 0.0,
                axial: 0.0,
                radial: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_thin_wall_membrane_stresses(
                    *x0,
                    *x1,
                    *x2,
                    cs,
                    ce,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = cylinder::thin_wall_membrane_stresses(*x0, *x1, *x2, rs, re)
                .map(|s| vec![s.hoop, s.axial, s.radial]);
            (
                ["hoop", "axial", "radial"].to_vec(),
                (st, vec![o.hoop, o.axial, o.radial], r),
            )
        }
        "thin_wall_required_thickness" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let (cs, rs) = shape_of(opt);
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_thin_wall_required_thickness(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    cs,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = cylinder::thin_wall_required_thickness(*x0, *x1, *x2, *x3, rs).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_1(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "lame_radial_stress" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_lame_radial_stress(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = cylinder::lame_radial_stress(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "lame_hoop_stress" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_lame_hoop_stress(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = cylinder::lame_hoop_stress(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_2(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "thick_cylinder_axial_stress" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let (cs, rs) = ends_of(opt);
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_thick_cylinder_axial_stress(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    cs,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r =
                cylinder::thick_cylinder_axial_stress(*x0, *x1, *x2, *x3, *x4, rs).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "lame_radial_displacement" => {
            let [x0, x1, x2, x3, x4, x5, x6, ..] = x else {
                return Err("missing input".into());
            };
            let (cs, rs) = ends_of(opt);
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_lame_radial_displacement(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    *x5,
                    *x6,
                    cs,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = cylinder::lame_radial_displacement(*x0, *x1, *x2, *x3, *x4, *x5, *x6, rs)
                .map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_3(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "thick_cylinder_bore_check" => {
            let [x0, x1, x2, x3, x4, x5, ..] = x else {
                return Err("missing input".into());
            };
            let (cs, rs) = ends_of(opt);
            let mut o = rm_pressure_bore_check {
                radial: 0.0,
                hoop: 0.0,
                axial: 0.0,
                von_mises: 0.0,
                tresca: 0.0,
                safety_factor: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_thick_cylinder_bore_check(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    *x5,
                    cs,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r =
                cylinder::thick_cylinder_bore_check(*x0, *x1, *x2, *x3, *x4, *x5, rs).map(|s| {
                    vec![
                        s.radial,
                        s.hoop,
                        s.axial,
                        s.von_mises,
                        s.tresca,
                        s.safety_factor,
                    ]
                });
            (
                [
                    "radial",
                    "hoop",
                    "axial",
                    "von_mises",
                    "tresca",
                    "safety_factor",
                ]
                .to_vec(),
                (
                    st,
                    vec![
                        o.radial,
                        o.hoop,
                        o.axial,
                        o.von_mises,
                        o.tresca,
                        o.safety_factor,
                    ],
                    r,
                ),
            )
        }
        "thick_sphere_stresses" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_thick_sphere {
                radial: 0.0,
                hoop: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_thick_sphere_stresses(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = cylinder::thick_sphere_stresses(*x0, *x1, *x2, *x3, *x4)
                .map(|s| vec![s.radial, s.hoop]);
            (["radial", "hoop"].to_vec(), (st, vec![o.radial, o.hoop], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_4(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "compound_cylinder_interface_pressure" => {
            let [x0, x1, x2, x3, x4, x5, x6, x7, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_compound_cylinder_interface_pressure(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    *x5,
                    *x6,
                    *x7,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = cylinder::compound_cylinder_interface_pressure(
                *x0, *x1, *x2, *x3, *x4, *x5, *x6, *x7,
            )
            .map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "compound_cylinder_stresses" => {
            let [x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_compound_stresses {
                radial: 0.0,
                hoop: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_compound_cylinder_stresses(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    *x5,
                    *x6,
                    *x7,
                    *x8,
                    *x9,
                    *x10,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = cylinder::compound_cylinder_stresses(
                *x0, *x1, *x2, *x3, *x4, *x5, *x6, *x7, *x8, *x9, *x10,
            )
            .map(|s| vec![s.radial, s.hoop]);
            (["radial", "hoop"].to_vec(), (st, vec![o.radial, o.hoop], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_5(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "cylinder_thickness_hoop" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_cylinder_thickness_hoop(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = thickness::cylinder_thickness_hoop(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "cylinder_pressure_hoop" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_cylinder_pressure_hoop(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = thickness::cylinder_pressure_hoop(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_6(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "cylinder_thickness_axial" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_cylinder_thickness_axial(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = thickness::cylinder_thickness_axial(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "cylinder_pressure_axial" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_cylinder_pressure_axial(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = thickness::cylinder_pressure_axial(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_7(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "sphere_thickness" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st =
                unsafe { rm_pressure_sphere_thickness(*x0, *x1, *x2, *x3, &raw mut o, null_mut()) };
            let r = thickness::sphere_thickness(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "sphere_pressure" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st =
                unsafe { rm_pressure_sphere_pressure(*x0, *x1, *x2, *x3, &raw mut o, null_mut()) };
            let r = thickness::sphere_pressure(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_8(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "ellipsoidal_head_stresses" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_head_stresses {
                crown: 0.0,
                equator_meridian: 0.0,
                equator_hoop: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_ellipsoidal_head_stresses(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = thickness::ellipsoidal_head_stresses(*x0, *x1, *x2, *x3)
                .map(|s| vec![s.crown, s.equator_meridian, s.equator_hoop]);
            (
                ["crown", "equator_meridian", "equator_hoop"].to_vec(),
                (st, vec![o.crown, o.equator_meridian, o.equator_hoop], r),
            )
        }
        "ellipsoidal_head_thickness" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_ellipsoidal_head_thickness(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = thickness::ellipsoidal_head_thickness(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_9(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "ellipsoidal_head_pressure" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_ellipsoidal_head_pressure(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = thickness::ellipsoidal_head_pressure(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "conical_shell_stresses" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_cone_stresses {
                hoop: 0.0,
                meridian: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_conical_shell_stresses(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = thickness::conical_shell_stresses(*x0, *x1, *x2, *x3)
                .map(|s| vec![s.hoop, s.meridian]);
            (
                ["hoop", "meridian"].to_vec(),
                (st, vec![o.hoop, o.meridian], r),
            )
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_10(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "conical_shell_thickness" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_conical_shell_thickness(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = thickness::conical_shell_thickness(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "conical_shell_pressure" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_conical_shell_pressure(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = thickness::conical_shell_pressure(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_11(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "flat_circular_cover_thickness" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let (cs, rs) = edge_of(opt);
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_flat_circular_cover_thickness(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    cs,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = thickness::flat_circular_cover_thickness(*x0, *x1, *x2, *x3, *x4, rs)
                .map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "flat_circular_cover_pressure" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let (cs, rs) = edge_of(opt);
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_flat_circular_cover_pressure(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    cs,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = thickness::flat_circular_cover_pressure(*x0, *x1, *x2, *x3, *x4, rs)
                .map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_12(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let _ = (ends_of, shape_of, edge_of);
    Ok(match function {
        "opening_area_balance" => {
            let [x0, x1, x2, x3, x4, x5, x6, x7, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_opening_balance {
                removed: 0.0,
                shell: 0.0,
                nozzle: 0.0,
                extra: 0.0,
                spare: 0.0,
                difference: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_opening_area_balance(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    *x5,
                    *x6,
                    *x7,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = thickness::opening_area_balance(*x0, *x1, *x2, *x3, *x4, *x5, *x6, *x7)
                .map(|s| vec![s.removed, s.shell, s.nozzle, s.extra, s.spare, s.difference]);
            (
                ["removed", "shell", "nozzle", "extra", "spare", "difference"].to_vec(),
                (
                    st,
                    vec![o.removed, o.shell, o.nozzle, o.extra, o.spare, o.difference],
                    r,
                ),
            )
        }
        "flange_bolt_loads" => {
            let [x0, x1, x2, x3, x4, x5, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_bolt_loads {
                operating: 0.0,
                seating: 0.0,
                governing: 0.0,
                bolt_area: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_flange_bolt_loads(*x0, *x1, *x2, *x3, *x4, *x5, &raw mut o, null_mut())
            };
            let r = thickness::flange_bolt_loads(*x0, *x1, *x2, *x3, *x4, *x5)
                .map(|s| vec![s.operating, s.seating, s.governing, s.bolt_area]);
            (
                ["operating", "seating", "governing", "bolt_area"].to_vec(),
                (
                    st,
                    vec![o.operating, o.seating, o.governing, o.bolt_area],
                    r,
                ),
            )
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

const FILES: [&str; 2] = ["tests/data/cylinder.tsv", "tests/data/thickness.tsv"];

/// Rows of the reference files: function, option, inputs, then (output name, value) pairs.
fn rows(path: &str) -> TestResult<Vec<Row>> {
    let text = std::fs::read_to_string(format!("{}/../{path}", env!("CARGO_MANIFEST_DIR")))?;
    let mut cases: Vec<Case> = vec![];
    for line in text.lines().skip(1) {
        let columns: Vec<&str> = line.split('\t').collect();
        let [function, case, option, inputs, output, value, ..] = columns.as_slice() else {
            return Err("short fixture row".into());
        };
        let _ = case;
        let x: Vec<f64> = inputs
            .split(';')
            .map(str::parse)
            .collect::<Result<_, _>>()?;
        let key = format!("{}|{}|{}", function, case, option);
        let row = (output.to_string(), value.parse()?);
        if let Some(last) = cases.last_mut() {
            if last.0 == key {
                last.4.push(row);
                continue;
            }
        }
        cases.push((key, function.to_string(), option.to_string(), x, vec![row]));
    }
    Ok(cases.into_iter().map(|c| (c.1, c.2, c.3, c.4)).collect())
}

#[test]
fn the_exports_replay_the_reference_files_with_the_bits_of_the_rust_call() {
    let mut seen = std::collections::BTreeSet::new();
    for path in FILES {
        let all = rows(path).unwrap();
        assert!(all.len() > 40, "{path}");
        for (function, opt, x, refs) in all {
            let (names, (st, got, want)) = call(&function, &opt, &x).unwrap();
            assert_eq!(st, 0, "{function} {opt}");
            let want = want.unwrap();
            for (g, w) in got.iter().zip(&want) {
                assert_eq!(g.to_bits(), w.to_bits(), "{function} {opt}");
            }
            for (name, value) in refs {
                let k = if names.len() == 1 {
                    0
                } else {
                    names.iter().position(|n| *n == name).unwrap()
                };
                let floor = if value.abs() < 1e-30 { 1e-6 } else { 0.0 };
                assert!(
                    (got[k] - value).abs() <= 1e-9 * value.abs() + floor,
                    "{function} {name}: {} vs {value}",
                    got[k]
                );
            }
            seen.insert(function);
        }
    }
    assert_eq!(seen.len(), 26);
}

#[test]
fn each_function_gives_the_status_of_the_rust_error_and_leaves_the_output() {
    for path in FILES {
        let mut done = std::collections::BTreeSet::new();
        for (function, opt, x, _) in rows(path).unwrap() {
            if !done.insert(function.clone()) {
                continue;
            }
            for bad in [f64::NAN, -1e300] {
                let mut y = x.clone();
                y[0] = bad;
                let (_, (st, got, want)) = call(&function, &opt, &y).unwrap();
                match want {
                    Err(e) => {
                        assert_eq!(st, code(&e), "{function}");
                        assert!(
                            got.iter().all(|v| v.to_bits() == 0),
                            "{function} output changed"
                        );
                    }
                    Ok(w) => {
                        assert_eq!(st, 0, "{function}");
                        assert_eq!(got.len(), w.len());
                    }
                }
            }
            let mut y = x.clone();
            y[0] = f64::NAN;
            assert_ne!(
                call(&function, &opt, &y).unwrap().1.0,
                0,
                "{function} accepts NaN"
            );
        }
    }
}

#[test]
fn an_unnamed_enum_value_and_a_null_output_are_errors() {
    let mut d = core::mem::MaybeUninit::<rm_pressure_detail>::zeroed();
    let mut o = 0.0;
    // SAFETY: `o` and `d` are writable.
    
        let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_thin_wall_required_thickness(
            1e6,
            0.5,
            100e6,
            1.0,
            7,
            &raw mut o,
            d.as_mut_ptr(),
        ) };
        assert_eq!(st, RM_PRESSURE_ERR_OUT_OF_RANGE);
        assert_eq!({
            // SAFETY: the preceding call initialized the detail on this error path.
            unsafe { d.assume_init() }
        }.argument[..5], *b"shape");
        let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_thick_cylinder_axial_stress(
            1e6,
            0.0,
            0.5,
            1.0,
            0.3,
            -1,
            &raw mut o,
            null_mut(),
        ) };
        assert_eq!(st, RM_PRESSURE_ERR_OUT_OF_RANGE);
        let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_flat_circular_cover_thickness(
            1e6,
            0.3,
            100e6,
            1.0,
            0.3,
            2,
            &raw mut o,
            null_mut(),
        ) };
        assert_eq!(st, RM_PRESSURE_ERR_OUT_OF_RANGE);
        let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_lame_hoop_stress(1e6, 0.0, 0.5, 1.0, 0.7, null_mut(), d.as_mut_ptr()) };
        assert_eq!(st, RM_PRESSURE_ERR_NULL_POINTER);
    
    assert_eq!(o.to_bits(), 0);
}
