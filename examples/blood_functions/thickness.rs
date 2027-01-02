//! Table lines for the first 8 public functions of src/thickness.rs; Rust gives the results.
#![expect(clippy::print_stdout, reason = "the table is printed for the replay")]
use ricemath_pressure::Error;
use ricemath_pressure::thickness::{
    cylinder_pressure_axial, cylinder_pressure_hoop, cylinder_thickness_axial,
    cylinder_thickness_hoop, ellipsoidal_head_stresses, ellipsoidal_head_thickness,
    sphere_pressure, sphere_thickness,
};

fn hx(x: f64) -> String {
    format!("{:016x}", x.to_bits())
}

fn line(name: &str, i: usize, inputs: &[f64], r: Result<Vec<f64>, Error>) {
    let out = match r {
        Ok(x) => x.iter().map(|y| hx(*y)).collect::<Vec<_>>().join(","),
        Err(Error::OutOfRange { argument }) => format!("OutOfRange:{argument}"),
        Err(Error::NotFinite { argument }) => format!("NotFinite:{argument}"),
        Err(_) => unreachable!("new error needs replay coverage"),
    };
    let ins: Vec<String> = inputs.iter().map(|x| hx(*x)).collect();
    println!("{name}\t{i}\t{}\t{out}", ins.join("\t"));
}

