//! Table lines for the six public functions of src/uncertain.rs; Rust gives the results.
#![expect(clippy::print_stdout, reason = "the table is printed for the replay")]
use ricemath_pressure::Error;
use ricemath_pressure::uncertain::{
    Measured, UncertainError, linear_from_log10, log10_from_linear,
};

fn hx(x: f64) -> String {
    format!("{:016x}", x.to_bits())
}

/// Input bit patterns: a normal case, zero, signs, NaN, infinities, the largest value, a negative standard deviation.
const VALUES: [u64; 7] = [
    0x3dd2_589e_ffed_8acc, // 6.6743e-11
    0x3ff0_0000_0000_0000,
    0x8000_0000_0000_0000,
    0x7ff8_0000_0000_0000,
    0xfff0_0000_0000_0000,
    0x7fef_ffff_ffff_ffff,
    0x41b1_de78_4a00_0000, // 299792458.0
];
const STDS: [u64; 7] = [
    0x3cdb_0587_6e5b_0120, // 1.5e-15
    0x0000_0000_0000_0000,
    0x8000_0000_0000_0000, // -0.0 is accepted
    0xbff0_0000_0000_0000, // negative: refused
    0x7ff8_0000_0000_0000, // NaN: refused
    0x7ff0_0000_0000_0000, // infinity: refused
    0x7fef_ffff_ffff_ffff,
];

fn pair(m: &Measured<f64>) -> String {
    format!("{},{}", hx(m.value()), hx(m.std_dev()))
}

pub(crate) fn emit() {
    for (i, (v, s)) in VALUES.iter().zip(STDS.iter()).enumerate() {
        let (v, s) = (f64::from_bits(*v), f64::from_bits(*s));
        let out = match Measured::new(v, s) {
            Ok(m) => pair(&m),
            Err(UncertainError::BadStdDev { input }) => format!("BadStdDev:{input}"),
            Err(_) => unreachable!("new error needs replay coverage"),
        };
        println!("Measured_new\t{i}\t{}\t{}\t{out}", hx(v), hx(s));
    }
    for (i, v) in VALUES.iter().enumerate() {
        let v = f64::from_bits(*v);
        println!(
            "Measured_exact\t{i}\t{}\t{}",
            hx(v),
            pair(&Measured::exact(v))
        );
    }
    for (i, (v, s)) in VALUES.iter().zip(STDS.iter()).enumerate() {
        let (v, s) = (f64::from_bits(*v), f64::from_bits(*s));
        if let Ok(m) = Measured::new(v, s) {
            println!(
                "Measured_value\t{i}\t{}\t{}\t{}",
                hx(v),
                hx(s),
                hx(m.value())
            );
        }
    }
    for (i, (v, s)) in VALUES.iter().zip(STDS.iter()).enumerate() {
        let (v, s) = (f64::from_bits(*v), f64::from_bits(*s));
        if let Ok(m) = Measured::new(v, s) {
            println!(
                "Measured_std_dev\t{i}\t{}\t{}\t{}",
                hx(v),
                hx(s),
                hx(m.std_dev())
            );
            let (a, lo, hi) = linear_from_log10(m);
            println!(
                "linear_from_log10\t{i}\t{}\t{}\t{},{},{}",
                hx(v),
                hx(s),
                hx(a),
                hx(lo),
                hx(hi)
            );
        }
    }
    for (i, (v, s)) in VALUES.iter().zip(STDS.iter()).enumerate() {
        let (v, s) = (f64::from_bits(*v), f64::from_bits(*s));
        let out = match log10_from_linear(v, s) {
            Ok(m) => pair(&m),
            Err(Error::OutOfRange { argument }) => format!("OutOfRange:{argument}"),
            Err(_) => unreachable!("log10_from_linear error needs replay coverage"),
        };
        println!("log10_from_linear\t{i}\t{}\t{}\t{out}", hx(v), hx(s));
    }
}
