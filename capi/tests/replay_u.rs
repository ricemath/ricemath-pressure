//! The `_u` and `_propagate` exports of `capi/src/calls_u.rs`. They must give the bits of the Rust
//! call for the inputs of the reference files tests/data/*.tsv, with and without a correlation
//! matrix, and the same status for an error. A test compares the table of the exports with the
//! public functions of the crate.

type TestResult<T> = Result<T, Box<dyn core::error::Error>>;

use core::ptr::null;
use ricemath_pressure::cylinder::{self, EndCondition, Shape};
use ricemath_pressure::external;
use ricemath_pressure::limit::{self, Criterion};
use ricemath_pressure::piping;
use ricemath_pressure::thickness::{self, CoverEdge};
use ricemath_pressure::uncertain::UncertainError;
use ricemath_pressure_capi::calls::*;
use ricemath_pressure_capi::*;
use ricemath_pressure_capi::{calls_other, calls_u};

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

fn crit_of(s: &str) -> (i32, Criterion) {
    if s == "mises" {
        (
            calls_other::RM_PRESSURE_CRITERION_VON_MISES_CLOSED_ENDS,
            Criterion::VonMisesClosedEnds,
        )
    } else {
        (calls_other::RM_PRESSURE_CRITERION_TRESCA, Criterion::Tresca)
    }
}

fn code(e: &UncertainError) -> i32 {
    match e {
        UncertainError::BadStdDev { .. } => RM_PRESSURE_ERR_BAD_STD_DEV,
        UncertainError::BadCorrelation { .. } => RM_PRESSURE_ERR_BAD_CORRELATION,
        UncertainError::Unavailable(_) => RM_PRESSURE_ERR_UNAVAILABLE,
        UncertainError::Plain(ricemath_pressure::Error::OutOfRange { .. }) => {
            RM_PRESSURE_ERR_OUT_OF_RANGE
        }
        UncertainError::Plain(ricemath_pressure::Error::NotFinite { .. }) => {
            RM_PRESSURE_ERR_NOT_FINITE
        }
        _ => RM_PRESSURE_ERR_BAD_SETTING,
    }
}

fn blank_detail() -> rm_pressure_detail {
    rm_pressure_detail {
        kind: -1,
        argument: [0; 48],
        reason: [0; 64],
        line: 0,
        start: 0,
        end: 0,
    }
}

fn blank_u() -> rm_pressure_uncertain {
    uncertain_parts(f64::from_bits(1), f64::from_bits(2), None)
}

fn blank_field() -> calls_u::rm_pressure_field {
    calls_u::rm_pressure_field {
        status: -1,
        value: f64::from_bits(1),
        std_dev: f64::from_bits(2),
        warning_kind: 0,
        warning_input: [0; 48],
    }
}

fn text(b: &[u8]) -> String {
    let n = b.iter().position(|&c| c == 0).unwrap_or(b.len());
    String::from_utf8_lossy(b.get(..n).unwrap_or(b)).into_owned()
}

fn kind_of(w: Option<ricemath_pressure::uncertain::Warning>) -> (i32, String) {
    use ricemath_pressure::uncertain::WarningKind;
    match w {
        None => (RM_PRESSURE_WARN_NONE, String::new()),
        Some(w) => (
            if w.kind == WarningKind::NearLimit {
                RM_PRESSURE_WARN_NEAR_LIMIT
            } else {
                RM_PRESSURE_WARN_OUTSIDE_CALIBRATION
            },
            w.input.to_string(),
        ),
    }
}

