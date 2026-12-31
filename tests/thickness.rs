//! Tests of the module `thickness`: fixtures of tools/oracle/thickness.py, the checks of the task text,
//! the uncertainty rules and a fixed-seed Monte Carlo test.

type FixtureOutput = (Vec<f64>, Vec<(f64, Vec<f64>)>);
type FixtureCase = (String, String, Vec<f64>, Vec<(String, f64, Vec<f64>)>);

use ricemath_pressure::thickness::*;
use ricemath_pressure::{Error, Measured, UncertainError};

fn edge_of(s: &str) -> CoverEdge {
    if s == "clamped" {
        CoverEdge::Clamped
    } else {
        CoverEdge::FreeTurning
    }
}

/// Plain values and (value, gradient) rows of one fixture group.
fn run(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    match function {
        "cylinder_thickness_hoop" | "cylinder_pressure_hoop" | "cylinder_thickness_axial" => {
            run_group_0(function, opt, x)
        }
        "cylinder_pressure_axial" | "sphere_thickness" | "sphere_pressure" => {
            run_group_1(function, opt, x)
        }
        "ellipsoidal_head_stresses"
        | "ellipsoidal_head_thickness"
        | "ellipsoidal_head_pressure" => run_group_2(function, opt, x),
        "conical_shell_stresses" | "conical_shell_thickness" | "conical_shell_pressure" => {
            run_group_3(function, opt, x)
        }
        "flat_circular_cover_thickness"
        | "flat_circular_cover_pressure"
        | "opening_area_balance" => run_group_4(function, opt, x),
        "flange_bolt_loads" => run_group_5(function, opt, x),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_0(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr) => {{
            let p = $prop.unwrap();
            (
                vec![$plain.unwrap()],
                vec![(p.output.value, p.gradient.to_vec())],
            )
        }};
    }
    macro_rules! multi {
        ($plain:expr, $prop:expr, [$($f:ident),+]) => {{
            let p = $prop.unwrap();
            let q = $plain.unwrap();
            let mut plain = vec![];
            let mut rows = vec![];
            let mut k = 0;
            $( plain.push(q.$f); rows.push((p.outputs.$f.unwrap().value, p.gradient[k].to_vec())); k += 1; )+
            let _ = k;
            (plain, rows)
        }};
    }
    macro_rules! four {
        ($f:ident, $fp:ident) => {
            single!($f(x[0], x[1], x[2], x[3]), $fp(&arr!(4), &[0.0; 4], None))
        };
    }
    macro_rules! five {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4]),
                $fp(&arr!(5), &[0.0; 5], None)
            )
        };
    }
    macro_rules! cover {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4], edge_of(opt)),
                $fp(&arr!(5), &[0.0; 5], None, edge_of(opt))
            )
        };
    }
    match function {
        "cylinder_thickness_hoop" => {
            four!(cylinder_thickness_hoop, cylinder_thickness_hoop_propagate)
        }
        "cylinder_pressure_hoop" => four!(cylinder_pressure_hoop, cylinder_pressure_hoop_propagate),
        "cylinder_thickness_axial" => {
            four!(cylinder_thickness_axial, cylinder_thickness_axial_propagate)
        }
        other => panic!("unknown function {other}"),
    }
}

