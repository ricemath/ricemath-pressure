//! Property tests with a fixed seed: laws, symmetry and round trips. A failure gives the seed case.
//! The tolerance is a few units of the last place of `f64` (`2.2e-16`) for each operation; a result of
//! `libm` has an error below 1 ulp, so `1e-11` relative holds for a round trip that divides by a small
//! difference of at most 1e-2 of the sum.

#![expect(
    clippy::unwrap_used,
    clippy::panic,
    clippy::many_single_char_names,
    clippy::unreadable_literal,
    reason = "test code: the rules of src/ do not fit here"
)]

use ricemath_pressure::cylinder::*;
use ricemath_pressure::external::*;
use ricemath_pressure::limit::*;
use ricemath_pressure::piping::*;
use ricemath_pressure::thickness::*;
use ricemath_pressure::uncertain::{linear_from_log10, log10_from_linear};
use ricemath_pressure::*;

const CASES: u32 = 2000;

/// The xorshift64 generator. Each test has its own fixed seed.
struct Random(u64);

impl Random {
    /// A number in `low..high`.
    fn number(&mut self, low: f64, high: f64) -> f64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        let top = u32::try_from(self.0 >> 32).unwrap();
        low + (high - low) * f64::from(top) / 4_294_967_296.0
    }
}

/// Runs a law with `N` random numbers in the given limits.
fn law<const N: usize>(seed: u64, limits: [(f64, f64); N], check: impl Fn([f64; N])) {
    let mut random = Random(seed);
    for _ in 0..CASES {
        check(limits.map(|(low, high)| random.number(low, high)));
    }
}

fn close(what: &str, got: f64, want: f64, tolerance: f64) {
    assert!(
        (got - want).abs() <= tolerance * want.abs(),
        "{what}: {got:e}, not {want:e}"
    );
}

const WALL: [(f64, f64); 5] = [
    (1.0e6, 3.0e7),
    (1.0e4, 5.0e5),
    (0.05, 0.15),
    (0.2, 0.4),
    (0.16, 0.19),
];

#[test]
fn thickness_and_pressure_are_inverse_functions() {
    law(
        21,
        [(1.0e5, 1.0e7), (0.1, 2.0), (5.0e7, 2.0e8), (0.6, 1.0)],
        |[p, r, s, e]| {
            let t = cylinder_thickness_hoop(p, r, s, e).unwrap();
            close(
                "hoop",
                cylinder_pressure_hoop(t, r, s, e).unwrap(),
                p,
                1e-10,
            );
            let t = cylinder_thickness_axial(p, r, s, e).unwrap();
            close(
                "axial",
                cylinder_pressure_axial(t, r, s, e).unwrap(),
                p,
                1e-10,
            );
            let t = sphere_thickness(p, r, s, e).unwrap();
            close("sphere", sphere_pressure(t, r, s, e).unwrap(), p, 1e-10);
        },
    );
}

#[test]
fn a_wider_hoop_stress_scales_with_both_pressures() {
    law(33, WALL, |[p_i, p_o, r_i, r_o, r]| {
        let r = r_i + (r_o - r_i) * (r - 0.16) / 0.03;
        let a = lame_hoop_stress(p_i, p_o, r_i, r_o, r).unwrap();
        let b = lame_hoop_stress(2.0 * p_i, 2.0 * p_o, r_i, r_o, r).unwrap();
        close("hoop scale", b, 2.0 * a, 1e-12);
        let a = lame_radial_stress(p_i, p_o, r_i, r_o, r).unwrap();
        let b = lame_radial_stress(2.0 * p_i, 2.0 * p_o, r_i, r_o, r).unwrap();
        close("radial scale", b, 2.0 * a, 1e-12);
    });
}

#[test]
fn the_radial_stress_at_the_walls_is_minus_the_pressure() {
    law(34, WALL, |[p_i, p_o, r_i, r_o, _]| {
        let at_bore = lame_radial_stress(p_i, p_o, r_i, r_o, r_i).unwrap();
        close("bore", at_bore, -p_i, 1e-11);
        let at_rim = lame_radial_stress(p_i, p_o, r_i, r_o, r_o).unwrap();
        close("rim", at_rim, -p_o, 1e-11);
    });
}

#[test]
fn the_collapse_pressure_scales_with_the_modulus() {
    law(
        55,
        [(1.5e11, 2.2e11), (0.25, 0.33), (0.005, 0.02), (0.3, 0.6)],
        |[e, nu, t, d]| {
            let a = external_collapse_long(e, nu, t, d).unwrap();
            let b = external_collapse_long(3.0 * e, nu, t, d).unwrap();
            close("long", b, 3.0 * a, 1e-12);
        },
    );
}

#[test]
fn the_yield_pressures_scale_with_the_yield_strength() {
    law(
        77,
        [(0.05, 0.1), (0.15, 0.3), (2.0e8, 9.0e8)],
        |[r_i, r_o, sy]| {
            for criterion in [Criterion::Tresca, Criterion::VonMisesClosedEnds] {
                let a = full_yield_pressure(r_i, r_o, sy, criterion).unwrap();
                let b = full_yield_pressure(r_i, r_o, 2.0 * sy, criterion).unwrap();
                close("full yield", b, 2.0 * a, 1e-12);
            }
        },
    );
}

#[test]
fn a_pipe_thickness_and_its_pressure_are_inverse_functions() {
    law(
        88,
        [(1.0e5, 1.0e7), (0.1, 1.0), (5.0e7, 2.0e8)],
        |[p, d_o, s]| {
            let t = pipe_pressure_thickness(p, d_o, s).unwrap();
            close(
                "pipe",
                pipe_pressure_from_thickness(t, d_o, s).unwrap(),
                p,
                1e-10,
            );
        },
    );
}

#[test]
fn the_torsion_stress_is_odd_and_linear() {
    law(99, [(1.0e2, 1.0e5), (1.0e-5, 1.0e-3)], |[m, z]| {
        let a = pipe_torsion_stress(m, z).unwrap();
        close(
            "odd",
            pipe_torsion_stress(-m, z).unwrap().abs(),
            a.abs(),
            1e-15,
        );
        close(
            "linear",
            pipe_torsion_stress(4.0 * m, z).unwrap(),
            4.0 * a,
            1e-15,
        );
    });
}

#[test]
fn a_linear_value_and_its_log10_are_inverse_functions() {
    law(111, [(1.0e-6, 1.0e9), (0.0, 0.5)], |[v, rel]| {
        let m = log10_from_linear(v, v * rel).unwrap();
        let (back, low, high) = linear_from_log10(m);
        close("round trip", back, v, 1e-13);
        assert!(
            low <= back && back <= high,
            "the bounds order {low} {back} {high}"
        );
    });
}

#[test]
fn the_settings_text_gives_back_the_settings() {
    let text = Settings::DEFAULT.yaml().to_string();
    let again = Settings::from_yaml(&text).unwrap();
    assert_eq!(again.fingerprint(), Settings::DEFAULT.fingerprint());
}
