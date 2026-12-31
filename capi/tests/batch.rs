//! Tests of the C batch calls: same bits as the plain functions, errors, 4 threads.

use core::ffi::{c_char, c_void};
use ricemath_pressure::settings::Settings;
use ricemath_pressure_capi::calls_batch::*;
use ricemath_pressure_capi::calls_other::*;
use ricemath_pressure_capi::*;

fn detail() -> rm_pressure_detail {
    rm_pressure_detail {
        kind: -1,
        argument: [0; 48],
        reason: [0; 64],
        line: 0,
        start: 0,
        end: 0,
    }
}

fn column(n: u32, base: f64, step: f64) -> Vec<f64> {
    (0..n).map(|i| base + step * f64::from(i)).collect()
}

/// Runs the thickness batch and the saddle batch; returns all result bits.
fn run_all(count: u32) -> Vec<u64> {
    let n = usize::try_from(count).unwrap_or(usize::MAX);
    let (p, d, s) = (
        column(count, 1.0e6, 1.0e4),
        column(count, 0.2, 0.001),
        column(count, 1.4e8, 1.0e5),
    );
    let mut out = vec![0.0; n];
    let mut bits = Vec::new();
    let mut det = detail();
    // SAFETY: pointers are null or refer to live values with the required lengths.
    let st = unsafe {
        rm_pressure_pipe_pressure_thickness_batch(
            p.as_ptr(),
            d.as_ptr(),
            s.as_ptr(),
            n,
            out.as_mut_ptr(),
            core::ptr::null_mut(),
            &raw mut det,
        )
    };
    assert_eq!(st, 0);
    for (((pressure, diameter), stress), expected) in p.iter().zip(&d).zip(&s).zip(&out) {
        let mut one = 0.0;
        let mut dd = detail();
        let st =
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_pipe_pressure_thickness(*pressure, *diameter, *stress, &raw mut one, &raw mut dd) };
        assert_eq!(st, 0);
        assert_eq!(one.to_bits(), expected.to_bits());
    }
    bits.extend(out.iter().map(|x| x.to_bits()));
    let (m, r, t, k1) = (
        column(count, 5.0e4, 10.0),
        column(count, 1.0, 0.01),
        column(count, 0.01, 0.0001),
        column(count, 0.1, 0.001),
    );
    // SAFETY: pointers are null or refer to live values with the required lengths.
    let st = unsafe {
        rm_pressure_saddle_longitudinal_stress_batch(
            m.as_ptr(),
            r.as_ptr(),
            t.as_ptr(),
            k1.as_ptr(),
            n,
            out.as_mut_ptr(),
            core::ptr::null_mut(),
            &raw mut det,
        )
    };
    assert_eq!(st, 0);
    for ((((moment, radius), wall), factor), expected) in
        m.iter().zip(&r).zip(&t).zip(&k1).zip(&out)
    {
        let mut one = 0.0;
        let mut dd = detail();
        // SAFETY: pointers are null or refer to live values with the required lengths.
        let st = unsafe {
            rm_pressure_saddle_longitudinal_stress(
                *moment,
                *radius,
                *wall,
                *factor,
                &raw mut one,
                &raw mut dd,
            )
        };
        assert_eq!(st, 0);
        assert_eq!(one.to_bits(), expected.to_bits());
    }
    bits.extend(out.iter().map(|x| x.to_bits()));
    bits
}

#[test]
fn batch_has_the_bits_of_the_plain_calls() {
    // 150 elements: more than two chunks of 64.
    assert_eq!(run_all(150).len(), 300);
    assert_eq!(run_all(0).len(), 0);
}

#[test]
fn null_pointer_and_bad_element() {
    let mut out = [7.0_f64; 3];
    let mut det = detail();
    let v = [1.0e6; 3];
    // SAFETY: pointers are null or refer to live values with the required lengths.
    let st = unsafe {
        rm_pressure_pipe_pressure_thickness_batch(
            v.as_ptr(),
            core::ptr::null(),
            v.as_ptr(),
            3,
            out.as_mut_ptr(),
            core::ptr::null_mut(),
            &raw mut det,
        )
    };
    assert_eq!(st, RM_PRESSURE_ERR_NULL_POINTER);
    assert_eq!(out, [7.0; 3]);
    // Element 1 has a negative diameter.
    let (p, d, s) = ([1.0e6; 3], [0.2, -0.2, 0.2], [1.4e8; 3]);
    let mut bad = usize::MAX;
    // SAFETY: pointers are null or refer to live values with the required lengths.
    let st = unsafe {
        rm_pressure_pipe_pressure_thickness_batch(
            p.as_ptr(),
            d.as_ptr(),
            s.as_ptr(),
            3,
            out.as_mut_ptr(),
            &raw mut bad,
            &raw mut det,
        )
    };
    assert_ne!(st, 0);
    assert_eq!(det.kind, st);
    assert_eq!(bad, 1);
    assert!(out[1].is_nan() && out[0].is_finite() && out[2].is_finite());
}

#[test]
fn four_threads_with_own_settings_get_the_single_thread_result() {
    let single = run_all(100);
    let handles: Vec<_> = (0..4)
        .map(|_| {
            std::thread::spawn(|| {
                let mut s = Settings::DEFAULT;
                let mut det = detail();
                let blk = (&raw mut s).cast::<c_void>();
                assert_eq!(
                    // SAFETY: pointers are null or refer to live values with the required lengths.
                    unsafe {
                        rm_pressure_settings_default(blk, size_of::<Settings>(), &raw mut det)
                    },
                    0
                );
                let text = "pressure:\n  constants:\n    speed_of_light: 3e8\n";
                let mut applied = 0usize;
                // SAFETY: pointers are null or refer to live values with the required lengths.
                let st = unsafe {
                    rm_pressure_settings_apply_yaml(
                        blk,
                        text.as_ptr().cast::<c_char>(),
                        text.len(),
                        &raw mut applied,
                        &raw mut det,
                    )
                };
                let _ = st;
                let mut fp = 0u64;
                assert_eq!(
                    // SAFETY: pointers are null or refer to live values with the required lengths.
                    unsafe { rm_pressure_settings_fingerprint(blk, &raw mut fp, &raw mut det) },
                    0
                );
                (fp, run_all(100))
            })
        })
        .collect();
    let results: Vec<_> = handles.into_iter().map(|h| h.join().unwrap()).collect();
    for (fp, bits) in &results {
        assert_eq!(bits, &single);
        assert_eq!(*fp, results[0].0);
    }
}
