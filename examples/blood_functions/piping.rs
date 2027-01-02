//! Table lines for the 13 public functions of src/piping.rs; Rust gives the results.
#![expect(clippy::print_stdout, reason = "the table is printed for the replay")]
use ricemath_pressure::Error;
use ricemath_pressure::piping::{
    pipe_bending_stress, pipe_order_thickness, pipe_pressure_from_thickness,
    pipe_pressure_thickness, pipe_pressure_thickness_simple, pipe_sustained_check,
    pipe_sustained_stress, pipe_thickness_with_allowances, pipe_torsion_stress,
    pipe_displacement_stress, saddle_bending_moments, saddle_longitudinal_stress,
    saddle_shear_stress,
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
    let cases: [[f64; 3]; 9] = [
        [5000000.0, 0.2191, 138000000.0],
        [0.0, 0.2191, 138000000.0],
        [3700000.0, 0.1683, 138000000.0],
        [138000000.0, 0.2191, 138000000.0],
        [-1.0, 0.2191, 138000000.0],
        [5000000.0, 0.0, 138000000.0],
        [5000000.0, 0.2191, 0.0],
        [f64::NAN, 0.2191, 138000000.0],
        [100000.0, 1e+308, 10000000.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "pipe_pressure_thickness",
            i,
            v,
            XXpipe_pressure_thickness(v[0], v[1], v[2])
        );
    }
    let cases: [[f64; 3]; 8] = [
        [5000000.0, 0.2191, 138000000.0],
        [0.0, 0.2191, 138000000.0],
        [3700000.0, 0.1683, 138000000.0],
        [-1.0, 0.2191, 138000000.0],
        [5000000.0, -1.0, 138000000.0],
        [5000000.0, 0.2191, 0.0],
        [f64::NAN, 0.2191, 138000000.0],
        [1e+308, 2.0, 1e-300],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "pipe_pressure_thickness_simple",
            i,
            v,
            XXpipe_pressure_thickness_simple(v[0], v[1], v[2])
        );
    }
    let cases: [[f64; 3]; 8] = [
        [0.0039, 0.2191, 138000000.0],
        [0.0, 0.2191, 138000000.0],
        [0.0071, 0.1683, 138000000.0],
        [0.11, 0.2191, 138000000.0],
        [-1.0, 0.2191, 138000000.0],
        [0.0039, 0.0, 138000000.0],
        [0.0039, 0.2191, 0.0],
        [f64::NAN, 0.2191, 138000000.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "pipe_pressure_from_thickness",
            i,
            v,
            XXpipe_pressure_from_thickness(v[0], v[1], v[2])
        );
    }
    let cases: [[f64; 2]; 7] = [
        [0.0039, 0.0015],
        [0.0, 0.0],
        [0.0071, 0.0013],
        [-1.0, 1.0],
        [1.0, -1.0],
        [1.0, f64::NAN],
        [1.7e+308, 1.7e+308],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "pipe_thickness_with_allowances",
            i,
            v,
            XXpipe_thickness_with_allowances(v[0], v[1])
        );
    }
    let cases: [[f64; 2]; 8] = [
        [0.005, 0.125],
        [0.0, 0.0],
        [0.0071, 0.125],
        [0.005, 1.0],
        [0.005, -0.1],
        [-1.0, 0.1],
        [0.005, f64::NAN],
        [1e+308, 0.5],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "pipe_order_thickness",
            i,
            v,
            XXpipe_order_thickness(v[0], v[1])
        );
    }
    let cases: [[f64; 5]; 9] = [
        [3000.0, 4000.0, 1.0, 1.0, 0.0001],
        [0.0, 0.0, 1.0, 1.0, 0.0001],
        [-3700.0, 2900.0, 1.07, 1.31, 0.00017],
        [f64::NAN, 1.0, 1.0, 1.0, 1.0],
        [1.0, 1.0, -1.0, 1.0, 1.0],
        [1.0, 1.0, 1.0, 1.0, 0.0],
        [1e+200, 1e+200, 1e+200, 1e+200, 1.0],
        [1.0, f64::NAN, 1.0, 1.0, 1.0],
        [1.0, 1.0, f64::NAN, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "pipe_bending_stress",
            i,
            v,
            XXpipe_bending_stress(v[0], v[1], v[2], v[3], v[4])
        );
    }
}
