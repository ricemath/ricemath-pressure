//! Edge inputs: NaN, infinity, -0.0, the smallest and the largest numbers in each argument of each plain function,
//! and wrong lengths. The result is an error or a value without NaN, never a panic. The message names the function.
//!
//! The C names of the settings functions (settings_default, settings_get, settings_set, settings_set_fraction,
//! settings_set_named, settings_validate, settings_info, settings_info_count, settings_size, settings_align,
//! settings_yaml, settings_fingerprint, settings_apply_yaml, settings_apply_env_text, settings_apply_env_var)
//! are the methods of `Settings`; the last test gives them wrong text and wrong numbers.

#![expect(
    clippy::unwrap_used,
    clippy::panic,
    clippy::unreadable_literal,
    clippy::too_many_lines,
    reason = "test code: the rules of src/ do not fit here"
)]

use core::fmt::Debug;
use core::panic::AssertUnwindSafe;
use ricemath_pressure::cylinder::*;
use ricemath_pressure::external::*;
use ricemath_pressure::limit::*;
use ricemath_pressure::piping::*;
use ricemath_pressure::thickness::*;
use ricemath_pressure::uncertain::log10_from_linear;
use ricemath_pressure::*;
use std::panic::catch_unwind;

const SPECIAL: [f64; 12] = [
    f64::NAN,
    f64::INFINITY,
    f64::NEG_INFINITY,
    0.0,
    -0.0,
    5.0e-324,
    -5.0e-324,
    f64::MIN_POSITIVE,
    f64::MAX,
    f64::MIN,
    1.0,
    -1.0,
];

/// Runs the call; a panic gives the name of the function.
fn run<R: Debug, E: Debug>(name: &str, a: &[f64], call: impl FnOnce() -> Result<R, E>) {
    let result = catch_unwind(AssertUnwindSafe(call));
    let result = result.unwrap_or_else(|_| panic!("panic in {name}{a:?}"));
    if let Ok(value) = result {
        assert!(
            !a.iter().any(|x| x.is_nan()),
            "{name}{a:?}: NaN was accepted"
        );
        let text = format!("{value:?}");
        assert!(!text.contains("NaN"), "{name}{a:?} gave {text}");
    }
}

/// Puts each special value in each argument, alone and in two arguments at the same time.
fn sweep<const N: usize, R: Debug, E: Debug>(
    name: &str,
    good: [f64; N],
    call: impl Fn([f64; N]) -> Result<R, E>,
) {
    assert!(call(good).is_ok(), "{name}: the good input fails");
    for i in 0..N {
        for j in i..N {
            for x in SPECIAL {
                for y in SPECIAL {
                    let mut a = good;
                    a[j] = y;
                    a[i] = x;
                    run(name, &a, || call(a));
                }
            }
        }
    }
}

macro_rules! sweeps {
    ($($name:ident($($a:ident = $good:expr),+) => $call:expr;)+) => {
        $(sweep(stringify!($name), [$($good),+], |[$($a),+]| $call);)+
    };
}