/// Compares the C `_propagate` export with the Rust one, bit for bit.
fn check_single<const N: usize>(
    function: &str,
    status: i32,
    output: &rm_pressure_uncertain,
    gradient: &[f64],
    detail: &rm_pressure_detail,
    want: Result<ricemath_pressure::uncertain::Propagated<f64, N>, UncertainError>,
) {
    match want {
        Ok(p) => {
            assert_eq!(status, 0, "{function}");
            assert_eq!(
                output.value.to_bits(),
                p.output.value.to_bits(),
                "{function} value"
            );
            assert_eq!(
                output.std_dev.to_bits(),
                p.output.std_dev.to_bits(),
                "{function} std_dev"
            );
            assert_eq!(gradient.len(), p.gradient.len());
            for (got, expected) in gradient.iter().zip(p.gradient) {
                assert_eq!(got.to_bits(), expected.to_bits(), "{function} gradient");
            }
            let (kind, name) = kind_of(p.output.warning);
            assert_eq!(
                (output.warning_kind, text(&output.warning_input)),
                (kind, name)
            );
        }
        Err(e) => {
            assert_eq!(status, code(&e), "{function}");
            assert_eq!(output.value.to_bits(), 1, "output unchanged after an error");
            assert_eq!(detail.kind, status);
        }
    }
}

fn check_fields<const N: usize, const K: usize>(
    function: &str,
    names: &[&str],
    output: &[calls_u::rm_pressure_field],
    gradient: &[f64],
    detail: &rm_pressure_detail,
    want: &[ricemath_pressure::uncertain::Field<f64>],
    derivatives: &[[f64; N]; K],
) {
    assert_eq!(output.len(), want.len());
    assert_eq!(names.len(), want.len());
    let mut first = None;
    for ((got, expected), name) in output.iter().zip(want).zip(names) {
        match expected {
            Ok(u) => {
                assert_eq!(got.status, 0);
                assert_eq!(got.value.to_bits(), u.value.to_bits(), "{function} {name}");
                assert_eq!(
                    got.std_dev.to_bits(),
                    u.std_dev.to_bits(),
                    "{function} {name}"
                );
                let (kind, input) = kind_of(u.warning);
                assert_eq!((got.warning_kind, text(&got.warning_input)), (kind, input));
            }
            Err(unavailable) => {
                assert_eq!(got.status, RM_PRESSURE_ERR_UNAVAILABLE);
                first.get_or_insert((*name, unavailable.reason));
            }
        }
    }
    assert_eq!(gradient.len(), N * K);
    for (got, expected) in gradient.iter().zip(derivatives.iter().flatten()) {
        assert_eq!(got.to_bits(), expected.to_bits(), "{function} gradient");
    }
    if let Some((name, reason)) = first {
        assert_eq!(detail.kind, RM_PRESSURE_ERR_UNAVAILABLE);
        assert_eq!(
            (text(&detail.argument), text(&detail.reason)),
            (name.to_string(), reason.to_string())
        );
    }
}

macro_rules! corr {
    ($n:literal) => {{
        let mut m = [[0.0; $n]; $n];
        for (i, row) in m.iter_mut().enumerate() {
            for (j, c) in row.iter_mut().enumerate() {
                *c = if i == j {
                    1.0
                } else {
                    0.25 / (1.0 + f64::from(u32::try_from(i.abs_diff(j))?))
                };
            }
        }
        m
    }};
}
macro_rules! single {
        ($function:ident, $opt:ident, $x:ident, $sd:ident, $with_corr:ident, $m:ident, $rp:path, $n:literal, [$(($cx:expr, $rx:expr)),*]) => {{
            let v: [f64; $n] = $x.get(..$n).ok_or("short input")?.try_into()?;
            let s: [f64; $n] = $sd.get(..$n).ok_or("short deviation")?.try_into()?;
            let c = corr!($n);
            let cp = if $with_corr { c.as_ptr().cast::<f64>() } else { null() };
            let mut o = blank_u();
            let mut g = [0.0; $n];
            let mut d = blank_detail();
            // SAFETY: all pointers point to live values of the sizes the export reads and writes.
            let st = unsafe {
                calls_u::$m::propagate(v.as_ptr(), s.as_ptr(), cp, $($cx,)* &raw mut o, g.as_mut_ptr(), &raw mut d)
            };
            check_single($function, st, &o, &g, &d,
                $rp(&v, &s, if $with_corr { Some(&c) } else { None }, $($rx),*));

        }};
    }
