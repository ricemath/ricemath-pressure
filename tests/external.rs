//! Tests of the modules `external` and `limit`: fixtures of tools/oracle/external.py, the checks of the
//! task text, the uncertainty rules and a fixed-seed Monte Carlo test for each module.


type FixtureOutput = (Vec<f64>, Vec<(f64, Vec<f64>)>);
type FixtureCase = (String, String, Vec<f64>, Vec<(String, f64, Vec<f64>)>);

use ricemath_pressure::external::*;
use ricemath_pressure::limit::*;
use ricemath_pressure::{Error, Measured, UncertainError, WarningKind};
use std::fs;

fn crit(s: &str) -> Criterion {
    if s == "tresca" {
        Criterion::Tresca
    } else {
        Criterion::VonMisesClosedEnds
    }
}

/// Plain values, and (value, gradient) rows of the `_propagate` form, for one fixture group.
fn run(function: &str, opt: &str, x: &[f64]) -> FixtureOutput {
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
    match function {
        "external_collapse_long" => single!(
            external_collapse_long(x[0], x[1], x[2], x[3]),
            external_collapse_long_propagate(&arr!(4), &[0.0; 4], None)
        ),
        "external_collapse_finite" => single!(
            external_collapse_finite(x[0], x[1], x[2], x[3], x[4]),
            external_collapse_finite_propagate(&arr!(5), &[0.0; 5], None)
        ),
        "external_strain_factor" => single!(
            external_strain_factor(x[0], x[1], x[2], x[3]),
            external_strain_factor_propagate(&arr!(4), &[0.0; 4], None)
        ),
        "autofrettage_pressure" => single!(
            autofrettage_pressure(x[0], x[1], x[2], x[3], crit(opt)),
            autofrettage_pressure_propagate(&arr!(4), &[0.0; 4], None, crit(opt))
        ),
        "full_yield_pressure" => single!(
            full_yield_pressure(x[0], x[1], x[2], crit(opt)),
            full_yield_pressure_propagate(&arr!(3), &[0.0; 3], None, crit(opt))
        ),
        "autofrettage_residual_stresses" => {
            let q =
                autofrettage_residual_stresses(x[0], x[1], x[2], x[3], crit(opt), x[4]).unwrap();
            let p = autofrettage_residual_stresses_propagate(&arr!(5), &[0.0; 5], None, crit(opt))
                .unwrap();
            (
                vec![q.radial, q.hoop],
                vec![
                    (p.outputs.radial.unwrap().value, p.gradient[0].to_vec()),
                    (p.outputs.hoop.unwrap().value, p.gradient[1].to_vec()),
                ],
            )
        }
        "thick_cylinder_thermal_stress" => {
            let q =
                thick_cylinder_thermal_stress(x[0], x[1], x[2], x[3], x[4], x[5], x[6]).unwrap();
            let p = thick_cylinder_thermal_stress_propagate(&arr!(7), &[0.0; 7], None).unwrap();
            (
                vec![q.radial, q.hoop, q.axial],
                vec![
                    (p.outputs.radial.unwrap().value, p.gradient[0].to_vec()),
                    (p.outputs.hoop.unwrap().value, p.gradient[1].to_vec()),
                    (p.outputs.axial.unwrap().value, p.gradient[2].to_vec()),
                ],
            )
        }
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
fn fixtures_values_and_gradients() {
    // Read the manifest directory at run time: a compile-time env! path stays in a
    // cached test binary and points at a removed unpacked folder in the package test.
    let manifest = std::env::var("CARGO_MANIFEST_DIR").expect("cargo sets CARGO_MANIFEST_DIR");
    let text = fs::read_to_string(format!("{manifest}/tests/data/external.tsv")).unwrap();
    let rows: Vec<Vec<&str>> = text
        .lines()
        .skip(1)
        .map(|l| l.split('\t').collect())
        .collect();
    assert!(rows.len() >= 40);
    let names = ["radial", "hoop", "axial"];
    let mut i = 0;
    while i < rows.len() {
        let r = &rows[i];
        let n = rows[i..]
            .iter()
            .take_while(|q| q[0] == r[0] && q[1] == r[1] && q[2] == r[2])
            .count();
        let x: Vec<f64> = r[3].split(';').map(|v| v.parse().unwrap()).collect();
        let (plain, grads) = run(r[0], r[2], &x);
        assert_eq!(plain.len(), n, "{} {}", r[0], r[1]);
        for k in 0..n {
            let row = &rows[i + k];
            let what = format!("{} {} {}", row[0], row[1], row[4]);
            let reference: f64 = row[5].parse().unwrap();
            let scale = reference.abs();
            close(plain[k], reference, 1e-12 * scale, &what);
            assert_eq!(
                plain[k].to_bits(),
                grads[k].0.to_bits(),
                "{what}: same bits as the plain call"
            );
            let g: Vec<f64> = row[6].split(';').map(|v| v.parse().unwrap()).collect();
            let gmax = g.iter().fold(0.0_f64, |a, b| a.max(b.abs()));
            for (j, (got, want)) in grads[k].1.iter().zip(&g).enumerate() {
                close(*got, *want, 1e-9 * gmax, &format!("{what} d/dx{j}"));
            }
            let _ = names;
        }
        i += n;
    }
}

#[test]
fn task_text_values() {
    let a = external_collapse_long(200e9, 0.3, 0.01, 1.0).unwrap();
    assert!((a - 439_560.43956).abs() < 1e-4);
    let b = external_collapse_finite(200e9, 0.3, 0.01, 1.0, 1.0).unwrap();
    assert!((b - 5_439_524.60811).abs() < 1e-3);
    let c = external_collapse(200e9, 0.3, 0.01, 1.0, 1.0).unwrap();
    assert_eq!((c.pressure, c.governing), (b, CollapseMode::FiniteLength));
    let c = external_collapse(200e9, 0.3, 0.01, 1.0, 1e3).unwrap();
    assert_eq!((c.pressure, c.governing), (a, CollapseMode::LongTube));
    // r_o/r_i = 2
    let first = autofrettage_pressure(1.0, 2.0, 1.0, 1.0, Criterion::VonMisesClosedEnds).unwrap();
    assert!((first - 0.433_012_701_892).abs() < 1e-11);
    let full = autofrettage_pressure(1.0, 2.0, 2.0, 1.0, Criterion::VonMisesClosedEnds).unwrap();
    let f = full_yield_pressure(1.0, 2.0, 1.0, Criterion::VonMisesClosedEnds).unwrap();
    assert!((full - f).abs() < 1e-14);
}

#[test]
fn inverse_length_round_trip_and_any_length() {
    let (e, nu, t, d) = (200e9, 0.3, 0.01, 1.0);
    let q = 1.5e6;
    let LengthLimit::Length(l) = largest_unsupported_length(q / 2.0, e, nu, t, d, 2.0).unwrap()
    else {
        panic!("a length is expected")
    };
    let b = external_collapse_finite(e, nu, t, d, l).unwrap();
    assert!((b - q).abs() < 1e-6 * q);
    assert_eq!(
        largest_unsupported_length(1e3, e, nu, t, d, 2.0).unwrap(),
        LengthLimit::AnyLength
    );
    assert_eq!(
        largest_unsupported_length(0.0, e, nu, t, d, 2.0),
        Err(Error::OutOfRange { argument: "p" })
    );
}

#[test]
fn residual_stress_identities() {
    for opt in [Criterion::Tresca, Criterion::VonMisesClosedEnds] {
        let at = |r| autofrettage_residual_stresses(0.1, 0.2, 0.15, 300e6, opt, r).unwrap();
        assert!(at(0.1).radial.abs() < 1e-3 && at(0.2).radial.abs() < 1e-3);
        // force of the hoop stress over the wall (Simpson, 2 x 2000 steps)
        let (a, b, c) = (0.1, 0.15, 0.2);
        let simpson = |lo: f64, hi: f64| {
            let n = 2000;
            let h = (hi - lo) / f64::from(n);
            let mut s = at(lo).hoop + at(hi).hoop;
            for i in 1..n {
                s += at(lo + h * f64::from(i)).hoop * if i % 2 == 1 { 4.0 } else { 2.0 };
            }
            s * h / 3.0
        };
        let force = simpson(a, b) + simpson(b, c);
        assert!(force.abs() < 1e-3 * 300e6 * 0.1 * 1e-3, "force {force}");
        assert!(at(0.1).hoop < 0.0, "compressive residual at the bore");
        assert!(!at(0.1).bore_reyields);
    }
    // a thick wall (r_o/r_i = 4) with a full plastic zone yields again at the bore
    let s = autofrettage_residual_stresses(1.0, 4.0, 4.0, 1.0, Criterion::Tresca, 1.0).unwrap();
    assert!(s.bore_reyields);
}

#[test]
fn thermal_identities() {
    let at = |r| thick_cylinder_thermal_stress(200e9, 12e-6, 0.3, 0.1, 0.2, 50.0, r).unwrap();
    assert!(at(0.1).radial.abs() < 1e-3 && at(0.2).radial.abs() < 1e-3);
    for r in [0.1, 0.13, 0.17, 0.2] {
        let s = at(r);
        assert!((s.radial + s.hoop - s.axial).abs() < 1e-6 * s.axial.abs().max(1.0));
    }
}

#[test]
fn errors_and_ranges() {
    assert_eq!(
        external_collapse_long(0.0, 0.3, 0.01, 1.0),
        Err(Error::OutOfRange { argument: "e" })
    );
    assert_eq!(
        external_collapse_long(1.0, 0.7, 0.01, 1.0),
        Err(Error::OutOfRange { argument: "nu" })
    );
    assert_eq!(
        external_collapse_finite(200e9, 0.3, 0.01, 1.0, 0.001),
        Err(Error::OutOfRange { argument: "length" })
    );
    assert_eq!(
        autofrettage_pressure(1.0, 2.0, 2.5, 1.0, Criterion::Tresca),
        Err(Error::OutOfRange { argument: "c" })
    );
    assert_eq!(
        thick_cylinder_thermal_stress(1.0, 1.0, 0.3, 0.1, 0.2, 1.0, 0.3),
        Err(Error::OutOfRange { argument: "r" })
    );
    let m = Measured::new(1.0, -1.0);
    assert!(matches!(m, Err(UncertainError::BadStdDev { .. })));
}

#[test]
fn seam_gives_larger_deviation_and_warning() {
    // the two formulas meet near this length; the strain factor is continuous there
    let (nu, d, t) = (0.3, 1.0, 0.01);
    let mut lo = 0.5;
    let mut hi = 100.0;
    for _ in 0..200 {
        let mid = 0.5 * (lo + hi);
        if external_collapse(200e9, nu, t, d, mid).unwrap().governing == CollapseMode::FiniteLength
        {
            lo = mid;
        } else {
            hi = mid;
        }
    }
    let m = |v, s| Measured::new(v, s).unwrap();
    let r = external_strain_factor_u(m(nu, 0.0), m(d, 0.0), m(t, 0.0), m(lo, 0.5)).unwrap();
    assert_eq!(r.warning.unwrap().kind, WarningKind::NearLimit);
    let far = external_strain_factor_u(m(nu, 0.0), m(d, 0.0), m(t, 0.0), m(2.0, 0.001)).unwrap();
    assert!(far.warning.is_none() && far.std_dev > 0.0);
    // all exact: standard deviation 0
    let exact = external_strain_factor_u(m(nu, 0.0), m(d, 0.0), m(t, 0.0), m(2.0, 0.0)).unwrap();
    assert_eq!(exact.std_dev, 0.0);
}

/// A fixed-seed generator: the numbers are the same in every run.
struct Rng(u64);
impl Rng {
    fn unit(&mut self) -> f64 {
        self.0 = self
            .0
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        {
            let bits = self.0 >> 11;
            let high = u32::try_from(bits >> 32).unwrap();
            let low = u32::try_from(bits & u64::from(u32::MAX)).unwrap();
            (f64::from(high) * 4_294_967_296.0 + f64::from(low) + 0.5)
                / 9_007_199_254_740_992.0
        }
    }
    fn normal(&mut self) -> f64 {
        (-2.0 * self.unit().ln()).sqrt() * (2.0 * core::f64::consts::PI * self.unit()).cos()
    }
}

#[test]
fn monte_carlo_external() {
    let mut rng = Rng(12345);
    let (sd_t, sd_d) = (1e-4, 2e-3);
    let n = 20000;
    let (mut s, mut s2) = (0.0, 0.0);
    for _ in 0..n {
        let t = 0.01 + sd_t * rng.normal();
        let d = 1.0 + sd_d * rng.normal();
        let p = external_collapse_long(200e9, 0.3, t, d).unwrap();
        s += p;
        s2 += p * p;
    }
    let mean = s / f64::from(n);
    let sd = (s2 / f64::from(n) - mean * mean).sqrt();
    let u =
        external_collapse_long_propagate(&[200e9, 0.3, 0.01, 1.0], &[0.0, 0.0, sd_t, sd_d], None)
            .unwrap();
    assert!(
        (sd - u.output.std_dev).abs() < 0.03 * u.output.std_dev,
        "{sd} {}",
        u.output.std_dev
    );
}

#[test]
fn monte_carlo_limit_with_correlation() {
    let mut rng = Rng(777);
    let n = 20000;
    let rho = 0.6;
    let (sd_c, sd_s) = (0.01, 5e6);
    let (mut s, mut s2) = (0.0, 0.0);
    for _ in 0..n {
        let z1 = rng.normal();
        let z2 = rho * z1 + (1.0 - rho * rho).sqrt() * rng.normal();
        let p = autofrettage_pressure(
            1.0,
            2.0,
            1.5 + sd_c * z1,
            300e6 + sd_s * z2,
            Criterion::Tresca,
        )
        .unwrap();
        s += p;
        s2 += p * p;
    }
    let mean = s / f64::from(n);
    let sd = (s2 / f64::from(n) - mean * mean).sqrt();
    let corr = [
        [1.0, 0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [0.0, 0.0, 1.0, rho],
        [0.0, 0.0, rho, 1.0],
    ];
    let u = autofrettage_pressure_propagate(
        &[1.0, 2.0, 1.5, 300e6],
        &[0.0, 0.0, sd_c, sd_s],
        Some(&corr),
        Criterion::Tresca,
    )
    .unwrap();
    assert!(
        (sd - u.output.std_dev).abs() < 0.03 * u.output.std_dev,
        "{sd} {}",
        u.output.std_dev
    );
    let bad = [
        [1.0, 0.5, 0.0, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [0.0, 0.0, 1.0, 0.0],
        [0.0, 0.0, 0.0, 1.0],
    ];
    assert!(matches!(
        autofrettage_pressure_propagate(
            &[1.0, 2.0, 1.5, 3e8],
            &[0.0; 4],
            Some(&bad),
            Criterion::Tresca
        ),
        Err(UncertainError::BadCorrelation { .. })
    ));
}

#[test]
fn collapse_u_value_is_plain_and_matches_derivative() {
    let m = |v, s| Measured::new(v, s).unwrap();
    for length in [1.0, 1_000.0] {
        let plain = external_collapse(200e9, 0.3, 0.01, 1.0, length).unwrap();
        let r = external_collapse_u(
            m(200e9, 1e9),
            m(0.3, 0.0),
            m(0.01, 1e-4),
            m(1.0, 0.0),
            m(length, 0.0),
        )
        .unwrap();
        assert_eq!(r.pressure.value.to_bits(), plain.pressure.to_bits());
        assert_eq!(r.governing, plain.governing);
        // analytic slope by central difference of the plain function, relative 1e-6
        let h = 1e-6;
        let dt = (external_collapse(200e9, 0.3, 0.01 + h * 0.01, 1.0, length)
            .unwrap()
            .pressure
            - external_collapse(200e9, 0.3, 0.01 - h * 0.01, 1.0, length)
                .unwrap()
                .pressure)
            / (2.0 * h * 0.01);
        let de = plain.pressure / 200e9;
        let want = libm_hypot(dt * 1e-4, de * 1e9);
        assert!(
            (r.pressure.std_dev - want).abs() <= 1e-6 * want,
            "{} {}",
            r.pressure.std_dev,
            want
        );
    }
    assert!(
        external_collapse_u(
            m(200e9, 0.0),
            m(0.3, 0.0),
            m(0.01, 0.0),
            m(1.0, 0.0),
            m(1.0, 0.0)
        )
        .is_ok()
    );
}

fn libm_hypot(a: f64, b: f64) -> f64 {
    a.hypot(b)
}

#[test]
fn length_limit_u_value_is_plain_and_matches_derivative() {
    let m = |v, s| Measured::new(v, s).unwrap();
    let args = (1e6, 200e9, 0.3, 0.01, 1.0, 2.0);
    let LengthLimit::Length(l) =
        largest_unsupported_length(args.0, args.1, args.2, args.3, args.4, args.5).unwrap()
    else {
        panic!("a length is expected")
    };
    let r = largest_unsupported_length_u(
        m(args.0, 1e4),
        m(args.1, 0.0),
        m(args.2, 0.0),
        m(args.3, 1e-4),
        m(args.4, 0.0),
        m(args.5, 0.0),
    )
    .unwrap();
    let LengthLimitU::Length(u) = r else {
        panic!("a length is expected")
    };
    assert_eq!(u.value.to_bits(), l.to_bits());
    let f = |p: f64, t: f64| match largest_unsupported_length(p, args.1, args.2, t, args.4, args.5)
        .unwrap()
    {
        LengthLimit::Length(x) => x,
        LengthLimit::AnyLength => f64::NAN,
    };
    let (hp, ht) = (1e-4 * args.0, 1e-4 * args.3);
    let dp = (f(args.0 + hp, args.3) - f(args.0 - hp, args.3)) / (2.0 * hp);
    let dt = (f(args.0, args.3 + ht) - f(args.0, args.3 - ht)) / (2.0 * ht);
    let want = (dp * 1e4).hypot(dt * 1e-4);
    assert!(
        (u.std_dev - want).abs() <= 1e-6 * want,
        "{} {}",
        u.std_dev,
        want
    );
    // class: any length
    let any = largest_unsupported_length_u(
        m(1.0, 0.1),
        m(args.1, 0.0),
        m(args.2, 0.0),
        m(args.3, 0.0),
        m(args.4, 0.0),
        m(args.5, 0.0),
    )
    .unwrap();
    assert_eq!(any, LengthLimitU::AnyLength);
    assert!(
        largest_unsupported_length_u(
            m(-1.0, 0.0),
            m(args.1, 0.0),
            m(args.2, 0.0),
            m(args.3, 0.0),
            m(args.4, 0.0),
            m(args.5, 0.0)
        )
        .is_err()
    );
}