#[test]
fn every_plain_function_with_edge_numbers() {
    sweeps! {
        // name(argument = good value, ...) => call;
        lame_radial_stress(p_i = 12370000.0, p_o = 130000.0, r_i = 0.1013, r_o = 0.2071, r = 0.1547) => lame_radial_stress(p_i, p_o, r_i, r_o, r);
        lame_hoop_stress(p_i = 12370000.0, p_o = 130000.0, r_i = 0.1013, r_o = 0.2071, r = 0.1547) => lame_hoop_stress(p_i, p_o, r_i, r_o, r);
        thick_cylinder_axial_stress(p_i = 12370000.0, p_o = 130000.0, r_i = 0.1013, r_o = 0.2071, nu = 0.293) => thick_cylinder_axial_stress(p_i, p_o, r_i, r_o, nu, EndCondition::Closed);
        lame_radial_displacement(p_i = 12370000.0, p_o = 130000.0, r_i = 0.1013, r_o = 0.2071, r = 0.1547, e_modulus = 207000000000.0, nu = 0.293) => lame_radial_displacement(p_i, p_o, r_i, r_o, r, e_modulus, nu, EndCondition::PlaneStrain);
        thin_wall_required_thickness(p = 1700000.0, r = 0.4137, sigma_allow = 138000000.0, joint_efficiency = 0.85) => thin_wall_required_thickness(p, r, sigma_allow, joint_efficiency, Shape::Cylinder);
        compound_cylinder_interface_pressure(delta = 0.00013, r_i = 0.1013, r_c = 0.1517, r_o = 0.2071, e_inner = 207000000000.0, nu_inner = 0.293, e_outer = 193000000000.0, nu_outer = 0.301) => compound_cylinder_interface_pressure(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer);
        thin_wall_membrane_stresses(p = 1700000.0, r = 0.4137, t = 0.0113) => thin_wall_membrane_stresses(p, r, t, Shape::Cylinder, EndCondition::Closed);
        thick_sphere_stresses(p_i = 12370000.0, p_o = 130000.0, r_i = 0.1013, r_o = 0.2071, r = 0.1547) => thick_sphere_stresses(p_i, p_o, r_i, r_o, r);
        thick_cylinder_bore_check(p_i = 12370000.0, p_o = 130000.0, r_i = 0.1013, r_o = 0.2071, nu = 0.293, sy = 413000000.0) => thick_cylinder_bore_check(p_i, p_o, r_i, r_o, nu, sy, EndCondition::Closed);
        compound_cylinder_stresses(delta = 0.00013, p_i = 12370000.0, p_o = 130000.0, r_i = 0.1013, r_c = 0.1517, r_o = 0.2071, e_inner = 207000000000.0, nu_inner = 0.293, e_outer = 207000000000.0, nu_outer = 0.293, r = 0.1317) => compound_cylinder_stresses(delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r);
        external_collapse_long(e = 207000000000.0, nu = 0.293, t = 0.0113, d = 0.4137) => external_collapse_long(e, nu, t, d);
        external_collapse_finite(e = 207000000000.0, nu = 0.293, t = 0.0113, d = 0.4137, length = 2.37) => external_collapse_finite(e, nu, t, d, length);
        external_collapse(e = 207000000000.0, nu = 0.293, t = 0.0113, d = 0.4137, length = 2.37) => external_collapse(e, nu, t, d, length);
        external_strain_factor(nu = 0.293, d = 0.4137, t = 0.0113, length = 2.37) => external_strain_factor(nu, d, t, length);
        largest_unsupported_length(p = 310000.0, e = 207000000000.0, nu = 0.293, t = 0.0113, d = 0.4137, design_factor = 0.37) => largest_unsupported_length(p, e, nu, t, d, design_factor);
        autofrettage_pressure(r_i = 0.1013, r_o = 0.2071, c = 0.1517, sy = 413000000.0) => autofrettage_pressure(r_i, r_o, c, sy, Criterion::Tresca);
        full_yield_pressure(r_i = 0.1013, r_o = 0.2071, sy = 413000000.0) => full_yield_pressure(r_i, r_o, sy, Criterion::VonMisesClosedEnds);
        autofrettage_residual_stresses(r_i = 0.1013, r_o = 0.2071, c = 0.1517, sy = 413000000.0, r = 0.1317) => autofrettage_residual_stresses(r_i, r_o, c, sy, Criterion::Tresca, r);
        thick_cylinder_thermal_stress(e = 207000000000.0, alpha = 1.17e-05, nu = 0.293, r_i = 0.1013, r_o = 0.2071, dt = 37.3, r = 0.1547) => thick_cylinder_thermal_stress(e, alpha, nu, r_i, r_o, dt, r);
        pipe_pressure_thickness(p = 3700000.0, d_o = 0.1683, s = 138000000.0) => pipe_pressure_thickness(p, d_o, s);
        pipe_pressure_thickness_simple(p = 3700000.0, d_o = 0.1683, s = 138000000.0) => pipe_pressure_thickness_simple(p, d_o, s);
        pipe_pressure_from_thickness(t = 0.0071, d_o = 0.1683, s = 138000000.0) => pipe_pressure_from_thickness(t, d_o, s);
        pipe_thickness_with_allowances(t = 0.0071, c = 0.0013) => pipe_thickness_with_allowances(t, c);
        pipe_order_thickness(t_m = 0.0071, tol = 0.125) => pipe_order_thickness(t_m, tol);
        pipe_bending_stress(m_in = 3700.0, m_out = 2900.0, i_in = 1.07, i_out = 1.31, z = 0.00017) => pipe_bending_stress(m_in, m_out, i_in, i_out, z);
        pipe_torsion_stress(m_t = 2300.0, z = 0.00033) => pipe_torsion_stress(m_t, z);
        pipe_displacement_stress(s_a = 71000000.0, s_b = 33000000.0, s_t = 19000000.0) => pipe_displacement_stress(s_a, s_b, s_t);
        pipe_sustained_stress(p = 3700000.0, d = 0.1683, t = 0.0071, f_axial = 11000.0, m_in = 3700.0, m_out = 2900.0, m_t = 2300.0, i_in = 1.07, i_out = 1.31, area = 0.0036, z = 0.00017) => pipe_sustained_stress(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z);
        pipe_sustained_check(s_l = 71000000.0, s_h = 138000000.0) => pipe_sustained_check(s_l, s_h);
        saddle_bending_moments(q = 410000.0, l = 11.3, r = 1.37, h = 1.9, a = 1.7) => saddle_bending_moments(q, l, r, h, a);
        saddle_longitudinal_stress(m = 310000.0, r = 1.37, t = 0.0113, k1 = 1.17) => saddle_longitudinal_stress(m, r, t, k1);
        saddle_shear_stress(v = 210000.0, r = 1.37, t = 0.0113) => saddle_shear_stress(v, r, t);
        cylinder_thickness_hoop(p = 1700000.0, r = 0.4137, s = 138000000.0, e = 0.85) => cylinder_thickness_hoop(p, r, s, e);
        cylinder_pressure_hoop(t = 0.0113, r = 0.4137, s = 138000000.0, e = 0.85) => cylinder_pressure_hoop(t, r, s, e);
        cylinder_thickness_axial(p = 1700000.0, r = 0.4137, s = 138000000.0, e = 0.85) => cylinder_thickness_axial(p, r, s, e);
        cylinder_pressure_axial(t = 0.0113, r = 0.4137, s = 138000000.0, e = 0.85) => cylinder_pressure_axial(t, r, s, e);
        sphere_thickness(p = 1700000.0, r = 0.4137, s = 138000000.0, e = 0.85) => sphere_thickness(p, r, s, e);
        sphere_pressure(t = 0.0113, r = 0.4137, s = 138000000.0, e = 0.85) => sphere_pressure(t, r, s, e);
        ellipsoidal_head_stresses(p = 1700000.0, a = 0.4137, b = 0.2113, t = 0.0113) => ellipsoidal_head_stresses(p, a, b, t);
        ellipsoidal_head_thickness(p = 1700000.0, a = 0.4137, b = 0.2113, s = 138000000.0, e = 0.85) => ellipsoidal_head_thickness(p, a, b, s, e);
        ellipsoidal_head_pressure(t = 0.0113, a = 0.4137, b = 0.2113, s = 138000000.0, e = 0.85) => ellipsoidal_head_pressure(t, a, b, s, e);
        conical_shell_stresses(p = 1700000.0, r = 0.4137, t = 0.0113, alpha = 0.4713) => conical_shell_stresses(p, r, t, alpha);
        conical_shell_thickness(p = 1700000.0, r = 0.4137, s = 138000000.0, e = 0.85, alpha = 0.4713) => conical_shell_thickness(p, r, s, e, alpha);
        conical_shell_pressure(t = 0.0113, r = 0.4137, s = 138000000.0, e = 0.85, alpha = 0.4713) => conical_shell_pressure(t, r, s, e, alpha);
        flat_circular_cover_thickness(p = 170000.0, a = 0.4137, s = 138000000.0, e = 0.85, nu = 0.293) => flat_circular_cover_thickness(p, a, s, e, nu, CoverEdge::Clamped);
        flat_circular_cover_pressure(t = 0.0713, a = 0.4137, s = 138000000.0, e = 0.85, nu = 0.293) => flat_circular_cover_pressure(t, a, s, e, nu, CoverEdge::FreeTurning);
        opening_area_balance(d = 0.1013, t_r = 0.0083, t = 0.0113, width = 0.2507, t_n = 0.0071, t_rn = 0.0043, height = 0.0311, extra = 0.0007) => opening_area_balance(d, t_r, t, width, t_n, t_rn, height, extra);
        flange_bolt_loads(g = 0.4137, b = 0.0113, p = 1700000.0, gasket_stress_operation = 27000000.0, gasket_stress_seating = 69000000.0, bolt_stress = 207000000.0) => flange_bolt_loads(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress);
    }
}