macro_rules! multi {
        ($function:ident, $opt:ident, $x:ident, $sd:ident, $with_corr:ident, $m:ident, $rp:path, $n:literal, [$(($cx:expr, $rx:expr)),*], [$($f:ident),+]) => {{
            let v: [f64; $n] = $x.get(..$n).ok_or("short input")?.try_into()?;
            let s: [f64; $n] = $sd.get(..$n).ok_or("short deviation")?.try_into()?;
            let c = corr!($n);
            let cp = if $with_corr { c.as_ptr().cast::<f64>() } else { null() };
            let names = [$(stringify!($f)),+];
            let mut o = [blank_field(); [$(stringify!($f)),+].len()];
            let mut g = [0.0; [$(stringify!($f)),+].len() * $n];
            let mut d = blank_detail();
            // SAFETY: all pointers point to live values of the sizes the export reads and writes.
            let st = unsafe {
                calls_u::$m::propagate(v.as_ptr(), s.as_ptr(), cp, $($cx,)* o.as_mut_ptr(), g.as_mut_ptr(), &raw mut d)
            };
            let want = $rp(&v, &s, if $with_corr { Some(&c) } else { None }, $($rx),*);
            match want {
                Ok(p) => {
                    assert_eq!(st, 0, "{} {}", $function, $opt);
                    check_fields($function, &names, &o, &g, &d, &[$(p.outputs.$f),+], &p.gradient);
                }
                Err(e) => {
                    assert_eq!(st, code(&e), "{} {}", $function, $opt);
                    assert_eq!(o.first().ok_or("missing output")?.status, -1, "outputs unchanged after an error");
                }
            }

        }};
    }

fn replay(function: &str, opt: &str, x: &[f64], sd: &[f64], with_corr: bool) -> TestResult<()> {
    match function {
        "lame_radial_stress"
        | "lame_hoop_stress"
        | "thick_cylinder_axial_stress"
        | "lame_radial_displacement"
        | "thin_wall_required_thickness"
        | "compound_cylinder_interface_pressure"
        | "thin_wall_membrane_stresses" => replay_group_0(function, opt, x, sd, with_corr),
        "thick_sphere_stresses"
        | "thick_cylinder_bore_check"
        | "compound_cylinder_stresses"
        | "cylinder_thickness_hoop"
        | "cylinder_thickness_axial"
        | "sphere_thickness"
        | "cylinder_pressure_hoop" => replay_group_1(function, opt, x, sd, with_corr),
        "cylinder_pressure_axial"
        | "sphere_pressure"
        | "ellipsoidal_head_thickness"
        | "ellipsoidal_head_pressure"
        | "conical_shell_thickness"
        | "conical_shell_pressure"
        | "flat_circular_cover_thickness" => replay_group_2(function, opt, x, sd, with_corr),
        "flat_circular_cover_pressure"
        | "ellipsoidal_head_stresses"
        | "conical_shell_stresses"
        | "opening_area_balance"
        | "flange_bolt_loads"
        | "external_collapse_long"
        | "external_collapse_finite" => replay_group_3(function, opt, x, sd, with_corr),
        "external_strain_factor"
        | "autofrettage_pressure"
        | "full_yield_pressure"
        | "autofrettage_residual_stresses"
        | "thick_cylinder_thermal_stress"
        | "pipe_pressure_thickness"
        | "pipe_pressure_thickness_simple" => replay_group_4(function, opt, x, sd, with_corr),
        "pipe_pressure_from_thickness"
        | "pipe_thickness_with_allowances"
        | "pipe_order_thickness"
        | "pipe_bending_stress"
        | "pipe_torsion_stress"
        | "pipe_displacement_stress"
        | "pipe_sustained_stress" => replay_group_5(function, opt, x, sd, with_corr),
        "saddle_longitudinal_stress"
        | "saddle_shear_stress"
        | "pipe_sustained_check"
        | "saddle_bending_moments" => replay_group_6(function, opt, x, sd, with_corr),
        other => return Err(format!("no replay for {other}").into()),
    }
}