fn run_group_1(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr) => {{
            let p = $prop.unwrap();
            (
                vec![$plain.unwrap()],
                vec![(p.output.value, p.gradient.to_vec())],
            )
        }};
    }
    macro_rules! multi {
        ($plain:expr, $prop:expr, [$($f:ident),+]) => {{
            let p = $prop.unwrap();
            let q = $plain.unwrap();
            let mut plain = vec![];
            let mut rows = vec![];
            let mut k = 0;
            $( plain.push(q.$f); rows.push((p.outputs.$f.unwrap().value, p.gradient[k].to_vec())); k += 1; )+
            let _ = k;
            (plain, rows)
        }};
    }
    macro_rules! four {
        ($f:ident, $fp:ident) => {
            single!($f(x[0], x[1], x[2], x[3]), $fp(&arr!(4), &[0.0; 4], None))
        };
    }
    macro_rules! five {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4]),
                $fp(&arr!(5), &[0.0; 5], None)
            )
        };
    }
    macro_rules! cover {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4], edge_of(opt)),
                $fp(&arr!(5), &[0.0; 5], None, edge_of(opt))
            )
        };
    }
    match function {
        "cylinder_pressure_axial" => {
            four!(cylinder_pressure_axial, cylinder_pressure_axial_propagate)
        }
        "sphere_thickness" => four!(sphere_thickness, sphere_thickness_propagate),
        "sphere_pressure" => four!(sphere_pressure, sphere_pressure_propagate),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_2(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr) => {{
            let p = $prop.unwrap();
            (
                vec![$plain.unwrap()],
                vec![(p.output.value, p.gradient.to_vec())],
            )
        }};
    }
    macro_rules! multi {
        ($plain:expr, $prop:expr, [$($f:ident),+]) => {{
            let p = $prop.unwrap();
            let q = $plain.unwrap();
            let mut plain = vec![];
            let mut rows = vec![];
            let mut k = 0;
            $( plain.push(q.$f); rows.push((p.outputs.$f.unwrap().value, p.gradient[k].to_vec())); k += 1; )+
            let _ = k;
            (plain, rows)
        }};
    }
    macro_rules! four {
        ($f:ident, $fp:ident) => {
            single!($f(x[0], x[1], x[2], x[3]), $fp(&arr!(4), &[0.0; 4], None))
        };
    }
    macro_rules! five {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4]),
                $fp(&arr!(5), &[0.0; 5], None)
            )
        };
    }
    macro_rules! cover {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4], edge_of(opt)),
                $fp(&arr!(5), &[0.0; 5], None, edge_of(opt))
            )
        };
    }
    match function {
        "ellipsoidal_head_stresses" => multi!(
            ellipsoidal_head_stresses(x[0], x[1], x[2], x[3]),
            ellipsoidal_head_stresses_propagate(&arr!(4), &[0.0; 4], None),
            [crown, equator_meridian, equator_hoop]
        ),
        "ellipsoidal_head_thickness" => five!(
            ellipsoidal_head_thickness,
            ellipsoidal_head_thickness_propagate
        ),
        "ellipsoidal_head_pressure" => five!(
            ellipsoidal_head_pressure,
            ellipsoidal_head_pressure_propagate
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_3(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr) => {{
            let p = $prop.unwrap();
            (
                vec![$plain.unwrap()],
                vec![(p.output.value, p.gradient.to_vec())],
            )
        }};
    }
    macro_rules! multi {
        ($plain:expr, $prop:expr, [$($f:ident),+]) => {{
            let p = $prop.unwrap();
            let q = $plain.unwrap();
            let mut plain = vec![];
            let mut rows = vec![];
            let mut k = 0;
            $( plain.push(q.$f); rows.push((p.outputs.$f.unwrap().value, p.gradient[k].to_vec())); k += 1; )+
            let _ = k;
            (plain, rows)
        }};
    }
    macro_rules! four {
        ($f:ident, $fp:ident) => {
            single!($f(x[0], x[1], x[2], x[3]), $fp(&arr!(4), &[0.0; 4], None))
        };
    }
    macro_rules! five {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4]),
                $fp(&arr!(5), &[0.0; 5], None)
            )
        };
    }
    macro_rules! cover {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4], edge_of(opt)),
                $fp(&arr!(5), &[0.0; 5], None, edge_of(opt))
            )
        };
    }
    match function {
        "conical_shell_stresses" => multi!(
            conical_shell_stresses(x[0], x[1], x[2], x[3]),
            conical_shell_stresses_propagate(&arr!(4), &[0.0; 4], None),
            [hoop, meridian]
        ),
        "conical_shell_thickness" => {
            five!(conical_shell_thickness, conical_shell_thickness_propagate)
        }
        "conical_shell_pressure" => five!(conical_shell_pressure, conical_shell_pressure_propagate),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_4(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr) => {{
            let p = $prop.unwrap();
            (
                vec![$plain.unwrap()],
                vec![(p.output.value, p.gradient.to_vec())],
            )
        }};
    }
    macro_rules! multi {
        ($plain:expr, $prop:expr, [$($f:ident),+]) => {{
            let p = $prop.unwrap();
            let q = $plain.unwrap();
            let mut plain = vec![];
            let mut rows = vec![];
            let mut k = 0;
            $( plain.push(q.$f); rows.push((p.outputs.$f.unwrap().value, p.gradient[k].to_vec())); k += 1; )+
            let _ = k;
            (plain, rows)
        }};
    }
    macro_rules! four {
        ($f:ident, $fp:ident) => {
            single!($f(x[0], x[1], x[2], x[3]), $fp(&arr!(4), &[0.0; 4], None))
        };
    }
    macro_rules! five {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4]),
                $fp(&arr!(5), &[0.0; 5], None)
            )
        };
    }
    macro_rules! cover {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4], edge_of(opt)),
                $fp(&arr!(5), &[0.0; 5], None, edge_of(opt))
            )
        };
    }
    match function {
        "flat_circular_cover_thickness" => cover!(
            flat_circular_cover_thickness,
            flat_circular_cover_thickness_propagate
        ),
        "flat_circular_cover_pressure" => cover!(
            flat_circular_cover_pressure,
            flat_circular_cover_pressure_propagate
        ),
        "opening_area_balance" => multi!(
            opening_area_balance(x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7]),
            opening_area_balance_propagate(&arr!(8), &[0.0; 8], None),
            [removed, shell, nozzle, extra, spare, difference]
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_5(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr) => {{
            let p = $prop.unwrap();
            (
                vec![$plain.unwrap()],
                vec![(p.output.value, p.gradient.to_vec())],
            )
        }};
    }
    macro_rules! multi {
        ($plain:expr, $prop:expr, [$($f:ident),+]) => {{
            let p = $prop.unwrap();
            let q = $plain.unwrap();
            let mut plain = vec![];
            let mut rows = vec![];
            let mut k = 0;
            $( plain.push(q.$f); rows.push((p.outputs.$f.unwrap().value, p.gradient[k].to_vec())); k += 1; )+
            let _ = k;
            (plain, rows)
        }};
    }
    macro_rules! four {
        ($f:ident, $fp:ident) => {
            single!($f(x[0], x[1], x[2], x[3]), $fp(&arr!(4), &[0.0; 4], None))
        };
    }
    macro_rules! five {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4]),
                $fp(&arr!(5), &[0.0; 5], None)
            )
        };
    }
    macro_rules! cover {
        ($f:ident, $fp:ident) => {
            single!(
                $f(x[0], x[1], x[2], x[3], x[4], edge_of(opt)),
                $fp(&arr!(5), &[0.0; 5], None, edge_of(opt))
            )
        };
    }
    match function {
        "flange_bolt_loads" => multi!(
            flange_bolt_loads(x[0], x[1], x[2], x[3], x[4], x[5]),
            flange_bolt_loads_propagate(&arr!(6), &[0.0; 6], None),
            [operating, seating, governing, bolt_area]
        ),
        other => panic!("unknown function {other}"),
    }
}

