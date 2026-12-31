//! Tests of the module `piping`: fixtures of tools/oracle/piping.py, the checks of the task text,
//! the uncertainty rules and a fixed-seed Monte Carlo test.

type FixtureOutput = (Vec<f64>, Vec<(f64, Vec<f64>)>);
type FixtureCase = (String, String, Vec<f64>, Vec<(String, f64, Vec<f64>)>);

use ricemath_pressure::piping::*;
use ricemath_pressure::{Error, Measured, UncertainError, WarningKind};

fn run(function: &str, x: &[f64]) -> FixtureOutput {
    match function {
        "pipe_pressure_thickness"
        | "pipe_pressure_thickness_simple"
        | "pipe_pressure_from_thickness" => run_group_0(function, x),
        "pipe_thickness_with_allowances" | "pipe_order_thickness" | "pipe_bending_stress" => {
            run_group_1(function, x)
        }
        "pipe_torsion_stress" | "pipe_displacement_stress" | "pipe_sustained_stress" => {
            run_group_2(function, x)
        }
        "pipe_sustained_check" | "saddle_bending_moments" | "saddle_longitudinal_stress" => {
            run_group_3(function, x)
        }
        "saddle_shear_stress" => run_group_4(function, x),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_0(function: &str, x: &[f64]) -> FixtureOutput {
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
    match function {
        "pipe_pressure_thickness" => single!(
            pipe_pressure_thickness(x[0], x[1], x[2]),
            pipe_pressure_thickness_propagate(&arr!(3), &[0.0; 3], None)
        ),
        "pipe_pressure_thickness_simple" => single!(
            pipe_pressure_thickness_simple(x[0], x[1], x[2]),
            pipe_pressure_thickness_simple_propagate(&arr!(3), &[0.0; 3], None)
        ),
        "pipe_pressure_from_thickness" => single!(
            pipe_pressure_from_thickness(x[0], x[1], x[2]),
            pipe_pressure_from_thickness_propagate(&arr!(3), &[0.0; 3], None)
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_1(function: &str, x: &[f64]) -> FixtureOutput {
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
    match function {
        "pipe_thickness_with_allowances" => single!(
            pipe_thickness_with_allowances(x[0], x[1]),
            pipe_thickness_with_allowances_propagate(&arr!(2), &[0.0; 2], None)
        ),
        "pipe_order_thickness" => single!(
            pipe_order_thickness(x[0], x[1]),
            pipe_order_thickness_propagate(&arr!(2), &[0.0; 2], None)
        ),
        "pipe_bending_stress" => single!(
            pipe_bending_stress(x[0], x[1], x[2], x[3], x[4]),
            pipe_bending_stress_propagate(&arr!(5), &[0.0; 5], None)
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_2(function: &str, x: &[f64]) -> FixtureOutput {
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
    match function {
        "pipe_torsion_stress" => single!(
            pipe_torsion_stress(x[0], x[1]),
            pipe_torsion_stress_propagate(&arr!(2), &[0.0; 2], None)
        ),
        "pipe_displacement_stress" => single!(
            pipe_displacement_stress(x[0], x[1], x[2]),
            pipe_displacement_stress_propagate(&arr!(3), &[0.0; 3], None)
        ),
        "pipe_sustained_stress" => single!(
            pipe_sustained_stress(
                x[0], x[1], x[2], x[3], x[4], x[5], x[6], x[7], x[8], x[9], x[10]
            ),
            pipe_sustained_stress_propagate(&arr!(11), &[0.0; 11], None)
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_3(function: &str, x: &[f64]) -> FixtureOutput {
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
    match function {
        "pipe_sustained_check" => multi!(
            pipe_sustained_check(x[0], x[1]),
            pipe_sustained_check_propagate(&arr!(2), &[0.0; 2], None),
            [ratio, margin]
        ),
        "saddle_bending_moments" => multi!(
            saddle_bending_moments(x[0], x[1], x[2], x[3], x[4]),
            saddle_bending_moments_propagate(&arr!(5), &[0.0; 5], None),
            [midspan, saddle]
        ),
        "saddle_longitudinal_stress" => single!(
            saddle_longitudinal_stress(x[0], x[1], x[2], x[3]),
            saddle_longitudinal_stress_propagate(&arr!(4), &[0.0; 4], None)
        ),
        other => panic!("unknown function {other}"),
    }
}

fn run_group_4(function: &str, x: &[f64]) -> FixtureOutput {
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
    match function {
        "saddle_shear_stress" => single!(
            saddle_shear_stress(x[0], x[1], x[2]),
            saddle_shear_stress_propagate(&arr!(3), &[0.0; 3], None)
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
    let text = std::fs::read_to_string("tests/data/piping.tsv").unwrap();
    let mut cases: Vec<(String, Vec<f64>, Vec<(String, f64, Vec<f64>)>)> = vec![];
    for line in text.lines().skip(1) {
        let c: Vec<&str> = line.split('\t').collect();
        let x: Vec<f64> = c[3].split(';').map(|v| v.parse().unwrap()).collect();
        let g: Vec<f64> = c[6].split(';').map(|v| v.parse().unwrap()).collect();
        let key = format!("{}|{}", c[0], c[1]);
        let row = (c[4].to_string(), c[5].parse().unwrap(), g);
        if let Some(last) = cases.last_mut() {
            if last.0 == key {
                last.2.push(row);
                continue;
            }
        }
        cases.push((key, x, vec![row]));
    }
    assert!(cases.len() >= 20);
    let mut names = std::collections::BTreeSet::new();
    for (key, x, rows) in cases {
        let function = key.split('|').next().unwrap().to_string();
        names.insert(function.clone());
        let (plain, got) = run(&function, &x);
        assert_eq!(got.len(), rows.len(), "{key}");
        for (k, (name, value, grad)) in rows.iter().enumerate() {
            close(plain[k], *value, 0.0, &format!("{key} {name} plain"));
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
    assert_eq!(names.len(), 13, "each function has a fixture");
}

#[test]
fn planner_numbers() {
    let t = pipe_pressure_thickness(5e6, 0.219_1, 138e6).unwrap();
    assert!((t - 3.899_834_027_91e-3).abs() < 1e-12);
    let t = pipe_pressure_thickness_simple(5e6, 0.219_1, 138e6).unwrap();
    assert!((t - 3.969_202_898_55e-3).abs() < 1e-12);
    let m = saddle_bending_moments(100e3, 10.0, 1.0, 0.5, 1.0).unwrap();
    assert!((m.midspan - 137_890.625).abs() < 1e-8);
    assert!((m.saddle + 12_109.375).abs() < 1e-8);
}

#[test]
fn beam_limit_of_the_moments() {
    // h = 0 and r = 0: a beam with two overhangs and the even load 2 q / l.
    let (q, l, a) = (100e3, 10.0, 1.5);
    let m = saddle_bending_moments(q, l, 0.0, 0.0, a).unwrap();
    assert!((m.midspan - (q * l / 4.0 - q * a)).abs() < 1e-8);
    assert!((m.saddle + q * a * a / l).abs() < 1e-8);
    // a = 0 is allowed and gives a finite saddle moment.
    assert!(
        saddle_bending_moments(q, l, 1.0, 0.5, 0.0)
            .unwrap()
            .saddle
            .is_finite()
    );
}

#[test]
fn equal_factors_give_i_m_over_z() {
    let s = pipe_bending_stress(3_000.0, 4_000.0, 1.7, 1.7, 2e-4).unwrap();
    assert!((s - 1.7 * 5_000.0 / 2e-4).abs() < 1e-6);
    // Without pressure, force and torsion the sustained stress is the bending stress.
    let b = pipe_bending_stress(3_000.0, 4_000.0, 1.0, 1.0, 2e-4).unwrap();
    let s = pipe_sustained_stress(
        0.0, 0.2, 0.01, 0.0, 3_000.0, 4_000.0, 0.0, 1.0, 1.0, 5e-3, 2e-4,
    )
    .unwrap();
    assert!((s - b).abs() < 1e-6);
}

#[test]
fn inverse_and_simple_form() {
    for p in [1e3, 5e6, 50e6, 130e6] {
        let t = pipe_pressure_thickness(p, 0.219_1, 138e6).unwrap();
        let q = pipe_pressure_from_thickness(t, 0.219_1, 138e6).unwrap();
        assert!((q / p - 1.0).abs() < 1e-12, "{p}");
        let simple = pipe_pressure_thickness_simple(p, 0.219_1, 138e6).unwrap();
        assert!(simple > t);
    }
    // relative error of the simple form is about p / (2 s) for a small p / s
    let (p, s) = (1e5, 138e6);
    let e = pipe_pressure_thickness_simple(p, 0.2, s).unwrap()
        / pipe_pressure_thickness(p, 0.2, s).unwrap()
        - 1.0;
    assert!((e / (p / (2.0 * s)) - 1.0).abs() < 1e-3);
    assert_eq!(pipe_pressure_thickness(0.0, 0.2, s).unwrap(), 0.0);
}

#[test]
fn allowances_and_mill_tolerance() {
    assert_eq!(
        pipe_thickness_with_allowances(3e-3, 1e-3).unwrap(),
        3e-3 + 1e-3
    );
    assert_eq!(pipe_order_thickness(7e-3, 0.0).unwrap(), 7e-3);
    assert!((pipe_order_thickness(7e-3, 0.125).unwrap() - 8e-3).abs() < 1e-15);
}

#[test]
fn check_values() {
    let c = pipe_sustained_check(150e6, 120e6).unwrap();
    assert!(c.ratio > 1.0 && c.margin < 0.0);
}

#[test]
fn errors_for_arguments_out_of_range() {
    let e = |a: &'static str| Err::<f64, _>(Error::OutOfRange { argument: a });
    assert_eq!(pipe_pressure_thickness(138e6, 0.2, 138e6), e("p"));
    assert_eq!(pipe_pressure_thickness(-1.0, 0.2, 138e6), e("p"));
    assert_eq!(pipe_pressure_thickness(1.0, 0.0, 138e6), e("d_o"));
    assert_eq!(pipe_pressure_thickness(1.0, 0.2, f64::NAN), e("s"));
    assert_eq!(pipe_pressure_from_thickness(0.1, 0.2, 1e8), e("t"));
    assert_eq!(pipe_thickness_with_allowances(1.0, -1.0), e("c"));
    assert_eq!(pipe_order_thickness(1.0, 1.0), e("tol"));
    assert_eq!(pipe_bending_stress(1.0, 1.0, 1.0, 1.0, 0.0), e("z"));
    assert_eq!(
        pipe_bending_stress(f64::INFINITY, 1.0, 1.0, 1.0, 1.0),
        e("m_in")
    );
    assert_eq!(pipe_torsion_stress(1.0, -1.0), e("z"));
    assert_eq!(pipe_displacement_stress(1.0, -1.0, 0.0), e("s_b"));
    assert_eq!(
        pipe_sustained_stress(1e6, 0.02, 0.01, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1e-3, 1e-5),
        e("t")
    );
    assert!(pipe_sustained_check(1.0, 0.0).is_err());
    assert!(saddle_bending_moments(1.0, 10.0, 1.0, 0.5, 6.0).is_err());
    assert!(saddle_bending_moments(1.0, 0.0, 1.0, 0.5, 0.0).is_err());
    assert_eq!(saddle_longitudinal_stress(1.0, 1.0, 0.01, 0.0), e("k1"));
    assert_eq!(saddle_shear_stress(1.0, 0.0, 0.01), e("r"));
}

fn m(v: f64, s: f64) -> Measured<f64> {
    Measured::new(v, s).unwrap()
}

#[test]
fn u_form_equals_plain_and_has_warnings() {
    let u = pipe_pressure_thickness_u(m(5e6, 0.0), m(0.219_1, 0.0), m(138e6, 0.0)).unwrap();
    assert_eq!(
        u.value.to_bits(),
        pipe_pressure_thickness(5e6, 0.219_1, 138e6)
            .unwrap()
            .to_bits()
    );
    assert_eq!(u.std_dev, 0.0);
    assert!(u.warning.is_none());
    let u = pipe_pressure_thickness_u(m(5e6, 1e5), m(0.219_1, 1e-4), m(138e6, 5e6)).unwrap();
    assert!(u.std_dev > 0.0 && u.warning.is_none());
    // p near the lower limit 0: the -2 sd point leaves the range
    let u = pipe_pressure_thickness_u(m(1e6, 6e5), m(0.219_1, 0.0), m(138e6, 0.0)).unwrap();
    assert_eq!(u.warning.unwrap().kind, WarningKind::NearLimit);
    assert_eq!(u.warning.unwrap().input, "p");
    assert_eq!(
        pipe_pressure_thickness_propagate(&[5e6, 0.2, 138e6], &[-1.0, 0.0, 0.0], None),
        Err(UncertainError::BadStdDev { input: "p" })
    );
}

#[test]
fn unavailable_at_a_zero_square_root() {
    let r = pipe_bending_stress_u(
        m(0.0, 10.0),
        m(0.0, 0.0),
        m(1.0, 0.0),
        m(1.0, 0.0),
        m(1e-4, 0.0),
    );
    assert!(matches!(r, Err(UncertainError::Unavailable(_))));
    let r = pipe_bending_stress_u(
        m(0.0, 0.0),
        m(0.0, 0.0),
        m(1.0, 0.0),
        m(1.0, 0.0),
        m(1e-4, 0.0),
    )
    .unwrap();
    assert_eq!((r.value, r.std_dev), (0.0, 0.0));
    let r = pipe_displacement_stress_u(m(0.0, 1e5), m(1e7, 0.0), m(1e6, 0.0));
    assert!(matches!(r, Err(UncertainError::Unavailable(_))));
}

#[test]
fn correlation_is_checked() {
    let bad = [[1.0, 0.5], [0.4, 1.0]];
    assert!(matches!(
        pipe_torsion_stress_propagate(&[1.0, 1e-4], &[0.1, 1e-6], Some(&bad)),
        Err(UncertainError::BadCorrelation { .. })
    ));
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
fn monte_carlo_matches_the_propagated_standard_deviation() {
    // pipe wall thickness: independent inputs
    let (v, sd) = ([5e6, 0.219_1, 138e6], [2e5, 1e-3, 4e6]);
    let u = pipe_pressure_thickness_propagate(&v, &sd, None)
        .unwrap()
        .output
        .std_dev;
    let mc = sample_sd(|r| {
        pipe_pressure_thickness(
            v[0] + sd[0] * r.normal(),
            v[1] + sd[1] * r.normal(),
            v[2] + sd[2] * r.normal(),
        )
        .unwrap()
    });
    assert!((mc / u - 1.0).abs() < 0.03, "{mc} {u}");

    // saddle moment at midspan: independent inputs
    let (v, sd) = ([1e5, 10.0, 1.0, 0.5, 1.0], [5e3, 0.05, 0.01, 0.01, 0.02]);
    let p = saddle_bending_moments_propagate(&v, &sd, None).unwrap();
    let u = p.outputs.midspan.unwrap().std_dev;
    let mc = sample_sd(|r| {
        saddle_bending_moments(
            v[0] + sd[0] * r.normal(),
            v[1] + sd[1] * r.normal(),
            v[2] + sd[2] * r.normal(),
            v[3] + sd[3] * r.normal(),
            v[4] + sd[4] * r.normal(),
        )
        .unwrap()
        .midspan
    });
    assert!((mc / u - 1.0).abs() < 0.03, "{mc} {u}");

    // sustained stress with correlated moments (correlation 0.6 between m_in and m_out)
    let v = [
        5e6, 0.219_1, 8e-3, 1e4, 3e3, 2e3, 1_500.0, 1.9, 1.3, 5.2e-3, 2.4e-4,
    ];
    let mut sd = [0.0; 11];
    sd[4] = 300.0;
    sd[5] = 200.0;
    let mut c = [[0.0; 11]; 11];
    for (i, row) in c.iter_mut().enumerate() {
        row[i] = 1.0;
    }
    c[4][5] = 0.6;
    c[5][4] = 0.6;
    let u = pipe_sustained_stress_propagate(&v, &sd, Some(&c))
        .unwrap()
        .output
        .std_dev;
    let mc = sample_sd(|r| {
        let z1 = r.normal();
        let z2 = 0.6 * z1 + 0.8 * r.normal();
        pipe_sustained_stress(
            v[0],
            v[1],
            v[2],
            v[3],
            v[4] + sd[4] * z1,
            v[5] + sd[5] * z2,
            v[6],
            v[7],
            v[8],
            v[9],
            v[10],
        )
        .unwrap()
    });
    assert!((mc / u - 1.0).abs() < 0.03, "{mc} {u}");
}