fn replay_group_0(
    function: &str,
    opt: &str,
    x: &[f64],
    sd: &[f64],
    with_corr: bool,
) -> TestResult<()> {
    match function {
        "lame_radial_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            lame_radial_stress,
            cylinder::lame_radial_stress_propagate,
            5,
            []
        ),
        "lame_hoop_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            lame_hoop_stress,
            cylinder::lame_hoop_stress_propagate,
            5,
            []
        ),
        "thick_cylinder_axial_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            thick_cylinder_axial_stress,
            cylinder::thick_cylinder_axial_stress_propagate,
            5,
            [(ends_of(opt).0, ends_of(opt).1)]
        ),
        "lame_radial_displacement" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            lame_radial_displacement,
            cylinder::lame_radial_displacement_propagate,
            7,
            [(ends_of(opt).0, ends_of(opt).1)]
        ),
        "thin_wall_required_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            thin_wall_required_thickness,
            cylinder::thin_wall_required_thickness_propagate,
            4,
            [(shape_of(opt).0, shape_of(opt).1)]
        ),
        "compound_cylinder_interface_pressure" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            compound_cylinder_interface_pressure,
            cylinder::compound_cylinder_interface_pressure_propagate,
            8,
            []
        ),
        "thin_wall_membrane_stresses" => {
            let (sh, en) = opt.split_once(':').ok_or("missing shape and ends")?;
            multi!(
                function,
                opt,
                x,
                sd,
                with_corr,
                thin_wall_membrane_stresses,
                cylinder::thin_wall_membrane_stresses_propagate,
                3,
                [
                    (shape_of(sh).0, shape_of(sh).1),
                    (ends_of(en).0, ends_of(en).1)
                ],
                [hoop, axial, radial]
            );
        }
        other => return Err(format!("no replay for {other}").into()),
    }
    Ok(())
}

fn replay_group_1(
    function: &str,
    opt: &str,
    x: &[f64],
    sd: &[f64],
    with_corr: bool,
) -> TestResult<()> {
    match function {
        "thick_sphere_stresses" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            thick_sphere_stresses,
            cylinder::thick_sphere_stresses_propagate,
            5,
            [],
            [radial, hoop]
        ),
        "thick_cylinder_bore_check" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            thick_cylinder_bore_check,
            cylinder::thick_cylinder_bore_check_propagate,
            6,
            [(ends_of(opt).0, ends_of(opt).1)],
            [radial, hoop, axial, von_mises, tresca, safety_factor]
        ),
        "compound_cylinder_stresses" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            compound_cylinder_stresses,
            cylinder::compound_cylinder_stresses_propagate,
            11,
            [],
            [radial, hoop]
        ),
        "cylinder_thickness_hoop" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            cylinder_thickness_hoop,
            thickness::cylinder_thickness_hoop_propagate,
            4,
            []
        ),
        "cylinder_thickness_axial" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            cylinder_thickness_axial,
            thickness::cylinder_thickness_axial_propagate,
            4,
            []
        ),
        "sphere_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            sphere_thickness,
            thickness::sphere_thickness_propagate,
            4,
            []
        ),
        "cylinder_pressure_hoop" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            cylinder_pressure_hoop,
            thickness::cylinder_pressure_hoop_propagate,
            4,
            []
        ),
        other => return Err(format!("no replay for {other}").into()),
    }
    Ok(())
}

fn replay_group_2(
    function: &str,
    opt: &str,
    x: &[f64],
    sd: &[f64],
    with_corr: bool,
) -> TestResult<()> {
    match function {
        "cylinder_pressure_axial" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            cylinder_pressure_axial,
            thickness::cylinder_pressure_axial_propagate,
            4,
            []
        ),
        "sphere_pressure" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            sphere_pressure,
            thickness::sphere_pressure_propagate,
            4,
            []
        ),
        "ellipsoidal_head_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            ellipsoidal_head_thickness,
            thickness::ellipsoidal_head_thickness_propagate,
            5,
            []
        ),
        "ellipsoidal_head_pressure" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            ellipsoidal_head_pressure,
            thickness::ellipsoidal_head_pressure_propagate,
            5,
            []
        ),
        "conical_shell_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            conical_shell_thickness,
            thickness::conical_shell_thickness_propagate,
            5,
            []
        ),
        "conical_shell_pressure" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            conical_shell_pressure,
            thickness::conical_shell_pressure_propagate,
            5,
            []
        ),
        "flat_circular_cover_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            flat_circular_cover_thickness,
            thickness::flat_circular_cover_thickness_propagate,
            5,
            [(edge_of(opt).0, edge_of(opt).1)]
        ),
        other => return Err(format!("no replay for {other}").into()),
    }
    Ok(())
}

