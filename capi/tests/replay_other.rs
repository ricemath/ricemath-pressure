//! Replays tests/data/external.tsv and tests/data/piping.tsv through the C exports of the modules
//! `external`, `limit` and `piping`. Each export must give the same bits as the Rust call, and the
//! same status for an invalid input. These modules use no setting, so there are no `_with` calls; a
//! changed criterion changes the result of the C call as it does in Rust.

type TestResult<T> = Result<T, Box<dyn std::error::Error>>;
type CallOutput = (Vec<&'static str>, Pair);
type Row = (String, String, Vec<f64>, Vec<(String, f64)>);
type Case = (String, String, String, Vec<f64>, Vec<(String, f64)>);

use core::ptr::null_mut;
use ricemath_pressure::Error;
use ricemath_pressure::external::{self, CollapseMode};
use ricemath_pressure::limit::{self, Criterion, LengthLimit};
use ricemath_pressure::piping;
use ricemath_pressure_capi::calls_other::*;
use ricemath_pressure_capi::*;

fn crit_of(s: &str) -> (i32, Criterion) {
    if s == "mises" {
        (
            RM_PRESSURE_CRITERION_VON_MISES_CLOSED_ENDS,
            Criterion::VonMisesClosedEnds,
        )
    } else {
        (RM_PRESSURE_CRITERION_TRESCA, Criterion::Tresca)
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
        "external_collapse_long" | "external_collapse_finite" => call_group_0(function, opt, x),
        "external_strain_factor" | "autofrettage_pressure" => call_group_1(function, opt, x),
        "full_yield_pressure" | "pipe_pressure_thickness" => call_group_2(function, opt, x),
        "pipe_pressure_thickness_simple" | "pipe_pressure_from_thickness" => {
            call_group_3(function, opt, x)
        }
        "pipe_thickness_with_allowances" | "pipe_order_thickness" => call_group_4(function, opt, x),
        "pipe_bending_stress" | "pipe_torsion_stress" => call_group_5(function, opt, x),
        "pipe_displacement_stress" | "pipe_sustained_stress" => call_group_6(function, opt, x),
        "saddle_longitudinal_stress" | "saddle_shear_stress" => call_group_7(function, opt, x),
        "autofrettage_residual_stresses" | "thick_cylinder_thermal_stress" => {
            call_group_8(function, opt, x)
        }
        "pipe_sustained_check" | "saddle_bending_moments" => call_group_9(function, opt, x),
        "external_collapse" | "largest_unsupported_length" => call_group_10(function, opt, x),
        other => Err(format!("unknown function {other}").into()),
    }
}

fn call_group_0(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "external_collapse_long" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_external_collapse_long(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = external::external_collapse_long(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "external_collapse_finite" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_external_collapse_finite(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = external::external_collapse_finite(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_1(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "external_strain_factor" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_external_strain_factor(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = external::external_strain_factor(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "autofrettage_pressure" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_autofrettage_pressure(*x0, *x1, *x2, *x3, cc, &raw mut o, null_mut())
            };
            let r = limit::autofrettage_pressure(*x0, *x1, *x2, *x3, rc).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_2(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "full_yield_pressure" => {
            let [x0, x1, x2, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_full_yield_pressure(*x0, *x1, *x2, cc, &raw mut o, null_mut())
            };
            let r = limit::full_yield_pressure(*x0, *x1, *x2, rc).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "pipe_pressure_thickness" => {
            let [x0, x1, x2, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_pipe_pressure_thickness(*x0, *x1, *x2, &raw mut o, null_mut())
            };
            let r = piping::pipe_pressure_thickness(*x0, *x1, *x2).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_3(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "pipe_pressure_thickness_simple" => {
            let [x0, x1, x2, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_pipe_pressure_thickness_simple(*x0, *x1, *x2, &raw mut o, null_mut())
            };
            let r = piping::pipe_pressure_thickness_simple(*x0, *x1, *x2).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "pipe_pressure_from_thickness" => {
            let [x0, x1, x2, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_pipe_pressure_from_thickness(*x0, *x1, *x2, &raw mut o, null_mut())
            };
            let r = piping::pipe_pressure_from_thickness(*x0, *x1, *x2).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_4(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "pipe_thickness_with_allowances" => {
            let [x0, x1, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_pipe_thickness_with_allowances(*x0, *x1, &raw mut o, null_mut())
            };
            let r = piping::pipe_thickness_with_allowances(*x0, *x1).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "pipe_order_thickness" => {
            let [x0, x1, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe { rm_pressure_pipe_order_thickness(*x0, *x1, &raw mut o, null_mut()) };
            let r = piping::pipe_order_thickness(*x0, *x1).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_5(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "pipe_bending_stress" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_pipe_bending_stress(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = piping::pipe_bending_stress(*x0, *x1, *x2, *x3, *x4).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "pipe_torsion_stress" => {
            let [x0, x1, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe { rm_pressure_pipe_torsion_stress(*x0, *x1, &raw mut o, null_mut()) };
            let r = piping::pipe_torsion_stress(*x0, *x1).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_6(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "pipe_displacement_stress" => {
            let [x0, x1, x2, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_pipe_displacement_stress(*x0, *x1, *x2, &raw mut o, null_mut())
            };
            let r = piping::pipe_displacement_stress(*x0, *x1, *x2).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "pipe_sustained_stress" => {
            let [x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_pipe_sustained_stress(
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
            let r = piping::pipe_sustained_stress(
                *x0, *x1, *x2, *x3, *x4, *x5, *x6, *x7, *x8, *x9, *x10,
            )
            .map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_7(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "saddle_longitudinal_stress" => {
            let [x0, x1, x2, x3, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_saddle_longitudinal_stress(*x0, *x1, *x2, *x3, &raw mut o, null_mut())
            };
            let r = piping::saddle_longitudinal_stress(*x0, *x1, *x2, *x3).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        "saddle_shear_stress" => {
            let [x0, x1, x2, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = 0.0;
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st =
                unsafe { rm_pressure_saddle_shear_stress(*x0, *x1, *x2, &raw mut o, null_mut()) };
            let r = piping::saddle_shear_stress(*x0, *x1, *x2).map(|s| vec![s]);
            (["value"].to_vec(), (st, vec![o], r))
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_8(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "autofrettage_residual_stresses" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_autofrettage_residual {
                radial: 0.0,
                hoop: 0.0,
                bore_reyields: 0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_autofrettage_residual_stresses(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    cc,
                    *x4,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = limit::autofrettage_residual_stresses(*x0, *x1, *x2, *x3, rc, *x4)
                .map(|s| vec![s.radial, s.hoop, f64::from(u8::from(s.bore_reyields))]);
            (
                ["radial", "hoop"].to_vec(),
                (st, vec![o.radial, o.hoop, f64::from(o.bore_reyields)], r),
            )
        }
        "thick_cylinder_thermal_stress" => {
            let [x0, x1, x2, x3, x4, x5, x6, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_thermal_stresses {
                radial: 0.0,
                hoop: 0.0,
                axial: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_thick_cylinder_thermal_stress(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    *x5,
                    *x6,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r = limit::thick_cylinder_thermal_stress(*x0, *x1, *x2, *x3, *x4, *x5, *x6)
                .map(|s| vec![s.radial, s.hoop, s.axial]);
            (
                ["radial", "hoop", "axial"].to_vec(),
                (st, vec![o.radial, o.hoop, o.axial], r),
            )
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_9(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "pipe_sustained_check" => {
            let [x0, x1, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_sustained_check {
                ratio: 0.0,
                margin: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe { rm_pressure_pipe_sustained_check(*x0, *x1, &raw mut o, null_mut()) };
            let r = piping::pipe_sustained_check(*x0, *x1).map(|s| vec![s.ratio, s.margin]);
            (
                ["ratio", "margin"].to_vec(),
                (st, vec![o.ratio, o.margin], r),
            )
        }
        "saddle_bending_moments" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_saddle_moments {
                midspan: 0.0,
                saddle: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_saddle_bending_moments(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = piping::saddle_bending_moments(*x0, *x1, *x2, *x3, *x4)
                .map(|s| vec![s.midspan, s.saddle]);
            (
                ["midspan", "saddle"].to_vec(),
                (st, vec![o.midspan, o.saddle], r),
            )
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

fn call_group_10(function: &str, opt: &str, x: &[f64]) -> TestResult<CallOutput> {
    let (cc, rc) = crit_of(opt);
    let _ = (cc, rc);
    Ok(match function {
        "external_collapse" => {
            let [x0, x1, x2, x3, x4, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_collapse_result {
                pressure: 0.0,
                governing: -1,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_external_collapse(*x0, *x1, *x2, *x3, *x4, &raw mut o, null_mut())
            };
            let r = external::external_collapse(*x0, *x1, *x2, *x3, *x4).map(|s| {
                vec![
                    s.pressure,
                    if s.governing == CollapseMode::LongTube {
                        0.0
                    } else {
                        1.0
                    },
                ]
            });
            (
                ["pressure"].to_vec(),
                (st, vec![o.pressure, f64::from(o.governing.max(0))], r),
            )
        }
        "largest_unsupported_length" => {
            let [x0, x1, x2, x3, x4, x5, ..] = x else {
                return Err("missing input".into());
            };
            let mut o = rm_pressure_length_limit {
                kind: -1,
                length: 0.0,
            };
            // SAFETY: `o` is writable and a NULL detail is allowed.
            let st = unsafe {
                rm_pressure_largest_unsupported_length(
                    *x0,
                    *x1,
                    *x2,
                    *x3,
                    *x4,
                    *x5,
                    &raw mut o,
                    null_mut(),
                )
            };
            let r =
                limit::largest_unsupported_length(*x0, *x1, *x2, *x3, *x4, *x5).map(|s| match s {
                    LengthLimit::AnyLength => vec![0.0, 0.0],
                    LengthLimit::Length(l) => vec![1.0, l],
                });
            (
                ["length"].to_vec(),
                (st, vec![f64::from(o.kind.max(0)), o.length], r),
            )
        }
        other => return Err(format!("unknown function {other}").into()),
    })
}

/// Rows of a reference file: function, option, inputs, then (output name, value) pairs.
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

const FILES: [&str; 2] = ["tests/data/external.tsv", "tests/data/piping.tsv"];

#[test]
fn the_exports_replay_the_reference_files_with_the_bits_of_the_rust_call() {
    let mut seen = std::collections::BTreeSet::new();
    for path in FILES {
        let all = rows(path).unwrap();
        assert!(all.len() > 20, "{path}");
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
                } else if function == "thick_cylinder_thermal_stress"
                    || function.starts_with("pipe_sust")
                    || function.starts_with("saddle_b")
                    || function.starts_with("autofrettage_res")
                {
                    [
                        "radial", "hoop", "axial", "ratio", "margin", "midspan", "saddle",
                    ]
                    .iter()
                    .find(|n| **n == name)
                    .map(|n| match *n {
                        "radial" | "ratio" | "midspan" => 0,
                        "hoop" | "margin" | "saddle" => 1,
                        _ => 2,
                    })
                    .unwrap()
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
    assert_eq!(seen.len(), 20, "{seen:?}");
}

#[test]
fn the_calls_without_a_reference_row_give_the_bits_of_the_rust_call() {
    for (f, x) in [
        ("external_collapse", vec![200e9, 0.3, 0.01, 1.0, 1.0]),
        ("external_collapse", vec![200e9, 0.3, 0.01, 1.0, 1000.0]),
        (
            "largest_unsupported_length",
            vec![1e6, 200e9, 0.3, 0.01, 1.0, 2.0],
        ),
        (
            "largest_unsupported_length",
            vec![1.0, 200e9, 0.3, 0.01, 1.0, 2.0],
        ),
    ] {
        let (_, (st, got, want)) = call(f, "-", &x).unwrap();
        assert_eq!(st, 0, "{f}");
        let want = want.unwrap();
        assert_eq!(got.len(), want.len());
        for (g, w) in got.iter().zip(&want) {
            assert_eq!(g.to_bits(), w.to_bits(), "{f}");
        }
    }
    let (_, (_, got, _)) =
        call("external_collapse", "-", &[200e9, 0.3, 0.01, 1.0, 1000.0]).unwrap();
    assert_eq!(got[1], 0.0);
    let (_, (_, got, _)) = call(
        "largest_unsupported_length",
        "-",
        &[1.0, 200e9, 0.3, 0.01, 1.0, 2.0],
    )
    .unwrap();
    assert_eq!(got[0], 0.0);
}

#[test]
fn each_function_gives_the_status_of_the_rust_error_and_leaves_the_output() {
    let mut items: Vec<(String, String, Vec<f64>)> = vec![];
    for path in FILES {
        let mut done = std::collections::BTreeSet::new();
        for (function, opt, x, _) in rows(path).unwrap() {
            if done.insert(function.clone()) {
                items.push((function, opt, x));
            }
        }
    }
    items.push((
        "external_collapse".into(),
        "-".into(),
        vec![200e9, 0.3, 0.01, 1.0, 1.0],
    ));
    items.push((
        "largest_unsupported_length".into(),
        "-".into(),
        vec![1e6, 200e9, 0.3, 0.01, 1.0, 2.0],
    ));
    assert_eq!(items.len(), 22);
    for (function, opt, x) in items {
        for bad in [f64::NAN, -1e300] {
            let mut y = x.clone();
            y[0] = bad;
            let (_, (st, got, want)) = call(&function, &opt, &y).unwrap();
            match want {
                Err(e) => {
                    assert_eq!(st, code(&e), "{function}");
                    assert!(
                        got.iter().all(|v| v.to_bits() == 0 || *v == -1.0),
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

#[test]
fn a_changed_criterion_changes_the_result_as_in_rust_and_an_unnamed_one_is_an_error() {
    let mut a = 0.0;
    let mut b = 0.0;
    // SAFETY: `a` and `b` are writable and a NULL detail is allowed.
    
        assert_eq!(
            
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_full_yield_pressure(
                0.1,
                0.25,
                250e6,
                RM_PRESSURE_CRITERION_TRESCA,
                &raw mut a,
                null_mut()
            ) },
            0
        );
        assert_eq!(
            
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_full_yield_pressure(
                0.1,
                0.25,
                250e6,
                RM_PRESSURE_CRITERION_VON_MISES_CLOSED_ENDS,
                &raw mut b,
                null_mut()
            ) },
            0
        );
        assert_eq!(
            
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_full_yield_pressure(0.1, 0.25, 250e6, 9, &raw mut b, null_mut()) },
            RM_PRESSURE_ERR_OUT_OF_RANGE
        );
    
    assert_eq!(
        a.to_bits(),
        limit::full_yield_pressure(0.1, 0.25, 250e6, Criterion::Tresca)
            .unwrap()
            .to_bits()
    );
    assert_eq!(
        b.to_bits(),
        limit::full_yield_pressure(0.1, 0.25, 250e6, Criterion::VonMisesClosedEnds)
            .unwrap()
            .to_bits()
    );
    assert_ne!(a.to_bits(), b.to_bits());
    // SAFETY: a NULL `out` is allowed and gives a status.
    let st = unsafe { rm_pressure_pipe_torsion_stress(1.0, 1.0, null_mut(), null_mut()) };
    assert_eq!(st, RM_PRESSURE_ERR_NULL_POINTER);
}
