# Batch calls (module `batch`)

No setting, calibration set or source document is used. A batch call writes `out[i]` with the bits of the
plain function for element `i` of each input. The kernel is scalar (`batch_kernel()` is `"scalar"`): a
loop of the plain function over chunks of at most 64 elements. No memory is allocated and the crate stays
`no_std` with `forbid(unsafe_code)`. The feature `simd` has no code yet. No `_with` form exists because no
chosen function uses a setting. The choice of functions and the SIMD candidates are in `docs/benchmarks.md`.

## Types

- `BatchError::LengthMismatch { argument, expected, found }`: a slice has not the length of `out`. The
  check runs in the order of the arguments; nothing is written.
- `ElementError { index, error }`: the first element with an invalid input. Its result is NaN; the other
  elements are computed.
- Each call returns `Result<Option<ElementError>, BatchError>`: `Ok(None)` when all elements are valid.

## Signatures (SI units)

All inputs and `out` are slices of `f64` of the same length.

| Function | Plain function |
|---|---|
| `pipe_pressure_thickness_batch(p, d_o, s, out)` | `piping::pipe_pressure_thickness` |
| `pipe_pressure_thickness_simple_batch(p, d_o, s, out)` | `piping::pipe_pressure_thickness_simple` |
| `pipe_bending_stress_batch(m_in, m_out, i_in, i_out, z, out)` | `piping::pipe_bending_stress` |
| `pipe_displacement_stress_batch(s_a, s_b, s_t, out)` | `piping::pipe_displacement_stress` |
| `saddle_shear_stress_batch(v, r, t, out)` | `piping::saddle_shear_stress` |
| `saddle_longitudinal_stress_batch(m, r, t, k1, out)` | `piping::saddle_longitudinal_stress` |
| `cylinder_thickness_hoop_batch(p, r, s, e, out)` | `thickness::cylinder_thickness_hoop` |
| `cylinder_pressure_hoop_batch(t, r, s, e, out)` | `thickness::cylinder_pressure_hoop` |

## Tests

`tests/batch.rs` compares with `to_bits`: the fixture rows of tests/data/ for each function; the lengths
0, 1, 63, 64, 65 and 200; a NaN, an infinity and a negative value in one element (indices 0, 63, 64, 65
and 199); the first bad index; and each length error.

## Left out

The other functions of the library and the SIMD kernels (parts 2 to 4); see `docs/benchmarks.md`.