fn replay_group_3(
    function: &str,
    opt: &str,
    x: &[f64],
    sd: &[f64],
    with_corr: bool,
) -> TestResult<()> {
    match function {
        "flat_circular_cover_pressure" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            flat_circular_cover_pressure,
            thickness::flat_circular_cover_pressure_propagate,
            5,
            [(edge_of(opt).0, edge_of(opt).1)]
        ),
        "ellipsoidal_head_stresses" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            ellipsoidal_head_stresses,
            thickness::ellipsoidal_head_stresses_propagate,
            4,
            [],
            [crown, equator_meridian, equator_hoop]
        ),
        "conical_shell_stresses" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            conical_shell_stresses,
            thickness::conical_shell_stresses_propagate,
            4,
            [],
            [hoop, meridian]
        ),
        "opening_area_balance" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            opening_area_balance,
            thickness::opening_area_balance_propagate,
            8,
            [],
            [removed, shell, nozzle, extra, spare, difference]
        ),
        "flange_bolt_loads" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            flange_bolt_loads,
            thickness::flange_bolt_loads_propagate,
            6,
            [],
            [operating, seating, governing, bolt_area]
        ),
        "external_collapse_long" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            external_collapse_long,
            external::external_collapse_long_propagate,
            4,
            []
        ),
        "external_collapse_finite" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            external_collapse_finite,
            external::external_collapse_finite_propagate,
            5,
            []
        ),
        other => return Err(format!("no replay for {other}").into()),
    }
    Ok(())
}

fn replay_group_4(
    function: &str,
    opt: &str,
    x: &[f64],
    sd: &[f64],
    with_corr: bool,
) -> TestResult<()> {
    match function {
        "external_strain_factor" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            external_strain_factor,
            external::external_strain_factor_propagate,
            4,
            []
        ),
        "autofrettage_pressure" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            autofrettage_pressure,
            limit::autofrettage_pressure_propagate,
            4,
            [(crit_of(opt).0, crit_of(opt).1)]
        ),
        "full_yield_pressure" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            full_yield_pressure,
            limit::full_yield_pressure_propagate,
            3,
            [(crit_of(opt).0, crit_of(opt).1)]
        ),
        "autofrettage_residual_stresses" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            autofrettage_residual_stresses,
            limit::autofrettage_residual_stresses_propagate,
            5,
            [(crit_of(opt).0, crit_of(opt).1)],
            [radial, hoop]
        ),
        "thick_cylinder_thermal_stress" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            thick_cylinder_thermal_stress,
            limit::thick_cylinder_thermal_stress_propagate,
            7,
            [],
            [radial, hoop, axial]
        ),
        "pipe_pressure_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_pressure_thickness,
            piping::pipe_pressure_thickness_propagate,
            3,
            []
        ),
        "pipe_pressure_thickness_simple" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_pressure_thickness_simple,
            piping::pipe_pressure_thickness_simple_propagate,
            3,
            []
        ),
        other => return Err(format!("no replay for {other}").into()),
    }
    Ok(())
}

