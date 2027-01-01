//! Deterministic numerical cases; Rust libm alone produces the expected bits.
#![expect(
    clippy::print_stdout,
    reason = "fixed sequence and exact bit replay oracle"
)]

fn cases() -> Vec<(&'static str, f64, Option<f64>)> {
    let mut out = Vec::new();
    let mut boundary = vec![
        0.0,
        -0.0,
        f64::from_bits(1),
        -f64::from_bits(1),
        f64::from_bits(0x000f_ffff_ffff_ffff),
        f64::MIN_POSITIVE,
        f64::MAX,
        -f64::MAX,
        f64::INFINITY,
        f64::NEG_INFINITY,
        f64::NAN,
        -f64::NAN,
        f64::from_bits(0x7ff0_0000_0000_0001),
        f64::from_bits(0xfff0_0000_0000_0001),
    ];
    // Source branch thresholds, including all integer exponent and table boundaries.
    for hw in [
        0x3fe9_21fb_u64,
        0x3e46_a09e,
        0x3c90_0000,
        0x408f_f000,
        0x4090_0000,
        0x4090_cc00,
        0x3ff0_0000,
        0x3fe0_0000,
        0x41e0_0000,
        0x43f0_0000,
        0x4340_0000,
        0x3ff3_988e,
        0x3ffb_b67a,
        0x3fef_ffff,
    ] {
        let bits = hw << 32;
        for u in [bits - 1, bits, bits + 1, bits | 0xffff_ffff] {
            boundary.push(f64::from_bits(u));
            boundary.push(-f64::from_bits(u));
        }
    }
    for x in [
        -1075.0_f64,
        -1074.0,
        -1022.0,
        1022.0,
        1024.0,
        -16.0,
        16.0,
        -15.0,
        15.0,
        52.0,
        -3.0 / 256.0,
    ] {
        for bits in [x.to_bits() - 1, x.to_bits(), x.to_bits() + 1] {
            boundary.push(f64::from_bits(bits));
        }
    }
    // Cbrt's two hard nearest-rounding cases and the original regression input.
    for bits in [
        0x4009_b782_23aa_307c,
        0x401a_202b_fc89_ddff,
        0xf7f7_92b2_8f60_0000,
    ] {
        boundary.push(f64::from_bits(bits));
    }
    for name in [
        "cbrt", "cos", "sin", "tan", "exp2", "pow", "exp10", "log", "log10",
    ] {
        let mut inputs: Vec<(f64, Option<f64>)> = boundary
            .iter()
            .map(|&x| (x, if name == "pow" { Some(1.25) } else { None }))
            .collect();
        if name.starts_with("log") {
            // Algorithm thresholds of log and log10: subnormal limit, sqrt(2) split, unity, infinity.
            for hw in [
                0x0010_0000_u64,
                0x000f_ffff,
                0x3fe6_a09e,
                0x3ff6_a09e,
                0x3ff0_0000,
                0x7ff0_0000,
            ] {
                let bits = hw << 32;
                for u in [bits - 1, bits, bits + 1, bits | 0xffff_ffff] {
                    inputs.push((f64::from_bits(u), None));
                }
            }
            for bits in [
                0x3ff0_0000_0000_0000_u64 - 1,
                0x3ff0_0000_0000_0000 + 1,
                0x3ff6_a09e_667f_3bcd,
                0x3fe6_a09e_667f_3bcd,
                0x4350_0000_0000_0000,
            ] {
                inputs.push((f64::from_bits(bits), None));
            }
        }
        if name == "sin" || name == "tan" {
            // Small-argument and pi/4 thresholds of sin and tan, both signs.
            for hw in [
                0x3e50_0000_u64,
                0x3e40_0000,
                0x0010_0000,
                0x000f_ffff,
                0x3fe9_21fb,
                0x3fe9_21fc,
            ] {
                let bits = hw << 32;
                for u in [bits - 1, bits, bits + 1, bits | 0xffff_ffff] {
                    inputs.push((f64::from_bits(u), None));
                    inputs.push((-f64::from_bits(u), None));
                }
            }
        }
        if name == "pow" {
            for &x in &boundary {
                for y in [
                    0.0,
                    -0.0,
                    1.0,
                    -1.0,
                    2.0,
                    -2.0,
                    3.0,
                    -3.0,
                    0.5,
                    -0.5,
                    1.25,
                    f64::INFINITY,
                    f64::NEG_INFINITY,
                    f64::NAN,
                    2_147_483_648.0,
                    f64::from_bits(0x43f0_0000_0000_0000),
                ] {
                    inputs.push((x, Some(y)));
                    inputs.push((y, Some(x)));
                }
            }
        }
        // Fixed sequence, not a random seed. Four distributions cover exponent bits and finite working ranges.
        let mut state = 0x9e37_79b9_7f4a_7c15_u64;
        for k in 0..2048 {
            state = state
                .wrapping_mul(6_364_136_223_846_793_005)
                .wrapping_add(1_442_695_040_888_963_407);
            let unit = f64::from_bits(0x3ff0_0000_0000_0000 | (state >> 12)) - 1.0;
            let x = match (name, k % 4) {
                ("cbrt" | "cos" | "sin" | "tan", _) | (_, 0) => f64::from_bits(state),
                ("exp2", _) => unit * 2200.0 - 1100.0,
                ("exp10", _) => unit * 660.0 - 330.0,
                ("log" | "log10", 1) => unit * 4.0,
                ("log" | "log10", 2) => f64::from_bits(state & 0x7fff_ffff_ffff_ffff),
                ("log" | "log10", 3) => unit + 0.5,
                _ => unit * 20.0 - 10.0,
            };
            inputs.push((
                x,
                if name == "pow" {
                    Some(unit * 2200.0 - 1100.0)
                } else {
                    None
                },
            ));
        }
        out.extend(inputs.into_iter().map(|(x, y)| (name, x, y)));
    }
    out
}

pub(crate) fn emit() {
    let mut id = 0;
    let mut last = "";
    for (name, x, y) in cases() {
        if name != last {
            id = 0;
            last = name;
        }
        let value = match name {
            "cbrt" => libm::cbrt(x),
            "cos" => libm::cos(x),
            "sin" => libm::sin(x),
            "tan" => libm::tan(x),
            "exp2" => libm::exp2(x),
            "pow" => libm::pow(x, y.unwrap_or(0.0)),
            "exp10" => libm::exp10(x),
            "log" => libm::log(x),
            "log10" => libm::log10(x),
            _ => unreachable!(),
        };
        if let Some(y) = y {
            println!(
                "{name}\t{id}\t{:016x}\t{:016x}\t{:016x}",
                x.to_bits(),
                y.to_bits(),
                value.to_bits()
            );
        } else {
            println!(
                "{name}\t{id}\t{:016x}\t{:016x}",
                x.to_bits(),
                value.to_bits()
            );
        }
        id += 1;
    }
}