pub(crate) fn emit() {
    let cases: [[f64; 4]; 10] = [
        [2000000.0, 0.5, 138000000.0, 0.85],
        [0.0, 0.5, 138000000.0, 0.85],
        [1000.0, 0.5, 138000000.0, 0.85],
        [117300000.0, 0.5, 138000000.0, 0.85],
        [-1.0, 0.5, 138000000.0, 0.85],
        [2000000.0, 0.0, 138000000.0, 0.85],
        [2000000.0, 0.5, 0.0, 0.85],
        [2000000.0, 0.5, 138000000.0, 0.0],
        [2000000.0, 0.5, 138000000.0, 1.5],
        [f64::NAN, 0.5, 138000000.0, 0.85],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "cylinder_thickness_hoop",
            i,
            v,
            cylinder_thickness_hoop(v[0], v[1], v[2], v[3]).map(|x| vec![x]),
        );
    }
    let cases: [[f64; 4]; 9] = [
        [0.00859908266373, 0.5, 138000000.0, 0.85],
        [0.0, 0.5, 138000000.0, 0.85],
        [0.5, 0.5, 138000000.0, 0.85],
        [-1.0, 0.5, 138000000.0, 0.85],
        [1.0, 0.0, 1.0, 1.0],
        [1.0, 1.0, 0.0, 1.0],
        [1.0, 1.0, 1.0, 0.0],
        [f64::NAN, 0.5, 138000000.0, 0.85],
        [10000000000.0, 1e-300, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "cylinder_pressure_hoop",
            i,
            v,
            cylinder_pressure_hoop(v[0], v[1], v[2], v[3]).map(|x| vec![x]),
        );
    }
    let cases: [[f64; 4]; 9] = [
        [2000000.0, 0.5, 138000000.0, 0.85],
        [0.0, 0.5, 138000000.0, 0.85],
        [1000000000.0, 0.5, 138000000.0, 0.85],
        [-1.0, 0.5, 138000000.0, 0.85],
        [2000000.0, 0.0, 138000000.0, 0.85],
        [2000000.0, 0.5, 0.0, 0.85],
        [2000000.0, 0.5, 138000000.0, 2.0],
        [f64::NAN, 0.5, 138000000.0, 0.85],
        [1e+308, 1e+308, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "cylinder_thickness_axial",
            i,
            v,
            cylinder_thickness_axial(v[0], v[1], v[2], v[3]).map(|x| vec![x]),
        );
    }
    let cases: [[f64; 4]; 9] = [
        [0.00424455831973, 0.5, 138000000.0, 0.85],
        [0.0, 0.5, 138000000.0, 0.85],
        [0.5, 0.5, 138000000.0, 0.85],
        [-1.0, 0.5, 138000000.0, 0.85],
        [1.0, -1.0, 1.0, 1.0],
        [1.0, 1.0, -1.0, 1.0],
        [1.0, 1.0, 1.0, 0.0],
        [f64::NAN, 0.5, 138000000.0, 0.85],
        [10000000000.0, 1e-300, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "cylinder_pressure_axial",
            i,
            v,
            cylinder_pressure_axial(v[0], v[1], v[2], v[3]).map(|x| vec![x]),
        );
    }
    let cases: [[f64; 4]; 9] = [
        [2000000.0, 0.5, 138000000.0, 0.85],
        [0.0, 0.5, 138000000.0, 0.85],
        [230000000.0, 0.5, 138000000.0, 0.85],
        [2.0, 1.0, 1.0, 1.0],
        [-1.0, 0.5, 138000000.0, 0.85],
        [2000000.0, 0.0, 138000000.0, 0.85],
        [2000000.0, 0.5, 0.0, 0.85],
        [2000000.0, 0.5, 138000000.0, 0.0],
        [f64::NAN, 0.5, 138000000.0, 0.85],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "sphere_thickness",
            i,
            v,
            sphere_thickness(v[0], v[1], v[2], v[3]).map(|x| vec![x]),
        );
    }
    let cases: [[f64; 4]; 9] = [
        [0.00426278026775, 0.5, 138000000.0, 0.85],
        [0.0, 0.5, 138000000.0, 0.85],
        [0.5, 0.5, 138000000.0, 0.85],
        [-1.0, 0.5, 138000000.0, 0.85],
        [1.0, 0.0, 1.0, 1.0],
        [1.0, 1.0, 0.0, 1.0],
        [1.0, 1.0, 1.0, 0.0],
        [f64::NAN, 0.5, 138000000.0, 0.85],
        [10000000000.0, 1e-300, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "sphere_pressure",
            i,
            v,
            sphere_pressure(v[0], v[1], v[2], v[3]).map(|x| vec![x]),
        );
    }
    let cases: [[f64; 4]; 10] = [
        [2000000.0, 0.5, 0.25, 0.01],
        [2000000.0, 0.5, 0.5, 0.01],
        [2000000.0, 1.0, 0.1, 0.01],
        [0.0, 0.5, 0.25, 0.01],
        [-1.0, 1.0, 1.0, 1.0],
        [1.0, 0.0, 1.0, 1.0],
        [1.0, 1.0, 0.0, 1.0],
        [1.0, 1.0, 1.0, 0.0],
        [f64::NAN, 1.0, 1.0, 1.0],
        [1e+308, 1e+308, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "ellipsoidal_head_stresses",
            i,
            v,
            ellipsoidal_head_stresses(v[0], v[1], v[2], v[3])
                .map(|s| vec![s.crown, s.equator_meridian, s.equator_hoop]),
        );
    }
    let cases: [[f64; 5]; 14] = [
        [2000000.0, 0.5, 0.25, 138000000.0, 0.85],
        [1000000.0, 0.5, 0.5, 138000000.0, 0.85],
        [1000000.0, 1.0, 0.1, 138000000.0, 0.85],
        [1000000.0, 0.1, 1.0, 138000000.0, 0.85],
        [1000000.0, 1.0, 0.5, 138000000.0, 0.85],
        [0.0, 0.5, 0.25, 138000000.0, 0.85],
        [-1.0, 1.0, 1.0, 1.0, 1.0],
        [1.0, 0.0, 1.0, 1.0, 1.0],
        [1.0, 1.0, 0.0, 1.0, 1.0],
        [1.0, 1.0, 1.0, 0.0, 1.0],
        [1.0, 1.0, 1.0, 1.0, 0.0],
        [1.0, 1.0, 1.0, 1.0, 1.5],
        [f64::NAN, 1.0, 1.0, 1.0, 1.0],
        [1e+308, 1e+308, 1.0, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "ellipsoidal_head_thickness",
            i,
            v,
            ellipsoidal_head_thickness(v[0], v[1], v[2], v[3], v[4]).map(|x| vec![x]),
        );
    }
}