fn replay_group_5(
    function: &str,
    opt: &str,
    x: &[f64],
    sd: &[f64],
    with_corr: bool,
) -> TestResult<()> {
    match function {
        "pipe_pressure_from_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_pressure_from_thickness,
            piping::pipe_pressure_from_thickness_propagate,
            3,
            []
        ),
        "pipe_thickness_with_allowances" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_thickness_with_allowances,
            piping::pipe_thickness_with_allowances_propagate,
            2,
            []
        ),
        "pipe_order_thickness" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_order_thickness,
            piping::pipe_order_thickness_propagate,
            2,
            []
        ),
        "pipe_bending_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_bending_stress,
            piping::pipe_bending_stress_propagate,
            5,
            []
        ),
        "pipe_torsion_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_torsion_stress,
            piping::pipe_torsion_stress_propagate,
            2,
            []
        ),
        "pipe_displacement_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_displacement_stress,
            piping::pipe_displacement_stress_propagate,
            3,
            []
        ),
        "pipe_sustained_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_sustained_stress,
            piping::pipe_sustained_stress_propagate,
            11,
            []
        ),
        other => return Err(format!("no replay for {other}").into()),
    }
    Ok(())
}

fn replay_group_6(
    function: &str,
    opt: &str,
    x: &[f64],
    sd: &[f64],
    with_corr: bool,
) -> TestResult<()> {
    match function {
        "saddle_longitudinal_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            saddle_longitudinal_stress,
            piping::saddle_longitudinal_stress_propagate,
            4,
            []
        ),
        "saddle_shear_stress" => single!(
            function,
            opt,
            x,
            sd,
            with_corr,
            saddle_shear_stress,
            piping::saddle_shear_stress_propagate,
            3,
            []
        ),
        "pipe_sustained_check" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            pipe_sustained_check,
            piping::pipe_sustained_check_propagate,
            2,
            [],
            [ratio, margin]
        ),
        "saddle_bending_moments" => multi!(
            function,
            opt,
            x,
            sd,
            with_corr,
            saddle_bending_moments,
            piping::saddle_bending_moments_propagate,
            5,
            [],
            [midspan, saddle]
        ),
        other => return Err(format!("no replay for {other}").into()),
    }
    Ok(())
}

fn reference_rows() -> TestResult<Vec<(String, String, Vec<f64>)>> {
    let mut seen = std::collections::BTreeSet::new();
    let mut rows = vec![];
    for f in ["cylinder", "external", "piping", "thickness"] {
        let path = format!("{}/../tests/data/{f}.tsv", env!("CARGO_MANIFEST_DIR"));
        for line in std::fs::read_to_string(path)?.lines().skip(1) {
            let columns: Vec<&str> = line.split('\t').collect();
            let [function, case, option, inputs, ..] = columns.as_slice() else {
                return Err("short fixture row".into());
            };
            let x: Vec<f64> = inputs
                .split(';')
                .map(str::parse)
                .collect::<Result<_, _>>()?;
            if seen.insert(format!("{function}|{case}|{option}|{inputs}")) {
                rows.push((function.to_string(), option.to_string(), x));
            }
        }
    }
    Ok(rows)
}

#[test]
fn the_exports_replay_the_reference_files_with_the_bits_of_the_rust_call() {
    let rows = reference_rows().unwrap();
    let mut functions = std::collections::BTreeSet::new();
    for (function, opt, x) in &rows {
        functions.insert(function.clone());
        let exact = vec![0.0; x.len()];
        let wide: Vec<f64> = x.iter().map(|v| v.abs() * 1e-3).collect();
        for sd in [&exact, &wide] {
            for with_corr in [false, true] {
                replay(function, opt, x, sd, with_corr).unwrap();
            }
        }
    }
    assert!(functions.len() >= 46, "{}", functions.len());
}

/// The names of the table rows of `calls_u.rs`.
fn table() -> TestResult<std::collections::BTreeSet<String>> {
    let src = std::fs::read_to_string(format!("{}/src/calls_u.rs", env!("CARGO_MANIFEST_DIR")))?;
    Ok(src
        .lines()
        .filter_map(|l| {
            let l = l
                .strip_prefix("single!(function, opt, x, sd, with_corr, ")
                .or_else(|| l.strip_prefix("multi!(function, opt, x, sd, with_corr, "))?;
            Some(l.split(',').next()?.to_string())
        })
        .collect())
}

