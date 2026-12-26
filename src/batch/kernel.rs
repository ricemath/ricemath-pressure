//! Scalar kernels of the batch calls.
//!
//! A kernel gets chunks of at most 64 elements. For each element it calls the plain function, so the
//! bits of a result are the bits of the plain function by construction. A kernel writes NaN for an
//! element with an invalid input and returns the first such index with the error of the plain function.

use crate::error::Error;

/// The widest chunk that a kernel gets.
pub(super) const CHUNK: usize = 64;

/// The name of the kernel set that the batch calls use.
pub(super) const NAME: &str = "scalar";

macro_rules! scalar_kernel {
    ($name:ident, $plain:path, [$($a:ident),+]) => {
        pub(super) fn $name($($a: &[f64],)+ out: &mut [f64]) -> Option<(usize, Error)> {
            let mut first = None;
            for (i, o) in out.iter_mut().enumerate() {
                match $plain($($a[i]),+) {
                    Ok(v) => *o = v,
                    Err(e) => {
                        *o = f64::NAN;
                        if first.is_none() {
                            first = Some((i, e));
                        }
                    }
                }
            }
            first
        }
    };
}

scalar_kernel!(
    pipe_pressure_thickness,
    crate::piping::pipe_pressure_thickness,
    [p, d_o, s]
);
scalar_kernel!(
    pipe_pressure_thickness_simple,
    crate::piping::pipe_pressure_thickness_simple,
    [p, d_o, s]
);
scalar_kernel!(
    pipe_bending_stress,
    crate::piping::pipe_bending_stress,
    [m_in, m_out, i_in, i_out, z]
);
scalar_kernel!(
    pipe_displacement_stress,
    crate::piping::pipe_displacement_stress,
    [s_a, s_b, s_t]
);
scalar_kernel!(
    saddle_shear_stress,
    crate::piping::saddle_shear_stress,
    [v, r, t]
);
scalar_kernel!(
    saddle_longitudinal_stress,
    crate::piping::saddle_longitudinal_stress,
    [m, r, t, k1]
);
scalar_kernel!(
    cylinder_thickness_hoop,
    crate::thickness::cylinder_thickness_hoop,
    [p, r, s, e]
);
scalar_kernel!(
    cylinder_pressure_hoop,
    crate::thickness::cylinder_pressure_hoop,
    [t, r, s, e]
);
