//! The plain calls and their results do not change: `tests/data/plain_api.tsv` has each call and its result.
//! `{:?}` of a float is the shortest text that gives the same bits. The gate runs this test on x86-64 and on
//! ARM64, so the file also proves the same bits on both. After a wanted change run it with `WRITE_PINS=1`.
//!
//! The C functions of the settings (settings_default, settings_get, settings_set, settings_set_fraction,
//! settings_set_named, settings_validate, settings_info, settings_info_count, settings_size, settings_align,
//! settings_yaml, settings_fingerprint, settings_apply_yaml, settings_apply_env_text, settings_apply_env_var)
//! are the methods of `Settings`; the pins use `Settings::DEFAULT`, `get`, `info`, `yaml` and `fingerprint`.
//! The kernel name of the batch calls changes with the processor, so no pin has it.

#![expect(
    clippy::unwrap_used,
    clippy::unreadable_literal,
    clippy::too_many_lines,
    reason = "test code: the rules of src/ do not fit here"
)]

use core::fmt::Debug;
use ricemath_pressure::cylinder::*;
use ricemath_pressure::external::*;
use ricemath_pressure::limit::*;
use ricemath_pressure::piping::*;
use ricemath_pressure::thickness::*;
use ricemath_pressure::uncertain::{linear_from_log10, log10_from_linear};
use ricemath_pressure::*;
use std::collections::BTreeMap;

/// The call as text, and its result. A buffer that the call fills is a part of the result.
macro_rules! pins {
    ($($call:expr;)+) => { [$((stringify!($call), text(&$call))),+] };
}

fn text(value: &impl Debug) -> String {
    format!("{value:?}")
}

fn table(text: &str) -> BTreeMap<String, String> {
    text.lines()
        .filter_map(|line| line.split_once('\t'))
        .map(|(call, result)| (call.to_string(), result.to_string()))
        .collect()
}

/// The calls of `old` that are absent or have another result in `new`. A new call is not a change.
fn changes(old: &str, new: &str) -> Vec<String> {
    let new = table(new);
    table(old)
        .into_iter()
        .filter(|(call, result)| new.get(call) != Some(result))
        .map(|(call, result)| format!("{call}: was {result}, is {:?}", new.get(&call)))
        .collect()
}

fn first_calls() -> Vec<(&'static str, String)> {
    pins! {
        lame_radial_stress(12370000.0, 130000.0, 0.1013, 0.2071, 0.1547);
        lame_hoop_stress(12370000.0, 130000.0, 0.1013, 0.2071, 0.1547);
        thick_cylinder_axial_stress(12370000.0, 130000.0, 0.1013, 0.2071, 0.293, EndCondition::Closed);
        lame_radial_displacement(12370000.0, 130000.0, 0.1013, 0.2071, 0.1547, 207000000000.0, 0.293, EndCondition::PlaneStrain);
        thin_wall_required_thickness(1700000.0, 0.4137, 138000000.0, 0.85, Shape::Cylinder);
        compound_cylinder_interface_pressure(0.00013, 0.1013, 0.1517, 0.2071, 207000000000.0, 0.293, 193000000000.0, 0.301);
        thin_wall_membrane_stresses(1700000.0, 0.4137, 0.0113, Shape::Cylinder, EndCondition::Closed);
        thick_sphere_stresses(12370000.0, 130000.0, 0.1013, 0.2071, 0.1547);
        thick_cylinder_bore_check(12370000.0, 130000.0, 0.1013, 0.2071, 0.293, 413000000.0, EndCondition::Closed);
        compound_cylinder_stresses(0.00013, 12370000.0, 130000.0, 0.1013, 0.1517, 0.2071, 207000000000.0, 0.293, 207000000000.0, 0.293, 0.1317);
        external_collapse_long(207000000000.0, 0.293, 0.0113, 0.4137);
        external_collapse_finite(207000000000.0, 0.293, 0.0113, 0.4137, 2.37);
        external_collapse(207000000000.0, 0.293, 0.0113, 0.4137, 2.37);
        external_strain_factor(0.293, 0.4137, 0.0113, 2.37);
        largest_unsupported_length(310000.0, 207000000000.0, 0.293, 0.0113, 0.4137, 0.37);
        autofrettage_pressure(0.1013, 0.2071, 0.1517, 413000000.0, Criterion::Tresca);
        full_yield_pressure(0.1013, 0.2071, 413000000.0, Criterion::VonMisesClosedEnds);
        autofrettage_residual_stresses(0.1013, 0.2071, 0.1517, 413000000.0, Criterion::Tresca, 0.1317);
        thick_cylinder_thermal_stress(207000000000.0, 1.17e-05, 0.293, 0.1013, 0.2071, 37.3, 0.1547);
        pipe_pressure_thickness(3700000.0, 0.1683, 138000000.0);
        pipe_pressure_thickness_simple(3700000.0, 0.1683, 138000000.0);
        pipe_pressure_from_thickness(0.0071, 0.1683, 138000000.0);
        pipe_thickness_with_allowances(0.0071, 0.0013);
        pipe_order_thickness(0.0071, 0.125);
        pipe_bending_stress(3700.0, 2900.0, 1.07, 1.31, 0.00017);
    }
    .to_vec()
}