#[test]
fn the_table_has_a_row_for_each_public_form_of_the_crate() {
    let mut found = std::collections::BTreeSet::new();
    let mut budgets = vec![];
    for m in [
        "cylinder",
        "thickness",
        "external",
        "limit",
        "piping",
        "uncertain",
        "exact",
        "settings",
        "config",
    ] {
        let src = std::fs::read_to_string(format!("{}/../src/{m}.rs", env!("CARGO_MANIFEST_DIR")))
            .unwrap();
        for l in src.lines().filter(|l| !l.trim_start().starts_with("//")) {
            for word in l.split(|c: char| !(c.is_alphanumeric() || c == '_')) {
                if let Some(n) = word.strip_suffix("_propagate").filter(|n| !n.is_empty()) {
                    found.insert(n.to_string());
                }
                if word.ends_with("_budget") && l.contains("fn ") {
                    budgets.push(word.to_string());
                }
            }
        }
    }
    assert!(
        budgets.is_empty(),
        "a `_budget` function needs a table row: {budgets:?}"
    );
    assert_eq!(table().unwrap(), found);
    let reference: std::collections::BTreeSet<String> =
        reference_rows().unwrap().into_iter().map(|r| r.0).collect();
    assert_eq!(table().unwrap(), reference, "each row has reference data");
}

fn m(value: f64, std_dev: f64) -> rm_pressure_measured {
    rm_pressure_measured { value, std_dev }
}

#[test]
fn a_u_call_with_exact_inputs_gives_the_value_of_the_plain_call() {
    let (mut plain, mut o, mut d) = (0.0, blank_u(), blank_detail());
    // SAFETY: all pointers point to live values.

    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe {
            calls_other::rm_pressure_pipe_pressure_thickness(
                5e6,
                0.2191,
                138e6,
                &raw mut plain,
                &raw mut d,
            )
        },
        0
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe {
            calls_u::pipe_pressure_thickness::u(
                m(5e6, 0.0),
                m(0.2191, 0.0),
                m(138e6, 0.0),
                &raw mut o,
                &raw mut d,
            )
        },
        0
    );

    assert_eq!(o.value.to_bits(), plain.to_bits());
    assert_eq!(o.std_dev, 0.0);
    // The `_u` form with a standard deviation has the bits of the Rust `_u` call.
    let want = piping::pipe_pressure_thickness_u(
        ricemath_pressure::Measured::new(5e6, 1e4).unwrap(),
        ricemath_pressure::Measured::new(0.2191, 1e-4).unwrap(),
        ricemath_pressure::Measured::new(138e6, 1e6).unwrap(),
    )
    .unwrap();
    // SAFETY: all pointers point to live values.
    let st = unsafe {
        calls_u::pipe_pressure_thickness::u(
            m(5e6, 1e4),
            m(0.2191, 1e-4),
            m(138e6, 1e6),
            &raw mut o,
            &raw mut d,
        )
    };
    assert_eq!(st, 0);
    assert_eq!(o.value.to_bits(), want.value.to_bits());
    assert_eq!(o.std_dev.to_bits(), want.std_dev.to_bits());
}

#[test]
fn a_warning_is_a_field_of_the_result_and_not_an_error() {
    let mut o = blank_u();
    let mut d = blank_detail();
    // p = 1 MPa +/- 1 MPa: two standard deviations leave the range of `p` (0 and above).
    // SAFETY: all pointers point to live values.
    let st = unsafe {
        calls_u::pipe_pressure_thickness::u(
            m(1e6, 1e6),
            m(0.2191, 0.0),
            m(138e6, 0.0),
            &raw mut o,
            &raw mut d,
        )
    };
    assert_eq!(st, 0);
    assert_eq!(o.warning_kind, RM_PRESSURE_WARN_NEAR_LIMIT);
    assert_eq!(text(&o.warning_input), "p");
    assert_eq!(d.kind, 0);
}

