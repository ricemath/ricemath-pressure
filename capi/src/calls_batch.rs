//! The batch calls: `rm_pressure_<function>_batch`. Each input is one pointer to `n` doubles, then the
//! length `n`, then `out` (`n` doubles of the caller) and `bad_index`. The result of element `i` has
//! the bits of the plain call with element `i` of each input (feature `simd` or not).
//!
//! A NULL pointer with `n > 0` gives `RM_PRESSURE_ERR_NULL_POINTER` and writes nothing. When an
//! element has an invalid input, its result is NaN, the other results are written, the status is
//! the error of the first such element, and `bad_index` (when not NULL) holds its index.

#![expect(
    clippy::many_single_char_names,
    clippy::similar_names,
    reason = "numeric and C-boundary code: the rule does not fit here"
)]
#![expect(
    clippy::multiple_unsafe_ops_per_block,
    reason = "one unsafe block reads the raw pointers and slices of one C call; each has one SAFETY comment"
)]

use super::{
    Fail, RM_PRESSURE_ERR_INTERNAL, RM_PRESSURE_ERR_LENGTH_MISMATCH, fail, from_error, null,
    rm_pressure_detail, run,
};
use ricemath_pressure::batch::{self, BatchError, ElementError};

/// An input slice. NULL is allowed for an empty batch.
unsafe fn input<'a>(ptr: *const f64, n: usize, name: &str) -> Result<&'a [f64], Fail> {
    if n == 0 {
        Ok(&[])
    } else if ptr.is_null() {
        Err(null(name))
    } else {
        // SAFETY: the caller promises that `ptr` points to `n` readable doubles.
        Ok(unsafe { core::slice::from_raw_parts(ptr, n) })
    }
}

/// The output slice.
unsafe fn output<'a>(ptr: *mut f64, n: usize) -> Result<&'a mut [f64], Fail> {
    if n == 0 {
        Ok(&mut [])
    } else if ptr.is_null() {
        Err(null("out"))
    } else {
        // SAFETY: the caller promises that `ptr` points to `n` writable doubles.
        Ok(unsafe { core::slice::from_raw_parts_mut(ptr, n) })
    }
}

/// Turns the result of a batch call into a status.
unsafe fn finish(
    r: Result<Option<ElementError>, BatchError>,
    bad_index: *mut usize,
) -> Result<(), Fail> {
    match r {
        Ok(None) => Ok(()),
        Ok(Some(e)) => {
            if !bad_index.is_null() {
                // SAFETY: the caller promises that a non-NULL `bad_index` is writable.
                unsafe { bad_index.write(e.index) };
            }
            Err(from_error(&e.error))
        }
        Err(BatchError::LengthMismatch { argument, .. }) => Err(fail(
            RM_PRESSURE_ERR_LENGTH_MISMATCH,
            argument,
            &"slice length differs from the result length",
            (0, 0, 0),
        )),
        Err(_) => Err(fail(
            RM_PRESSURE_ERR_INTERNAL,
            "",
            &"internal error",
            (0, 0, 0),
        )),
    }
}

/// Batch `pipe_pressure_thickness`: inputs in Pa, m, Pa; results in m.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_pressure_thickness_batch(
    p: *const f64,
    d_o: *const f64,
    s: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let p_s = input(p, n, "p")?;
            let d_o_s = input(d_o, n, "d_o")?;
            let s_s = input(s, n, "s")?;
            let out_s = output(out, n)?;
            finish(
                batch::pipe_pressure_thickness_batch(p_s, d_o_s, s_s, out_s),
                bad_index,
            )
        })
    }
}

/// Batch `pipe_pressure_thickness_simple`: inputs in Pa, m, Pa; results in m.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_pressure_thickness_simple_batch(
    p: *const f64,
    d_o: *const f64,
    s: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let p_s = input(p, n, "p")?;
            let d_o_s = input(d_o, n, "d_o")?;
            let s_s = input(s, n, "s")?;
            let out_s = output(out, n)?;
            finish(
                batch::pipe_pressure_thickness_simple_batch(p_s, d_o_s, s_s, out_s),
                bad_index,
            )
        })
    }
}

