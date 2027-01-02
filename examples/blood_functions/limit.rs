//! Table lines for the ported public functions of src/limit.rs; Rust gives the results.
#![expect(clippy::print_stdout, reason = "the table is printed for the replay")]
#![expect(clippy::indexing_slicing, reason = "the inputs of each case have a fixed length")]
use ricemath_pressure::Error;
use ricemath_pressure::limit::{
    Criterion, LengthLimit, autofrettage_pressure, autofrettage_residual_stresses, full_yield_pressure,
    largest_unsupported_length, thick_cylinder_thermal_stress,
};

/// One case: the function name and its inputs. A float is 16 hexadecimal digits of its bits; the
/// criterion is 0 (Tresca) or 1 (VonMisesClosedEnds).
const CASES: [(&str, &[&str]); 71] = [
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["3ff0000000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "3ff0000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "3ff0000000000000"]),
    ("largest_unsupported_length", &["0000000000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "0000000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "0000000000000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "3fe6666666666666", "3f847ae147ae147b", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "3fd3333333333333", "3ff0000000000000", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["7ff8000000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "3fd3333333333333", "0000000000000000", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "0000000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["412e848000000000", "42474876e8000000", "bff0000000000000", "3f847ae147ae147b", "3ff0000000000000", "4000000000000000"]),
    ("largest_unsupported_length", &["40f86a0000000000", "42474876e8000000", "3fe0000000000000", "3f947ae147ae147b", "4000000000000000", "4008000000000000"]),
    ("largest_unsupported_length", &["bff0000000000000", "42474876e8000000", "3fd3333333333333", "3f847ae147ae147b", "3ff0000000000000", "4000000000000000"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fb999999999999a", "3ff0000000000000", "1"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fc999999999999a", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "1"]),
    ("autofrettage_pressure", &["0000000000000000", "3fc999999999999a", "3fb999999999999a", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "0000000000000000", "3fb999999999999a", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fc999999999999a", "3fb999999999999a", "3fc3333333333333", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fb999999999999a", "3fb999999999999a", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fa999999999999a", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fd3333333333333", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "7ff8000000000000", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "0000000000000000", "0"]),
    ("autofrettage_pressure", &["01a56e1fc2f8f359", "3ff0000000000000", "3ff0000000000000", "3ff0000000000000", "0"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3ff0000000000000", "3ff0000000000000", "41adcd6500000000", "1"]),
    ("autofrettage_pressure", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "7fee42d130773b76", "0"]),
    ("full_yield_pressure", &["3fb999999999999a", "3fc999999999999a", "3ff0000000000000", "0"]),
    ("full_yield_pressure", &["3fb999999999999a", "3fc999999999999a", "3ff0000000000000", "1"]),
    ("full_yield_pressure", &["3fa999999999999a", "3fe0000000000000", "41adcd6500000000", "1"]),
    ("full_yield_pressure", &["0000000000000000", "3fc999999999999a", "3ff0000000000000", "0"]),
    ("full_yield_pressure", &["3fb999999999999a", "0000000000000000", "3ff0000000000000", "0"]),
    ("full_yield_pressure", &["3fb999999999999a", "3fc999999999999a", "0000000000000000", "0"]),
    ("full_yield_pressure", &["3fc999999999999a", "3fb999999999999a", "3ff0000000000000", "0"]),
    ("full_yield_pressure", &["3fb999999999999a", "3fb999999999999a", "3ff0000000000000", "0"]),
    ("full_yield_pressure", &["7ff8000000000000", "3fc999999999999a", "3ff0000000000000", "0"]),
    ("full_yield_pressure", &["01a56e1fc2f8f359", "3ff0000000000000", "3ff0000000000000", "0"]),
    ("full_yield_pressure", &["3fb999999999999a", "3fc999999999999a", "bff0000000000000", "1"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "3fbeb851eb851eb8"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "1", "3fc70a3d70a3d70a"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "3fb999999999999a"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "3fc999999999999a"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3ff0000000000000", "3ff0000000000000", "3ff0000000000000", "0", "3fe0000000000000"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "3fc3333333333333"]),
    ("autofrettage_residual_stresses", &["0000000000000000", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "3fbeb851eb851eb8"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fd3333333333333", "3ff0000000000000", "0", "3fbeb851eb851eb8"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "0000000000000000", "0", "3fbeb851eb851eb8"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "3fa999999999999a"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "3fd0000000000000"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fc3333333333333", "3ff0000000000000", "0", "7ff8000000000000"]),
    ("autofrettage_residual_stresses", &["3fb999999999999a", "3fc999999999999a", "3fa999999999999a", "3ff0000000000000", "1", "3fbeb851eb851eb8"]),
    ("autofrettage_residual_stresses", &["01a56e1fc2f8f359", "3ff0000000000000", "3ff0000000000000", "3ff0000000000000", "0", "3ff0000000000000"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fb999999999999a"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fc999999999999a"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "c049000000000000", "3fbeb851eb851eb8"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "0000000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["0000000000000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "0000000000000000", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fe3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "bff0000000000000", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "bff8000000000000", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "0000000000000000", "3fc999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fc999999999999a", "3fb999999999999a", "4059000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "7ff8000000000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "3fa999999999999a"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4059000000000000", "7ff8000000000000"]),
    ("thick_cylinder_thermal_stress", &["7fe1ccf385ebc8a0", "3ee92a737110e454", "3fd3333333333333", "3fb999999999999a", "3fc999999999999a", "4202a05f20000000", "3fc3333333333333"]),
    ("thick_cylinder_thermal_stress", &["42474876e8000000", "3ee92a737110e454", "3fe0000000000000", "01a56e1fc2f8f359", "3ff0000000000000", "4059000000000000", "3fe0000000000000"]),
];

fn hx(x: f64) -> String {
    format!("{:016x}", x.to_bits())
}

fn f(s: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(s, 16).unwrap_or(0))
}

fn crit(s: &str) -> Criterion {
    if s == "0" { Criterion::Tresca } else { Criterion::VonMisesClosedEnds }
}

fn text(r: Result<String, Error>) -> String {
    match r {
        Ok(x) => x,
        Err(Error::OutOfRange { argument }) => format!("OutOfRange:{argument}"),
        Err(Error::NotFinite { argument }) => format!("NotFinite:{argument}"),
        Err(_) => unreachable!("new error needs replay coverage"),
    }
}

pub(crate) fn emit() {
    let mut count: std::collections::BTreeMap<&str, usize> = std::collections::BTreeMap::new();
    for (name, a) in CASES {
        let i = count.entry(name).or_insert(0);
        let v: Vec<f64> = a.iter().map(|s| f(s)).collect();
        let result = match name {
            "largest_unsupported_length" => text(
                largest_unsupported_length(v[0], v[1], v[2], v[3], v[4], v[5]).map(|r| match r {
                    LengthLimit::AnyLength => "AnyLength".to_string(),
                    LengthLimit::Length(x) => format!("Length:{}", hx(x)),
                }),
            ),
            "autofrettage_pressure" => text(
                autofrettage_pressure(v[0], v[1], v[2], v[3], crit(a[4])).map(hx),
            ),
            "full_yield_pressure" => text(full_yield_pressure(v[0], v[1], v[2], crit(a[3])).map(hx)),
            "autofrettage_residual_stresses" => text(
                autofrettage_residual_stresses(v[0], v[1], v[2], v[3], crit(a[4]), v[5])
                    .map(|r| format!("{},{},{}", hx(r.radial), hx(r.hoop), r.bore_reyields)),
            ),
            _ => text(
                thick_cylinder_thermal_stress(v[0], v[1], v[2], v[3], v[4], v[5], v[6])
                    .map(|r| format!("{},{},{}", hx(r.radial), hx(r.hoop), hx(r.axial))),
            ),
        };
        println!("{name}\t{i}\t{}\t{result}", a.join("\t"));
        *i += 1;
    }
}