fn other_calls() -> Vec<(&'static str, String)> {
    pins! {
        pipe_torsion_stress(2300.0, 0.00033);
        pipe_displacement_stress(71000000.0, 33000000.0, 19000000.0);
        pipe_sustained_stress(3700000.0, 0.1683, 0.0071, 11000.0, 3700.0, 2900.0, 2300.0, 1.07, 1.31, 0.0036, 0.00017);
        pipe_sustained_check(71000000.0, 138000000.0);
        saddle_bending_moments(410000.0, 11.3, 1.37, 1.9, 1.7);
        saddle_longitudinal_stress(310000.0, 1.37, 0.0113, 1.17);
        saddle_shear_stress(210000.0, 1.37, 0.0113);
        cylinder_thickness_hoop(1700000.0, 0.4137, 138000000.0, 0.85);
        cylinder_pressure_hoop(0.0113, 0.4137, 138000000.0, 0.85);
        cylinder_thickness_axial(1700000.0, 0.4137, 138000000.0, 0.85);
        cylinder_pressure_axial(0.0113, 0.4137, 138000000.0, 0.85);
        sphere_thickness(1700000.0, 0.4137, 138000000.0, 0.85);
        sphere_pressure(0.0113, 0.4137, 138000000.0, 0.85);
        ellipsoidal_head_stresses(1700000.0, 0.4137, 0.2113, 0.0113);
        ellipsoidal_head_thickness(1700000.0, 0.4137, 0.2113, 138000000.0, 0.85);
        ellipsoidal_head_pressure(0.0113, 0.4137, 0.2113, 138000000.0, 0.85);
        conical_shell_stresses(1700000.0, 0.4137, 0.0113, 0.4713);
        conical_shell_thickness(1700000.0, 0.4137, 138000000.0, 0.85, 0.4713);
        conical_shell_pressure(0.0113, 0.4137, 138000000.0, 0.85, 0.4713);
        flat_circular_cover_thickness(170000.0, 0.4137, 138000000.0, 0.85, 0.293, CoverEdge::Clamped);
        flat_circular_cover_pressure(0.0713, 0.4137, 138000000.0, 0.85, 0.293, CoverEdge::FreeTurning);
        opening_area_balance(0.1013, 0.0083, 0.0113, 0.2507, 0.0071, 0.0043, 0.0311, 0.0007);
        flange_bolt_loads(0.4137, 0.0113, 1700000.0, 27000000.0, 69000000.0, 207000000.0);
    }
    .to_vec()
}

fn settings_calls() -> Vec<(&'static str, String)> {
    pins! {
        Settings::DEFAULT.fingerprint();
        Settings::DEFAULT.get("constants.speed_of_light");
        Settings::info().len();
        Settings::DEFAULT.yaml().to_string();
        linear_from_log10(Measured::new(2.3717, 0.0313).unwrap());
        log10_from_linear(137.3, 4.1);
    }
    .to_vec()
}

fn calls() -> String {
    let mut out = String::new();
    for (call, result) in [first_calls(), other_calls(), settings_calls()].concat() {
        let call: Vec<&str> = call.split_whitespace().collect();
        out += &(call.join(" ") + "\t" + &result + "\n");
    }
    out
}

#[test]
fn the_plain_calls_and_their_bits_are_unchanged() {
    let path = "tests/data/plain_api.tsv"; // a test runs in the folder of the manifest
    if std::env::var_os("WRITE_PINS").is_some() {
        std::fs::write(path, calls()).unwrap();
    }
    let changed = changes(&std::fs::read_to_string(path).unwrap(), &calls());
    assert!(changed.is_empty(), "{}", changed.join("\n"));
}

#[test]
fn a_changed_or_absent_call_is_named() {
    assert_eq!(
        changes("f(1.0)\t2.0\n", "f(1.0)\t2.0\ng(1.0)\t3.0\n"),
        [""; 0]
    );
    for new in ["f(1.0)\t2.0000000000000004\n", ""] {
        assert!(changes("f(1.0)\t2.0\n", new)[0].starts_with("f(1.0): was 2.0"));
    }
}

#[test]
fn the_version_of_libm_is_exact() {
    let cargo = include_str!("../Cargo.toml");
    assert!(
        cargo.contains("\"=0.2.16\""),
        "libm needs `=0.2.16` in Cargo.toml"
    );
}