fn close(a: f64, b: f64, floor: f64, what: &str) {
    assert!(
        (a - b).abs() <= 1e-9 * b.abs() + floor,
        "{what}: got {a:e}, reference {b:e}"
    );
}

#[test]
fn fixtures_values_and_derivatives_match_the_oracle() {
    let text = std::fs::read_to_string("tests/data/thickness.tsv").unwrap();
    let mut cases: Vec<FixtureCase> = vec![];
    for line in text.lines().skip(1) {
        let c: Vec<&str> = line.split('\t').collect();
        let x: Vec<f64> = c[3].split(';').map(|v| v.parse().unwrap()).collect();
        let g: Vec<f64> = c[6].split(';').map(|v| v.parse().unwrap()).collect();
        let key = format!("{}|{}|{}", c[0], c[1], c[2]);
        let row = (c[4].to_string(), c[5].parse().unwrap(), g);
        if let Some(last) = cases.last_mut() {
            if last.0 == key {
                last.3.push(row);
                continue;
            }
        }
        cases.push((key, c[2].to_string(), x, vec![row]));
    }
    assert!(cases.len() > 40);
    for (key, opt, x, rows) in cases {
        let function = key.split('|').next().unwrap().to_string();
        let (plain, got) = run(&function, &opt, &x);
        assert_eq!(got.len(), rows.len(), "{key}");
        for (k, (name, value, grad)) in rows.iter().enumerate() {
            let floor = if value.abs() < 1e-30 { 1e-12 } else { 0.0 };
            close(plain[k], *value, floor, &format!("{key} {name} plain"));
            let scale = grad
                .iter()
                .zip(&x)
                .map(|(g, v)| (g * v).abs())
                .fold(0.0, f64::max);
            assert_eq!(plain[k].to_bits(), got[k].0.to_bits(), "{key} {name} bits");
            for (i, g) in grad.iter().enumerate() {
                close(
                    got[k].1[i],
                    *g,
                    1e-13 * scale / x[i].abs().max(1e-300),
                    &format!("{key} {name} d/dx{i}"),
                );
            }
        }
    }
}

