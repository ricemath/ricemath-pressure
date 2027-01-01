//! Table of private libm kernel results for the Blood port (inputs: fixed sequence, no seed).
#![expect(
    clippy::print_stdout,
    clippy::too_many_lines,
    clippy::indexing_slicing,
    clippy::cast_possible_truncation,
    clippy::cast_possible_wrap,
    reason = "generated table of bit patterns from a fixed input sequence"
)]
#[path = "blood_kernels/libm_private.rs"]
mod private;

fn hx(x: f64) -> String {
    format!("{:016x}", x.to_bits())
}

/// Fixed sequence: a 64-bit linear congruential step, mapped to a range by bit patterns.
fn sequence(count: usize) -> Vec<u64> {
    let mut s: u64 = 0x9E37_79B9_7F4A_7C15;
    (0..count)
        .map(|_| {
            s = s
                .wrapping_mul(6_364_136_223_846_793_005)
                .wrapping_add(1_442_695_040_888_963_407);
            s
        })
        .collect()
}

fn unit(u: u64) -> f64 {
    f64::from_bits(0x3ff0_0000_0000_0000 | (u >> 12)) - 1.0
}

fn specials() -> Vec<f64> {
    let mut v = vec![
        0.0,
        -0.0,
        f64::from_bits(1),
        -f64::from_bits(1),
        f64::MAX,
        -f64::MAX,
        f64::INFINITY,
        f64::NEG_INFINITY,
        f64::NAN,
        f64::MIN_POSITIVE,
    ];
    // Threshold words of rem_pio2 and k_tan, on both sides.
    for hw in [
        0x3fe5_9428_u64,
        0x3e40_0000,
        0x400f_6a7a,
        0x4002_d97c,
        0x4015_fdbc,
        0x401c_463b,
        0x4012_d97c,
        0x4019_21fb,
        0x4139_21fb,
        0x7ff0_0000,
        0x3fe9_21fb,
        0x4009_21fb,
    ] {
        for lo in [0_u64, 1, 0xffff_ffff] {
            let x = f64::from_bits((hw << 32) | lo);
            v.push(x);
            v.push(-x);
            v.push(f64::from_bits(x.to_bits() - 1));
        }
    }
    v
}

pub(crate) fn main() {
    let seq = sequence(2000);
    // k_cos / k_sin / k_tan: x in [-pi/4, pi/4], tail y tiny.
    let kin: Vec<(f64, f64)> = specials()
        .into_iter()
        .filter(|x| !x.is_finite() || x.abs() <= 0.8)
        .map(|x| (x, 0.0))
        .chain(seq.iter().map(|&u| {
            let x = (unit(u) * 2.0 - 1.0) * core::f64::consts::FRAC_PI_4;
            (x, unit(u.rotate_left(17)) * 1e-17)
        }))
        .collect();
    for (i, &(x, y)) in kin.iter().enumerate() {
        println!(
            "k_cos\t{i}\t{}\t{}\t{}",
            hx(x),
            hx(y),
            hx(private::k_cos::k_cos(x, y))
        );
        for iy in [0, 1] {
            println!(
                "k_sin\t{i}\t{}\t{}\t{iy}\t{}",
                hx(x),
                hx(y),
                hx(private::k_sin::k_sin(x, y, iy))
            );
        }
        for odd in [0, 1] {
            println!(
                "k_tan\t{i}\t{}\t{}\t{odd}\t{}",
                hx(x),
                hx(y),
                hx(private::k_tan::k_tan(x, y, odd))
            );
        }
    }
    // rem_pio2: all magnitudes from 0.78 up to 2^1023.
    let rin: Vec<f64> = specials()
        .into_iter()
        .chain(seq.iter().enumerate().map(|(k, &u)| {
            let mag = match k % 4 {
                0 => unit(u) * 8.0,
                1 => unit(u) * 1.0e6,
                2 => {
                    f64::from_bits(0x3ff0_0000_0000_0000 | (u >> 12))
                        * 2f64.powi((u % 1000) as i32 + 20)
                }
                _ => {
                    f64::from_bits(0x3ff0_0000_0000_0000 | (u >> 12))
                        * 2f64.powi(((u >> 5) % 60) as i32)
                }
            };
            if u & 1 == 0 { mag } else { -mag }
        }))
        // An additional 2000 finite large inputs exercise every reduction path
        // without filtering the sequence below the required range-case count.
        .chain(seq.iter().map(|&u| {
            let mag = f64::from_bits(0x3ff0_0000_0000_0000 | (u >> 12))
                * 2f64.powi((u % 1000) as i32 + 21);
            if u & 1 == 0 { mag } else { -mag }
        }))
        .filter(|x| !x.is_finite() || x.abs() > core::f64::consts::FRAC_PI_4)
        .collect();
    for (i, &x) in rin.iter().enumerate() {
        let (n, y0, y1) = private::rem_pio2::rem_pio2(x);
        println!("rem_pio2\t{i}\t{}\t{n}\t{}\t{}", hx(x), hx(y0), hx(y1));
    }
    // rem_pio2_large: three 24-bit pieces of a finite x >= 2^20*pi/2, as rem_pio2 builds them.
    for (k, &x) in rin
        .iter()
        .filter(|x| x.is_finite() && x.abs() >= 1_647_099.0)
        .enumerate()
    {
        let mut ui = x.to_bits();
        ui &= (!1_u64) >> 12;
        ui |= (0x3ff + 23) << 52;
        let mut z = f64::from_bits(ui);
        let mut tx = [0.0_f64; 3];
        for t in tx.iter_mut().take(2) {
            *t = f64::from(z as i32);
            z = (z - *t) * f64::from_bits(0x4170_0000_0000_0000);
        }
        tx[2] = z;
        let mut nz = 3;
        while nz > 1 && tx[nz - 1] == 0.0 {
            nz -= 1;
        }
        let e0 = ((x.to_bits() >> 32) as u32 & 0x7fff_ffff) as i32 >> 20;
        let e0 = e0 - (0x3ff + 23);
        let mut y = [0.0_f64; 2];
        let n = private::rem_pio2_large::rem_pio2_large(&tx[..nz], &mut y, e0, 1);
        let pieces: Vec<String> = tx[..nz].iter().map(|&t| hx(t)).collect();
        println!(
            "rem_pio2_large\t{k}\t{}\t{e0}\t{n}\t{}\t{}",
            pieces.join(","),
            hx(y[0]),
            hx(y[1])
        );
    }
}