#[test]
fn an_output_that_is_not_available_has_its_own_status_and_a_reason_in_the_detail() {
    // No pressure: every stress is 0, so the von Mises stress has no derivative.
    let v = [0.0, 0.0, 0.05, 0.1, 0.3, 400e6];
    let s = [0.0, 0.0, 0.0, 0.0, 0.0, 1e6];
    let mut o = [blank_field(); 6];
    let mut g = [0.0; 36];
    let mut d = blank_detail();
    // SAFETY: all pointers point to live values.
    let st = unsafe {
        calls_u::thick_cylinder_bore_check::propagate(
            v.as_ptr(),
            s.as_ptr(),
            null(),
            RM_PRESSURE_ENDS_CLOSED,
            o.as_mut_ptr(),
            g.as_mut_ptr(),
            &raw mut d,
        )
    };
    assert_eq!(st, 0, "an unavailable output is not an error");
    let first = o
        .iter()
        .position(|f| f.status == RM_PRESSURE_ERR_UNAVAILABLE)
        .expect("one output is unavailable");
    assert_eq!(d.kind, RM_PRESSURE_ERR_UNAVAILABLE);
    assert_eq!(
        text(&d.argument),
        [
            "radial",
            "hoop",
            "axial",
            "von_mises",
            "tresca",
            "safety_factor"
        ][first]
    );
    assert_ne!(text(&d.reason), "");
}

#[test]
fn bad_inputs_give_their_status_and_leave_the_outputs() {
    let v = [5e6, 0.2191, 138e6];
    let mut o = blank_u();
    let mut g = [7.0; 3];
    let mut d = blank_detail();
    let bad = [-1.0, 0.0, 0.0];
    // SAFETY: all pointers point to live values.

    let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { calls_u::pipe_pressure_thickness::propagate(
            v.as_ptr(),
            bad.as_ptr(),
            null(),
            &raw mut o,
            g.as_mut_ptr(),
            &raw mut d,
        ) };
    assert_eq!(
        (st, d.kind),
        (RM_PRESSURE_ERR_BAD_STD_DEV, RM_PRESSURE_ERR_BAD_STD_DEV)
    );
    let sd = [1.0, 0.0, 0.0];
    let skew = [1.0, 0.5, 0.0, 0.1, 1.0, 0.0, 0.0, 0.0, 1.0];
    let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { calls_u::pipe_pressure_thickness::propagate(
            v.as_ptr(),
            sd.as_ptr(),
            skew.as_ptr(),
            &raw mut o,
            g.as_mut_ptr(),
            &raw mut d,
        ) };
    assert_eq!(st, RM_PRESSURE_ERR_BAD_CORRELATION);
    let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { calls_u::pipe_pressure_thickness::propagate(
            null(),
            sd.as_ptr(),
            null(),
            &raw mut o,
            g.as_mut_ptr(),
            &raw mut d,
        ) };
    assert_eq!(st, RM_PRESSURE_ERR_NULL_POINTER);
    let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { calls_u::pipe_pressure_thickness::propagate(
            v.as_ptr(),
            sd.as_ptr(),
            null(),
            null_mut_u(),
            g.as_mut_ptr(),
            &raw mut d,
        ) };
    assert_eq!(st, RM_PRESSURE_ERR_NULL_POINTER);
    let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { calls_u::lame_hoop_stress::u(
            m(1.0, 0.0),
            m(0.0, 0.0),
            m(0.05, 0.0),
            m(0.1, 0.0),
            m(0.07, 0.0),
            &raw mut o,
            &raw mut d,
        ) };
    assert_eq!(st, 0);
    let st = 
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { calls_u::thick_cylinder_axial_stress::u(
            m(1.0, 0.0),
            m(0.0, 0.0),
            m(0.05, 0.0),
            m(0.1, 0.0),
            m(0.3, 0.0),
            99,
            &raw mut o,
            &raw mut d,
        ) };
    assert_eq!(st, RM_PRESSURE_ERR_OUT_OF_RANGE);

    assert_eq!(g, [7.0; 3]);
}

fn null_mut_u() -> *mut rm_pressure_uncertain {
    core::ptr::null_mut()
}