#[test]
fn planner_numbers() {
    let t = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap();
    assert!((t - 8.599_082_663_73e-3).abs() < 1e-12);
    let t = cylinder_thickness_axial(2e6, 0.5, 138e6, 0.85).unwrap();
    assert!((t - 4.244_558_319_73e-3).abs() < 1e-12);
    let t = sphere_thickness(2e6, 0.5, 138e6, 0.85).unwrap();
    assert!((t - 4.262_780_267_75e-3).abs() < 1e-12);
}

#[test]
fn inverses_give_the_pressure_again() {
    for p in [1e3, 2e6, 50e6, 100e6] {
        let t = cylinder_thickness_hoop(p, 0.5, 138e6, 0.85).unwrap();
        let q = cylinder_pressure_hoop(t, 0.5, 138e6, 0.85).unwrap();
        assert!((q / p - 1.0).abs() < 1e-12, "hoop {p}");
        let t = cylinder_thickness_axial(p, 0.5, 138e6, 0.85).unwrap();
        let q = cylinder_pressure_axial(t, 0.5, 138e6, 0.85).unwrap();
        assert!((q / p - 1.0).abs() < 1e-12, "axial {p}");
        let t = sphere_thickness(p, 0.5, 138e6, 0.85).unwrap();
        let q = sphere_pressure(t, 0.5, 138e6, 0.85).unwrap();
        assert!((q / p - 1.0).abs() < 1e-12, "sphere {p}");
        let t = conical_shell_thickness(p, 0.5, 138e6, 0.85, 0.5).unwrap();
        let q = conical_shell_pressure(t, 0.5, 138e6, 0.85, 0.5).unwrap();
        assert!((q / p - 1.0).abs() < 1e-12, "cone {p}");
        for b in [0.2, 0.35, 0.8] {
            let t = ellipsoidal_head_thickness(p, 0.5, b, 138e6, 0.85).unwrap();
            let q = ellipsoidal_head_pressure(t, 0.5, b, 138e6, 0.85).unwrap();
            assert!((q / p - 1.0).abs() < 1e-12, "head {p} {b}");
        }
        for edge in [CoverEdge::Clamped, CoverEdge::FreeTurning] {
            let t = flat_circular_cover_thickness(p, 0.3, 138e6, 0.85, 0.3, edge).unwrap();
            let q = flat_circular_cover_pressure(t, 0.3, 138e6, 0.85, 0.3, edge).unwrap();
            assert!((q / p - 1.0).abs() < 1e-12, "cover {p}");
        }
    }
}

#[test]
fn hoop_formula_agrees_with_lame_at_the_bore() {
    use ricemath_pressure::cylinder::lame_hoop_stress;
    let (p, r, s, e) = (2e6, 0.5, 138e6, 0.85);
    let t = cylinder_thickness_hoop(p, r, s, e).unwrap();
    let st = lame_hoop_stress(p, 0.0, r, r + t, r).unwrap();
    assert!((st / (s * e) - 1.0).abs() < 1e-12);
}

#[test]
fn a_small_pressure_keeps_its_digits() {
    // For P / (S E) -> 0, t -> R P / (S E).
    let t = cylinder_thickness_hoop(1.0, 0.5, 138e6, 0.85).unwrap();
    assert!((t / (0.5 / (138e6 * 0.85)) - 1.0).abs() < 1e-8);
    let t = sphere_thickness(1.0, 0.5, 138e6, 0.85).unwrap();
    assert!((t / (0.5 / (2.0 * 138e6 * 0.85)) - 1.0).abs() < 1e-8);
    assert_eq!(cylinder_thickness_hoop(0.0, 0.5, 138e6, 0.85).unwrap(), 0.0);
}