/// Batch `pipe_bending_stress`: inputs in N m, N m, factors, factors, m^3; results in Pa.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_bending_stress_batch(
    m_in: *const f64,
    m_out: *const f64,
    i_in: *const f64,
    i_out: *const f64,
    z: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let m_in_s = input(m_in, n, "m_in")?;
            let m_out_s = input(m_out, n, "m_out")?;
            let i_in_s = input(i_in, n, "i_in")?;
            let i_out_s = input(i_out, n, "i_out")?;
            let z_s = input(z, n, "z")?;
            let out_s = output(out, n)?;
            finish(
                batch::pipe_bending_stress_batch(m_in_s, m_out_s, i_in_s, i_out_s, z_s, out_s),
                bad_index,
            )
        })
    }
}

/// Batch `pipe_displacement_stress`: inputs in Pa; results in Pa.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_pipe_displacement_stress_batch(
    s_a: *const f64,
    s_b: *const f64,
    s_t: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s_a_s = input(s_a, n, "s_a")?;
            let s_b_s = input(s_b, n, "s_b")?;
            let s_t_s = input(s_t, n, "s_t")?;
            let out_s = output(out, n)?;
            finish(
                batch::pipe_displacement_stress_batch(s_a_s, s_b_s, s_t_s, out_s),
                bad_index,
            )
        })
    }
}

/// Batch `saddle_shear_stress`: inputs in N, m, m; results in Pa.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_saddle_shear_stress_batch(
    v: *const f64,
    r: *const f64,
    t: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let v_s = input(v, n, "v")?;
            let r_s = input(r, n, "r")?;
            let t_s = input(t, n, "t")?;
            let out_s = output(out, n)?;
            finish(
                batch::saddle_shear_stress_batch(v_s, r_s, t_s, out_s),
                bad_index,
            )
        })
    }
}

/// Batch `saddle_longitudinal_stress`: inputs in N m, m, m, factor; results in Pa.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_saddle_longitudinal_stress_batch(
    m: *const f64,
    r: *const f64,
    t: *const f64,
    k1: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let m_s = input(m, n, "m")?;
            let r_s = input(r, n, "r")?;
            let t_s = input(t, n, "t")?;
            let k1_s = input(k1, n, "k1")?;
            let out_s = output(out, n)?;
            finish(
                batch::saddle_longitudinal_stress_batch(m_s, r_s, t_s, k1_s, out_s),
                bad_index,
            )
        })
    }
}

/// Batch `cylinder_thickness_hoop`: inputs in Pa, m, Pa, joint factor; results in m.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_cylinder_thickness_hoop_batch(
    p: *const f64,
    r: *const f64,
    s: *const f64,
    e: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let p_s = input(p, n, "p")?;
            let r_s = input(r, n, "r")?;
            let s_s = input(s, n, "s")?;
            let e_s = input(e, n, "e")?;
            let out_s = output(out, n)?;
            finish(
                batch::cylinder_thickness_hoop_batch(p_s, r_s, s_s, e_s, out_s),
                bad_index,
            )
        })
    }
}

/// Batch `cylinder_pressure_hoop`: inputs in m, m, Pa, joint factor; results in Pa.
///
/// # Safety
/// Each input pointer must point to `n` readable doubles, `out` to `n` writable doubles, and
/// `bad_index` and `detail` must be NULL or writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_cylinder_pressure_hoop_batch(
    t: *const f64,
    r: *const f64,
    s: *const f64,
    e: *const f64,
    n: usize,
    out: *mut f64,
    bad_index: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let t_s = input(t, n, "t")?;
            let r_s = input(r, n, "r")?;
            let s_s = input(s, n, "s")?;
            let e_s = input(e, n, "e")?;
            let out_s = output(out, n)?;
            finish(
                batch::cylinder_pressure_hoop_batch(t_s, r_s, s_s, e_s, out_s),
                bad_index,
            )
        })
    }
}
