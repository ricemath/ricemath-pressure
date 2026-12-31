//! Tests of the module `cylinder`: fixtures of tools/oracle/cylinder.py, the checks of the task text,
//! the uncertainty rules and a fixed-seed Monte Carlo test.

type FixtureOutput = (Vec<f64>, Vec<(f64, Vec<f64>)>);
type FixtureCase = (String, String, Vec<f64>, Vec<(String, f64, Vec<f64>)>);

use ricemath_pressure::cylinder::*;
use ricemath_pressure::{Error, Measured, UncertainError, WarningKind};

fn ends_of(s: &str) -> EndCondition {
    match s {
        "open" => EndCondition::Open,
        "closed" => EndCondition::Closed,
        _ => EndCondition::PlaneStrain,
    }
}

/// Plain values and (value, gradient) rows of one fixture line group.
fn run(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    match function {
        "lame_radial_stress" | "lame_hoop_stress" | "thick_sphere_stresses" => {
            run_group_0(function, opt, x)
        }
        "thick_cylinder_axial_stress"
        | "lame_radial_displacement"
        | "thick_cylinder_bore_check" => run_group_1(function, opt, x),
        "thin_wall_membrane_stresses"
        | "thin_wall_required_thickness"
        | "compound_cylinder_interface_pressure" => run_group_2(function, opt, x),
        "compound_cylinder_stresses" => run_group_3(function, opt, x),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_0(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    let z = |n: usize| vec![0.0; n];
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr, $n:literal) => {{
            let p = $prop.unwrap();
            let _ = $n;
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
    let _ = z;
    match function {
        "lame_radial_stress" => single!(
            lame_radial_stress(x[0], x[1], x[2], x[3], x[4]),
            lame_radial_stress_propagate(&arr!(5), &[0.0; 5], None),
            5
        ),
        "lame_hoop_stress" => single!(
            lame_hoop_stress(x[0], x[1], x[2], x[3], x[4]),
            lame_hoop_stress_propagate(&arr!(5), &[0.0; 5], None),
            5
        ),
        "thick_sphere_stresses" => multi!(
            thick_sphere_stresses(x[0], x[1], x[2], x[3], x[4]),
            thick_sphere_stresses_propagate(&arr!(5), &[0.0; 5], None),
            [radial, hoop]
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_1(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    let z = |n: usize| vec![0.0; n];
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr, $n:literal) => {{
            let p = $prop.unwrap();
            let _ = $n;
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
    let _ = z;
    match function {
        "thick_cylinder_axial_stress" => single!(
            thick_cylinder_axial_stress(x[0], x[1], x[2], x[3], x[4], ends_of(opt)),
            thick_cylinder_axial_stress_propagate(&arr!(5), &[0.0; 5], None, ends_of(opt)),
            5
        ),
        "lame_radial_displacement" => single!(
            lame_radial_displacement(x[0], x[1], x[2], x[3], x[4], x[5], x[6], ends_of(opt)),
            lame_radial_displacement_propagate(&arr!(7), &[0.0; 7], None, ends_of(opt)),
            7
        ),
        "thick_cylinder_bore_check" => multi!(
            thick_cylinder_bore_check(x[0], x[1], x[2], x[3], x[4], x[5], ends_of(opt)),
            thick_cylinder_bore_check_propagate(&arr!(6), &[0.0; 6], None, ends_of(opt)),
            [radial, hoop, axial, von_mises, tresca, safety_factor]
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_2(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    let z = |n: usize| vec![0.0; n];
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr, $n:literal) => {{
            let p = $prop.unwrap();
            let _ = $n;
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
    let _ = z;
    match function {
        "thin_wall_membrane_stresses" => {
            let (sh, en) = opt.split_once(':').unwrap();
            let shape = if sh == "sphere" {
                Shape::Sphere
            } else {
                Shape::Cylinder
            };
            multi!(
                thin_wall_membrane_stresses(x[0], x[1], x[2], shape, ends_of(en)),
                thin_wall_membrane_stresses_propagate(
                    &arr!(3),
                    &[0.0; 3],
                    None,
                    shape,
                    ends_of(en)
                ),
                [hoop, axial, radial]
            )
        }
        "thin_wall_required_thickness" => {
            let shape = if opt == "sphere" {
                Shape::Sphere
            } else {
                Shape::Cylinder
            };
            single!(
                thin_wall_required_thickness(x[0], x[1], x[2], x[3], shape),
                thin_wall_required_thickness_propagate(&arr!(4), &[0.0; 4], None, shape),
                4
            )
        }
        "compound_cylinder_interface_pressure" => single!(
            compound_cylinder_interface_pressure(x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7]),
            compound_cylinder_interface_pressure_propagate(&arr!(8), &[0.0; 8], None),
            8
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_3(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
    let z = |n: usize| vec![0.0; n];
    macro_rules! arr {
        ($n:literal) => {{
            let mut a = [0.0; $n];
            a.copy_from_slice(x);
            a
        }};
    }
    macro_rules! single {
        ($plain:expr, $prop:expr, $n:literal) => {{
            let p = $prop.unwrap();
            let _ = $n;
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
    let _ = z;
    match function {
        "compound_cylinder_stresses" => multi!(
            compound_cylinder_stresses(
                x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7], x[8], x[9], x[10]
            ),
            compound_cylinder_stresses_propagate(&arr!(11), &[0.0; 11], None),
            [radial, hoop]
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
    let text = std::fs::read_to_string("tests/data/cylinder.tsv").unwrap();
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
    assert!(cases.len() > 60);
    for (key, opt, x, rows) in cases {
        let function = key.split('|').next().unwrap().to_string();
        let (plain, got) = run(&function, &opt, &x);
        assert_eq!(got.len(), rows.len(), "{key}");
        for (k, (name, value, grad)) in rows.iter().enumerate() {
            // A value that is 0 in the equations can carry rounding noise of the other terms.
            let floor = if value.abs() < 1e-30 { 1e-6 } else { 0.0 };
            close(plain[k], *value, floor, &format!("{key} {name} plain"));
            // A derivative that is 0 in the equations can carry rounding noise of the other terms.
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
fn planner_numbers_at_the_bore() {
    let c =
        thick_cylinder_bore_check(50e6, 0.0, 0.05, 0.1, 0.3, 400e6, EndCondition::Closed).unwrap();
    assert_eq!(c.radial, -50e6);
    assert!((c.hoop - 83_333_333.333_3).abs() < 1e-3);
    assert!((c.axial - 16_666_666.666_7).abs() < 1e-3);
    assert!((c.von_mises - 115_470_053.838).abs() < 1e-2);
    assert!((c.tresca - (c.hoop - c.radial)).abs() < 1e-6);
    assert!((c.safety_factor - 400e6 / c.von_mises).abs() < 1e-12);
}

#[test]
fn radial_stress_is_minus_the_pressure_on_each_face() {
    let (pi, po, a, b) = (30e6, 10e6, 0.05, 0.1);
    assert!((lame_radial_stress(pi, po, a, b, a).unwrap() + pi).abs() < 1e-6);
    assert!((lame_radial_stress(pi, po, a, b, b).unwrap() + po).abs() < 1e-6);
    let s = thick_sphere_stresses(pi, po, a, b, b).unwrap();
    assert!((s.radial + po).abs() < 1e-6);
}

#[test]
fn zero_interference_is_one_thick_cylinder() {
    for r in [0.03, 0.05, 0.08, 0.1] {
        let c =
            compound_cylinder_stresses(0.0, 40e6, 3e6, 0.02, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3, r)
                .unwrap();
        let h = lame_hoop_stress(40e6, 3e6, 0.02, 0.1, r).unwrap();
        let s = lame_radial_stress(40e6, 3e6, 0.02, 0.1, r).unwrap();
        assert!((c.hoop - h).abs() <= 1e-9 * h.abs());
        assert!((c.radial - s).abs() <= 1e-9 * s.abs());
    }
}

#[test]
fn interface_pressure_closes_the_interference() {
    // The displacements of the two parts under the contact pressure add up to delta.
    let (d, ri, rc, ro, e1, n1, e2, n2) = (8e-5, 0.03, 0.06, 0.12, 200e9, 0.29, 70e9, 0.33);
    let p = compound_cylinder_interface_pressure(d, ri, rc, ro, e1, n1, e2, n2).unwrap();
    let open = EndCondition::Open;
    let u_in = lame_radial_displacement(0.0, p, ri, rc, rc, e1, n1, open).unwrap();
    let u_out = lame_radial_displacement(p, 0.0, rc, ro, rc, e2, n2, open).unwrap();
    assert!(((u_out - u_in) - d).abs() <= 1e-9 * d);
    // The fit stresses of one material: radial stress at the interface is -p on both sides.
    let one =
        |r: f64| compound_cylinder_stresses(d, 0.0, 0.0, ri, rc, ro, e1, n1, e1, n1, r).unwrap();
    let pc = compound_cylinder_interface_pressure(d, ri, rc, ro, e1, n1, e1, n1).unwrap();
    assert!((one(rc).radial + pc).abs() <= 1e-9 * pc);
    assert!((one(rc * 1.000_000_1).radial + pc).abs() <= 1e-5 * pc);
}

#[test]
fn thin_and_thick_agree_for_a_thin_wall() {
    let (p, rm, t) = (1e6, 0.5, 0.000_5); // t/r = 0.001
    let thin =
        thin_wall_membrane_stresses(p, rm, t, Shape::Cylinder, EndCondition::Closed).unwrap();
    let thick = lame_hoop_stress(p, 0.0, rm - t / 2.0, rm + t / 2.0, rm).unwrap();
    assert!(((thin.hoop - thick) / thick).abs() < 1e-3);
    // The error of the doc: thick / thin = 1 - e - e^2/2 + e^4/2 with e = t / (2 r).
    let e = t / (2.0 * rm);
    let predicted = 1.0 - e - e * e / 2.0 + e.powi(4) / 2.0;
    assert!((thick / thin.hoop - predicted).abs() < 1e-12);
    assert_eq!(thin.radial, -p / 2.0);
    assert_eq!(thin.axial, thin.hoop / 2.0);
    let open = thin_wall_membrane_stresses(p, rm, t, Shape::Cylinder, EndCondition::Open).unwrap();
    assert_eq!(open.axial, 0.0);
    let sph = thin_wall_membrane_stresses(p, rm, t, Shape::Sphere, EndCondition::Open).unwrap();
    assert_eq!(sph.hoop, p * rm / (2.0 * t));
    assert!(
        thin_wall_membrane_stresses(p, rm, t, Shape::Cylinder, EndCondition::PlaneStrain).is_err()
    );
}

#[test]
fn thin_wall_keeps_digits() {
    // r_o - r_i = 1e-9 m on a 1 m radius: the product form keeps the difference exact.
    let a = 1.0;
    let b = 1.0 + 1e-9;
    let s = lame_hoop_stress(1e6, 0.0, a, b, a).unwrap();
    let expected = 1e6 * (a * a + b * b) / ((b - a) * (b + a));
    assert!((s - expected).abs() <= 1e-12 * expected);
}

#[test]
fn required_thickness() {
    let t = thin_wall_required_thickness(2e6, 0.4, 138e6, 0.85, Shape::Cylinder).unwrap();
    assert!((t - 2e6 * 0.4 / (0.85 * 138e6)).abs() < 1e-15);
    let ts = thin_wall_required_thickness(2e6, 0.4, 138e6, 0.85, Shape::Sphere).unwrap();
    assert!((2.0 * ts - t).abs() < 1e-15);
    assert!(thin_wall_required_thickness(2e6, 0.4, 138e6, 1.2, Shape::Sphere).is_err());
}

#[test]
fn errors_name_the_argument() {
    assert_eq!(
        lame_hoop_stress(1e6, 0.0, 0.05, 0.1, 0.11),
        Err(Error::OutOfRange { argument: "r" })
    );
    assert_eq!(
        lame_hoop_stress(1e6, 0.0, 0.1, 0.05, 0.07),
        Err(Error::OutOfRange { argument: "r_o" })
    );
    assert!(thick_cylinder_axial_stress(1e6, 0.0, 0.05, 0.1, 0.6, EndCondition::Open).is_err());
    assert!(lame_hoop_stress(f64::NAN, 0.0, 0.05, 0.1, 0.06).is_err());
    // Two materials with a pressure are refused; the pure fit is allowed.
    let two = |p: f64| {
        compound_cylinder_stresses(5e-5, p, 0.0, 0.02, 0.05, 0.1, 200e9, 0.3, 70e9, 0.33, 0.07)
    };
    assert!(two(1e6).is_err());
    assert!(two(0.0).is_ok());
}

#[test]
fn plane_strain_axial_stress() {
    let (pi, po, a, b, nu) = (50e6, 5e6, 0.05, 0.1, 0.3);
    let sz = thick_cylinder_axial_stress(pi, po, a, b, nu, EndCondition::PlaneStrain).unwrap();
    let r = 0.07;
    let sum =
        lame_radial_stress(pi, po, a, b, r).unwrap() + lame_hoop_stress(pi, po, a, b, r).unwrap();
    assert!((sz - nu * sum).abs() <= 1e-9 * sz.abs());
    assert_eq!(
        thick_cylinder_axial_stress(pi, po, a, b, nu, EndCondition::Open).unwrap(),
        0.0
    );
}

#[test]
fn uncertain_forms_follow_the_rules() {
    let m = |v: f64, s: f64| Measured::new(v, s).unwrap();
    let ex = |v: f64| Measured::exact(v);
    // The value has the bits of the plain call; exact inputs give 0.
    let u = lame_hoop_stress_u(ex(50e6), ex(0.0), ex(0.05), ex(0.1), ex(0.07)).unwrap();
    assert_eq!(
        u.value.to_bits(),
        lame_hoop_stress(50e6, 0.0, 0.05, 0.1, 0.07)
            .unwrap()
            .to_bits()
    );
    assert_eq!(u.std_dev, 0.0);
    assert!(u.warning.is_none());
    // One uncertain input: sd = |gradient| * sd.
    let p = lame_hoop_stress_propagate(
        &[50e6, 0.0, 0.05, 0.1, 0.07],
        &[1e6, 0.0, 0.0, 0.0, 0.0],
        None,
    )
    .unwrap();
    assert!((p.output.std_dev - p.gradient[0] * 1e6).abs() <= 1e-12 * p.output.std_dev);
    // near_limit: radius within 2 sd of 0.
    let w = lame_hoop_stress_u(ex(50e6), ex(0.0), m(0.05, 0.03), ex(0.1), ex(0.07)).unwrap();
    assert_eq!(w.warning.unwrap().kind, WarningKind::NearLimit);
    assert_eq!(w.warning.unwrap().input, "r_i");
    // Bad standard deviation and bad correlation.
    let bad = lame_hoop_stress_propagate(
        &[1e6, 0.0, 0.05, 0.1, 0.07],
        &[-1.0, 0.0, 0.0, 0.0, 0.0],
        None,
    );
    assert_eq!(bad, Err(UncertainError::BadStdDev { input: "p_i" }));
    let mut c = [[0.0; 5]; 5];
    for (i, row) in c.iter_mut().enumerate() {
        row[i] = 1.0;
    }
    c[0][1] = 2.0;
    c[1][0] = 2.0;
    let r = lame_hoop_stress_propagate(&[1e6, 0.0, 0.05, 0.1, 0.07], &[1.0; 5], Some(&c));
    assert!(matches!(
        r,
        Err(UncertainError::BadCorrelation {
            reason: "is not positive semidefinite"
        })
    ));
    c[0][1] = 0.5;
    let r = lame_hoop_stress_propagate(&[1e6, 0.0, 0.05, 0.1, 0.07], &[1.0; 5], Some(&c));
    assert!(matches!(
        r,
        Err(UncertainError::BadCorrelation {
            reason: "is not symmetric"
        })
    ));
}

#[test]
fn unavailable_where_there_is_no_derivative() {
    // p_i = p_o and closed ends: all three stresses are -p, von Mises and Tresca are 0 (a corner).
    let v = [10e6, 10e6, 0.05, 0.1, 0.3, 400e6];
    let plain = thick_cylinder_bore_check(v[0], v[1], v[2], v[3], v[4], v[5], EndCondition::Closed)
        .unwrap();
    assert!(plain.von_mises.abs() < 1e-6 && plain.safety_factor > 1e9);
    let sd = [1e3, 0.0, 0.0, 0.0, 0.0, 0.0];
    let r = thick_cylinder_bore_check_propagate(&v, &sd, None, EndCondition::Closed).unwrap();
    assert!(r.outputs.hoop.is_ok());
    // The von Mises stress is not exactly 0 in floating point here, so build an exact case:
    let v0 = [0.0, 0.0, 0.05, 0.1, 0.3, 400e6];
    let r = thick_cylinder_bore_check_propagate(&v0, &sd, None, EndCondition::Closed).unwrap();
    assert!(r.outputs.von_mises.is_err());
    assert!(r.outputs.safety_factor.is_err());
    assert!(r.outputs.tresca.is_err());
    assert!(r.outputs.radial.is_ok());
    // With exact inputs the outputs are given with a standard deviation of 0.
    let r =
        thick_cylinder_bore_check_propagate(&v0, &[0.0; 6], None, EndCondition::Closed).unwrap();
    assert_eq!(r.outputs.von_mises.unwrap().std_dev, 0.0);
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
    // 1. hoop stress with correlated pressures (rho = 0.6) and an uncertain radius.
    let v = [50e6, 20e6, 0.05, 0.1, 0.07];
    let sds = [1e6, 0.5e6, 2e-4, 2e-4, 1e-4];
    let mut c = [[0.0; 5]; 5];
    for (i, row) in c.iter_mut().enumerate() {
        row[i] = 1.0;
    }
    c[0][1] = 0.6;
    c[1][0] = 0.6;
    let p = lame_hoop_stress_propagate(&v, &sds, Some(&c)).unwrap();
    let mc = sample_sd(|g| {
        let z0 = g.normal();
        let z1 = 0.6 * z0 + 0.8 * g.normal();
        lame_hoop_stress(
            v[0] + sds[0] * z0,
            v[1] + sds[1] * z1,
            v[2] + sds[2] * g.normal(),
            v[3] + sds[3] * g.normal(),
            v[4] + sds[4] * g.normal(),
        )
        .unwrap()
    });
    assert!(
        (mc / p.output.std_dev - 1.0).abs() < 0.03,
        "{mc} {}",
        p.output.std_dev
    );
    // 2. interface pressure.
    let v = [5e-5, 0.02, 0.05, 0.1, 200e9, 0.3, 200e9, 0.3];
    let sds = [5e-6, 1e-4, 1e-4, 1e-4, 4e9, 0.01, 4e9, 0.01];
    let p = compound_cylinder_interface_pressure_propagate(&v, &sds, None).unwrap();
    let mc = sample_sd(|g| {
        let mut x = v;
        for i in 0..8 {
            x[i] += sds[i] * g.normal();
        }
        compound_cylinder_interface_pressure(x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7])
            .unwrap()
    });
    assert!(
        (mc / p.output.std_dev - 1.0).abs() < 0.03,
        "{mc} {}",
        p.output.std_dev
    );
    // 3. von Mises stress at the bore.
    let v = [50e6, 0.0, 0.05, 0.1, 0.3, 400e6];
    let sds = [2e6, 0.0, 1e-4, 1e-4, 0.01, 0.0];
    let p = thick_cylinder_bore_check_propagate(&v, &sds, None, EndCondition::Closed).unwrap();
    let mc = sample_sd(|g| {
        thick_cylinder_bore_check(
            v[0] + sds[0] * g.normal(),
            v[1],
            v[2] + sds[2] * g.normal(),
            v[3] + sds[3] * g.normal(),
            v[4] + sds[4] * g.normal(),
            v[5],
            EndCondition::Closed,
        )
        .unwrap()
        .von_mises
    });
    let sd = p.outputs.von_mises.unwrap().std_dev;
    assert!((mc / sd - 1.0).abs() < 0.03, "{mc} {sd}");
}
