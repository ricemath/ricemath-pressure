//! Table lines for the ported public functions of src/external.rs; Rust gives the results.
#![expect(clippy::print_stdout, reason = "the table is printed for the replay")]
use ricemath_pressure::Error;
use ricemath_pressure::external::{
    CollapseMode, external_collapse, external_collapse_finite, external_collapse_long,
    external_strain_factor,
};

fn hx(x: f64) -> String {
    format!("{:016x}", x.to_bits())
}

fn line(name: &str, i: usize, inputs: &[f64], r: Result<String, Error>) {
    let out = match r {
        Ok(x) => x,
        Err(Error::OutOfRange { argument }) => format!("OutOfRange:{argument}"),
        Err(Error::NotFinite { argument }) => format!("NotFinite:{argument}"),
        Err(_) => unreachable!("new error needs replay coverage"),
    };
    let ins: Vec<String> = inputs.iter().map(|x| hx(*x)).collect();
    println!("{name}\t{i}\t{}\t{out}", ins.join("\t"));
}

pub(crate) fn emit() {
    let cases: [[f64; 4]; 13] = [
        [200000000000.0, 0.3, 0.01, 1.0],
        [0.0, 0.3, 0.01, 1.0],
        [1.0, 0.7, 0.01, 1.0],
        [200000000000.0, 0.3, 0.0, 1.0],
        [200000000000.0, 0.3, 0.01, 0.0],
        [200000000000.0, 0.3, 1.0, 1.0],
        [f64::NAN, 0.3, 0.01, 1.0],
        [200000000000.0, -1.0, 0.01, 1.0],
        [200000000000.0, 0.5, 0.01, 1.0],
        [1e+308, 0.3, 0.01, 1.0],
        [200000000000.0, 0.3, 1e-300, 1.0],
        [200000000000.0, -1.0000001, 0.01, 1.0],
        [-1.0, 0.3, 0.01, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "external_collapse_long",
            i,
            v,
            external_collapse_long(v[0], v[1], v[2], v[3]).map(hx),
        );
    }
    let cases: [[f64; 5]; 17] = [
        [200000000000.0, 0.3, 0.01, 1.0, 1.0],
        [200000000000.0, 0.3, 0.01, 1.0, 3.0],
        [200000000000.0, 0.3, 0.01, 1.0, 20.0],
        [200000000000.0, 0.3, 0.01, 1.0, 0.001],
        [200000000000.0, 0.3, 0.01, 1.0, 0.0],
        [200000000000.0, 0.3, 0.01, 1.0, -1.0],
        [200000000000.0, 0.3, 0.01, 1.0, f64::NAN],
        [200000000000.0, 0.3, 0.01, 1.0, 0.045],
        [200000000000.0, 0.3, 0.01, 1.0, 1e+308],
        [200000000000.0, 0.3, 0.01, 1.0, 0.0450001],
        [0.0, 0.3, 0.01, 1.0, 1.0],
        [200000000000.0, 0.7, 0.01, 1.0, 1.0],
        [200000000000.0, 0.3, 0.0, 1.0, 1.0],
        [200000000000.0, 0.3, 0.01, 0.0, 1.0],
        [200000000000.0, 0.3, 1.0, 1.0, 1.0],
        [1e+308, 0.3, 0.01, 1.0, 1.0],
        [200000000000.0, 0.5, 0.01, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "external_collapse_finite",
            i,
            v,
            external_collapse_finite(v[0], v[1], v[2], v[3], v[4]).map(hx),
        );
    }
    let cases: [[f64; 5]; 13] = [
        [200000000000.0, 0.3, 0.01, 1.0, 1.0],
        [200000000000.0, 0.3, 0.01, 1.0, 1000.0],
        [200000000000.0, 0.3, 0.01, 1.0, 0.001],
        [200000000000.0, 0.3, 0.01, 1.0, 0.0],
        [200000000000.0, 0.3, 0.01, 1.0, -1.0],
        [200000000000.0, 0.3, 0.01, 1.0, f64::NAN],
        [200000000000.0, 0.3, 0.01, 1.0, 0.045],
        [200000000000.0, 0.3, 0.01, 1.0, 20.0],
        [0.0, 0.3, 0.01, 1.0, 1.0],
        [200000000000.0, 0.7, 0.01, 1.0, 1.0],
        [200000000000.0, 0.3, 0.0, 1.0, 1.0],
        [200000000000.0, 0.3, 1.0, 1.0, 1.0],
        [1e+308, 0.3, 0.01, 1.0, 1.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "external_collapse",
            i,
            v,
            external_collapse(v[0], v[1], v[2], v[3], v[4]).map(|c| {
                let mode = match c.governing {
                    CollapseMode::LongTube => "LongTube",
                    CollapseMode::FiniteLength => "FiniteLength",
                };
                format!("{},{mode}", hx(c.pressure))
            }),
        );
    }
    let cases: [[f64; 4]; 13] = [
        [0.3, 1.0, 0.01, 1000.0],
        [0.3, 1.0, 0.01, 1.0],
        [0.3, 1.0, 0.01, 0.001],
        [0.3, 1.0, 0.01, 0.0],
        [0.3, 1.0, 0.01, f64::NAN],
        [0.3, 1.0, 0.01, 3.0],
        [0.7, 1.0, 0.01, 1.0],
        [0.3, 0.0, 0.01, 1.0],
        [0.3, 1.0, 0.0, 1.0],
        [0.3, 1.0, 1.0, 1.0],
        [f64::NAN, 1.0, 0.01, 1.0],
        [0.3, 1e+308, 0.01, 1.0],
        [-1.0, 1.0, 0.01, 1000.0],
    ];
    for (i, v) in cases.iter().enumerate() {
        line(
            "external_strain_factor",
            i,
            v,
            external_strain_factor(v[0], v[1], v[2], v[3]).map(hx),
        );
    }
}