#[test]
fn ellipsoidal_head_limits() {
    // a = 2 b: crown P a / t, equator around -P a / t.
    let s = ellipsoidal_head_stresses(2e6, 0.5, 0.25, 0.01).unwrap();
    assert!((s.crown - 1e8).abs() < 1e-3);
    assert!((s.equator_hoop + 1e8).abs() < 1e-3);
    // a = b: the sphere, P a / (2 t) everywhere.
    let s = ellipsoidal_head_stresses(2e6, 0.5, 0.5, 0.01).unwrap();
    for v in [s.crown, s.equator_meridian, s.equator_hoop] {
        assert!((v - 5e7).abs() < 1e-3);
    }
    // a = b gives the thickness of the thin sphere P a / (2 S E).
    let t = ellipsoidal_head_thickness(2e6, 0.5, 0.500_5, 138e6, 0.85).unwrap();
    assert!((t / (2e6 * 0.5 / (2.0 * 138e6 * 0.85)) - 1.0).abs() < 2e-3);
}

#[test]
fn cone_with_zero_angle_is_the_thin_cylinder() {
    let s = conical_shell_stresses(2e6, 0.5, 0.01, 0.0).unwrap();
    assert!((s.hoop - 1e8).abs() < 1e-3 && (s.meridian - 5e7).abs() < 1e-3);
    let t = conical_shell_thickness(2e6, 0.5, 138e6, 0.85, 0.0).unwrap();
    assert!((t - 2e6 * 0.5 / (138e6 * 0.85)).abs() < 1e-15);
}

#[test]
fn flat_cover_stress_matches_the_plate_formula() {
    let (p, a, s, e, nu) = (1e6, 0.3, 100e6, 1.0, 0.3);
    let t = flat_circular_cover_thickness(p, a, s, e, nu, CoverEdge::Clamped).unwrap();
    assert!((3.0 * p * a * a / (4.0 * t * t) / (s * e) - 1.0).abs() < 1e-12);
    let t = flat_circular_cover_thickness(p, a, s, e, nu, CoverEdge::FreeTurning).unwrap();
    assert!((3.0 * (3.0 + nu) * p * a * a / (8.0 * t * t) / (s * e) - 1.0).abs() < 1e-12);
}

#[test]
fn opening_balance_areas_and_signs() {
    let b = opening_area_balance(0.1, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 1e-4).unwrap();
    assert!((b.removed - 1e-3).abs() < 1e-15);
    assert!((b.shell - 0.1 * 0.01).abs() < 1e-15);
    assert!((b.nozzle - 2.0 * 0.03 * 0.008).abs() < 1e-15);
    assert!((b.spare - (b.shell + b.nozzle + b.extra)).abs() < 1e-18);
    assert!((b.difference - (b.spare - b.removed)).abs() < 1e-18);
    // A shell thinner than needed has no spare area.
    let b = opening_area_balance(0.1, 0.03, 0.02, 0.25, 0.01, 0.002, 0.03, 0.0).unwrap();
    assert_eq!(b.shell, 0.0);
}

#[test]
fn bolt_loads_follow_the_force_balance() {
    let pi = core::f64::consts::PI;
    let l = flange_bolt_loads(0.5, 0.01, 2e6, 20e6, 5e6, 150e6).unwrap();
    assert!((l.operating - (pi / 4.0 * 0.25 * 2e6 + pi * 0.01 * 0.5 * 20e6)).abs() < 1e-6);
    assert!((l.seating - pi * 0.01 * 0.5 * 5e6).abs() < 1e-6);
    assert_eq!(l.governing, l.operating);
    assert!((l.bolt_area - l.governing / 150e6).abs() < 1e-15);
    let l = flange_bolt_loads(0.5, 0.01, 1e5, 2e6, 60e6, 150e6).unwrap();
    assert_eq!(l.governing, l.seating);
}