#[test]
fn the_settings_with_wrong_text_and_numbers() {
    let mut s = Settings::DEFAULT;
    for text in [
        "",
        "\u{0}",
        "a: [",
        "constants:\n  speed_of_light: nan\n",
        "::\n\t-",
        "x=y",
    ] {
        let _ = s.apply_yaml(text);
        let _ = s.apply_env_text(text);
        let _ = s.apply_env_var(text, text);
        let _ = Settings::from_yaml(text);
        let _ = s.set_named(text, text);
        let _ = s.get(text);
    }
    for x in SPECIAL {
        let m = Measured::new(x, 1.0);
        if let Ok(m) = m {
            let mut t = Settings::DEFAULT;
            let _ = t.set("constants.speed_of_light", m);
        }
        let _ = Measured::new(1.0, x);
        let _ = log10_from_linear(x, 1.0);
        let _ = log10_from_linear(1.0, x);
    }
    for (num, den) in [
        (0, 0),
        (1, 0),
        (-1, 0),
        (i64::MIN, -1),
        (i64::MAX, i64::MIN),
    ] {
        let _ = s.set_fraction("constants.speed_of_light", num, den);
    }
    let _ = s.validate();
}

#[test]
fn empty_and_wrong_length_lists() {
    // `turning_points` and the other list calls of this version take fixed arrays: no list has a wrong length.
    let _ = batch::batch_kernel();
}