#[test]
fn errors_name_the_argument() {
    fn oor<T>(a: &'static str) -> Result<T, Error> {
        Err(Error::OutOfRange { argument: a })
    }
    assert_eq!(
        cylinder_thickness_hoop(138e6 * 0.85, 0.5, 138e6, 0.85),
        oor("p")
    );
    assert_eq!(cylinder_thickness_hoop(2e8, 0.5, 138e6, 0.85), oor("p"));
    assert_eq!(cylinder_thickness_hoop(-1.0, 0.5, 138e6, 0.85), oor("p"));
    assert_eq!(cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.0), oor("e"));
    assert_eq!(cylinder_thickness_hoop(2e6, 0.5, 138e6, 1.5), oor("e"));
    assert_eq!(cylinder_thickness_hoop(2e6, 0.0, 138e6, 0.85), oor("r"));
    assert_eq!(cylinder_thickness_hoop(2e6, 0.5, f64::NAN, 0.85), oor("s"));
    assert_eq!(sphere_thickness(2.0 * 138e6, 0.5, 138e6, 1.0), oor("p"));
    assert_eq!(cylinder_pressure_hoop(-1e-3, 0.5, 138e6, 0.85), oor("t"));
    assert_eq!(
        conical_shell_thickness(2e6, 0.5, 138e6, 0.85, 1.6),
        oor("alpha")
    );
    assert_eq!(
        flat_circular_cover_thickness(1e6, 0.3, 100e6, 1.0, 0.7, CoverEdge::Clamped),
        oor("nu")
    );
    assert_eq!(
        opening_area_balance(0.1, 0.01, 0.02, 0.1, 0.01, 0.002, 0.03, 0.0).map(|_| ()),
        oor("width")
    );
    assert_eq!(
        flange_bolt_loads(0.5, 0.01, 2e6, 20e6, 5e6, 0.0).map(|_| ()),
        oor("bolt_stress")
    );
}

#[test]
fn uncertain_forms_follow_the_rules() {
    let m = Measured::exact;
    let u = cylinder_thickness_hoop_u(Measured::new(2e6, 1e5).unwrap(), m(0.5), m(138e6), m(0.85))
        .unwrap();
    let plain = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap();
    assert_eq!(u.value.to_bits(), plain.to_bits());
    assert!(u.std_dev > 0.0 && u.warning.is_none());
    let z = cylinder_thickness_hoop_u(m(2e6), m(0.5), m(138e6), m(0.85)).unwrap();
    assert_eq!(z.std_dev, 0.0);
    // The efficiency near 1: a warning for the input, not an error.
    let w = cylinder_thickness_hoop_u(m(2e6), m(0.5), m(138e6), Measured::new(0.99, 0.01).unwrap())
        .unwrap();
    assert_eq!(w.warning.unwrap().input, "e");
    // Bad standard deviation and bad correlation.
    assert!(matches!(
        Measured::new(1.0, -1.0),
        Err(UncertainError::BadStdDev { .. })
    ));
    let mut c = [[0.0; 4]; 4];
    for (i, row) in c.iter_mut().enumerate() {
        row[i] = 1.0;
    }
    c[0][1] = 0.5;
    assert!(matches!(
        cylinder_thickness_hoop_propagate(&[2e6, 0.5, 138e6, 0.85], &[1.0; 4], Some(&c),),
        Err(UncertainError::BadCorrelation { .. })
    ));
}

#[test]
fn unavailable_at_a_tie() {
    // a = b: the crown and the meridian stress of the head are equal in size.
    let m = Measured::exact;
    let r = ellipsoidal_head_thickness_u(
        m(2e6),
        Measured::new(0.5, 1e-3).unwrap(),
        m(0.5),
        m(138e6),
        m(0.85),
    );
    assert!(matches!(r, Err(UncertainError::Unavailable(_))));
    let r = ellipsoidal_head_thickness_u(m(2e6), m(0.5), m(0.5), m(138e6), m(0.85)).unwrap();
    assert_eq!(r.std_dev, 0.0);
    // Both loads equal: the larger one has no single derivative.
    let l = flange_bolt_loads_u(
        m(0.5),
        m(0.01),
        m(0.0),
        m(0.0),
        m(0.0),
        Measured::new(150e6, 1e6).unwrap(),
    )
    .unwrap();
    assert!(l.governing.is_err() || l.governing.unwrap().std_dev == 0.0);
    // Shell with no spare thickness.
    let b = opening_area_balance_u(
        m(0.1),
        m(0.01),
        m(0.01),
        m(0.2),
        m(0.01),
        m(0.002),
        m(0.03),
        Measured::new(0.0, 0.0).unwrap(),
    )
    .unwrap();
    assert_eq!(b.shell.unwrap().value, 0.0);
    let b = opening_area_balance_u(
        m(0.1),
        m(0.01),
        Measured::new(0.01, 1e-4).unwrap(),
        m(0.2),
        m(0.01),
        m(0.002),
        m(0.03),
        m(0.0),
    )
    .unwrap();
    assert!(b.shell.is_err() && b.removed.is_ok());
}

// ---- Monte Carlo with a fixed seed

struct Rng(u64);
impl Rng {
    fn uniform(&mut self) -> f64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        {
            let bits = self.0 >> 11;
            let high = u32::try_from(bits >> 32).unwrap();
            let low = u32::try_from(bits & u64::from(u32::MAX)).unwrap();
            (f64::from(high) * 4_294_967_296.0 + f64::from(low) + 0.5) / 9_007_199_254_740_992.0
        }
    }
    fn normal(&mut self) -> f64 {
        let (a, b) = (self.uniform(), self.uniform());
        (-2.0 * a.ln()).sqrt() * (2.0 * core::f64::consts::PI * b).cos()
    }
}

fn sample_sd(mut f: impl FnMut(&mut Rng) -> f64) -> f64 {
    let mut rng = Rng(0x9E37_79B9_7F4A_7C15);
    let n = 40_000;
    let (mut s, mut s2) = (0.0, 0.0);
    for _ in 0..n {
        let x = f(&mut rng);
        s += x;
        s2 += x * x;
    }
    let mean = s / f64::from(n);
    ((s2 / f64::from(n) - mean * mean) * f64::from(n) / f64::from(n - 1)).sqrt()
}

#[test]
fn monte_carlo_agrees_with_propagation() {
    // 1. hoop thickness, pressure and stress correlated (rho = 0.6 between p and s).
    let v = [2e6, 0.5, 138e6, 0.85];
    let sds = [1e5, 2e-3, 5e6, 0.02];
    let mut c = [[0.0; 4]; 4];
    for (i, row) in c.iter_mut().enumerate() {
        row[i] = 1.0;
    }
    c[0][2] = 0.6;
    c[2][0] = 0.6;
    let p = cylinder_thickness_hoop_propagate(&v, &sds, Some(&c)).unwrap();
    let mc = sample_sd(|g| {
        let z0 = g.normal();
        let z2 = 0.6 * z0 + 0.8 * g.normal();
        cylinder_thickness_hoop(
            v[0] + sds[0] * z0,
            v[1] + sds[1] * g.normal(),
            v[2] + sds[2] * z2,
            v[3] + sds[3] * g.normal(),
        )
        .unwrap()
    });
    assert!(
        (mc / p.output.std_dev - 1.0).abs() < 0.03,
        "{mc} {}",
        p.output.std_dev
    );
    // 2. flat cover.
    let v = [1e6, 0.3, 100e6, 0.85, 0.3];
    let sds = [5e4, 1e-3, 3e6, 0.02, 0.02];
    let p =
        flat_circular_cover_thickness_propagate(&v, &sds, None, CoverEdge::FreeTurning).unwrap();
    let mc = sample_sd(|g| {
        let mut x = v;
        for i in 0..5 {
            x[i] += sds[i] * g.normal();
        }
        flat_circular_cover_thickness(x[0], x[1], x[2], x[3], x[4], CoverEdge::FreeTurning).unwrap()
    });
    assert!(
        (mc / p.output.std_dev - 1.0).abs() < 0.03,
        "{mc} {}",
        p.output.std_dev
    );
    // 3. bolt area.
    let v = [0.5, 0.01, 2e6, 20e6, 5e6, 150e6];
    let sds = [2e-3, 5e-4, 1e5, 1e6, 1e6, 5e6];
    let p = flange_bolt_loads_propagate(&v, &sds, None).unwrap();
    let mc = sample_sd(|g| {
        let mut x = v;
        for i in 0..6 {
            x[i] += sds[i] * g.normal();
        }
        flange_bolt_loads(x[0], x[1], x[2], x[3], x[4], x[5])
            .unwrap()
            .bolt_area
    });
    let sd = p.outputs.bolt_area.unwrap().std_dev;
    assert!((mc / sd - 1.0).abs() < 0.03, "{mc} {sd}");
}
