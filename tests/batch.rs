//! Tests of the module `batch`: each element has the bits of the plain function. Valid inputs come from
//! the oracle fixtures in tests/data/ (piping.tsv and thickness.tsv).

use ricemath_pressure::Error;
use ricemath_pressure::batch::*;
use ricemath_pressure::piping::*;
use ricemath_pressure::thickness::*;

type Plain = fn(&[f64]) -> Result<f64, Error>;
type Batch = fn(&[&[f64]], &mut [f64]) -> Result<Option<ElementError>, BatchError>;

struct Entry {
    name: &'static str,
    args: &'static [&'static str],
    /// Index of an argument that must be above 0 (so a negative value is invalid).
    bad_arg: usize,
    plain: Plain,
    batch: Batch,
}

macro_rules! entry {
    ($name:ident, $batch:ident, $bad:expr, [$($a:ident => $i:tt),+]) => {
        Entry {
            name: stringify!($name),
            args: &[$(stringify!($a)),+],
            bad_arg: $bad,
            plain: |x| $name($(x[$i]),+),
            batch: |c, o| $batch($(c[$i],)+ o),
        }
    };
}

fn table() -> Vec<Entry> {
    vec![
        entry!(pipe_pressure_thickness, pipe_pressure_thickness_batch, 1, [p => 0, d_o => 1, s => 2]),
        entry!(pipe_pressure_thickness_simple, pipe_pressure_thickness_simple_batch, 1,
            [p => 0, d_o => 1, s => 2]),
        entry!(pipe_bending_stress, pipe_bending_stress_batch, 4,
            [m_in => 0, m_out => 1, i_in => 2, i_out => 3, z => 4]),
        entry!(pipe_displacement_stress, pipe_displacement_stress_batch, 1,
            [s_a => 0, s_b => 1, s_t => 2]),
        entry!(saddle_shear_stress, saddle_shear_stress_batch, 1, [v => 0, r => 1, t => 2]),
        entry!(saddle_longitudinal_stress, saddle_longitudinal_stress_batch, 1,
            [m => 0, r => 1, t => 2, k1 => 3]),
        entry!(cylinder_thickness_hoop, cylinder_thickness_hoop_batch, 1,
            [p => 0, r => 1, s => 2, e => 3]),
        entry!(cylinder_pressure_hoop, cylinder_pressure_hoop_batch, 1,
            [t => 0, r => 1, s => 2, e => 3]),
    ]
}

/// The distinct fixture input rows of a function.
fn fixture_rows(name: &str) -> Vec<Vec<f64>> {
    let mut rows: Vec<Vec<f64>> = vec![];
    for file in ["tests/data/piping.tsv", "tests/data/thickness.tsv"] {
        let text = std::fs::read_to_string(file).unwrap();
        for line in text.lines().skip(1) {
            let c: Vec<&str> = line.split('\t').collect();
            if c[0] != name {
                continue;
            }
            let x: Vec<f64> = c[3].split(';').map(|v| v.parse().unwrap()).collect();
            if !rows.contains(&x) {
                rows.push(x);
            }
        }
    }
    rows
}

/// Columns of `n` elements: element `i` is fixture row `i % rows`.
fn columns(rows: &[Vec<f64>], n: usize) -> Vec<Vec<f64>> {
    (0..rows[0].len())
        .map(|k| (0..n).map(|i| rows[i % rows.len()][k]).collect())
        .collect()
}

fn call(e: &Entry, cols: &[Vec<f64>], out: &mut [f64]) -> Result<Option<ElementError>, BatchError> {
    let refs: Vec<&[f64]> = cols.iter().map(Vec::as_slice).collect();
    (e.batch)(&refs, out)
}

fn element(cols: &[Vec<f64>], i: usize) -> Vec<f64> {
    cols.iter().map(|c| c[i]).collect()
}

#[test]
fn every_chosen_function_has_fixture_rows() {
    for e in table() {
        let rows = fixture_rows(e.name);
        assert!(!rows.is_empty(), "{}", e.name);
        assert_eq!(rows[0].len(), e.args.len(), "{}", e.name);
    }
}

#[test]
fn fixture_rows_have_the_bits_of_the_plain_function() {
    for e in table() {
        let rows = fixture_rows(e.name);
        let cols = columns(&rows, rows.len());
        let mut out = vec![0.0; rows.len()];
        let r = call(&e, &cols, &mut out).unwrap();
        for (i, x) in rows.iter().enumerate() {
            match (e.plain)(x) {
                Ok(v) => assert_eq!(out[i].to_bits(), v.to_bits(), "{} row {i}", e.name),
                Err(err) => {
                    assert!(out[i].is_nan(), "{} row {i}", e.name);
                    assert!(r.is_some_and(|f| f.index <= i), "{} row {i} {err}", e.name);
                }
            }
        }
    }
}

#[test]
fn lengths_around_the_chunk_have_the_bits_of_the_plain_function() {
    for e in table() {
        let rows = fixture_rows(e.name);
        for n in [0, 1, 63, 64, 65, 200] {
            let cols = columns(&rows, n);
            let mut out = vec![1.5; n];
            let r = call(&e, &cols, &mut out).unwrap();
            let mut first = None;
            for (i, o) in out.iter().enumerate() {
                match (e.plain)(&element(&cols, i)) {
                    Ok(v) => assert_eq!(o.to_bits(), v.to_bits(), "{} n {n} i {i}", e.name),
                    Err(err) => {
                        assert!(o.is_nan());
                        first = first.or(Some(ElementError {
                            index: i,
                            error: err,
                        }));
                    }
                }
            }
            assert_eq!(r, first, "{} n {n}", e.name);
        }
    }
}

#[test]
fn one_bad_element_does_not_change_the_others() {
    for e in table() {
        let rows: Vec<Vec<f64>> = fixture_rows(e.name)
            .into_iter()
            .filter(|x| (e.plain)(x).is_ok())
            .collect();
        let n = 200;
        let clean = columns(&rows, n);
        let mut reference = vec![0.0; n];
        assert_eq!(
            call(&e, &clean, &mut reference).unwrap(),
            None,
            "{}",
            e.name
        );
        for index in [0, 63, 64, 65, 199] {
            for bad in [
                f64::NAN,
                f64::INFINITY,
                f64::NEG_INFINITY,
                -1.0 - clean[e.bad_arg][index].abs(),
            ] {
                let mut cols = clean.clone();
                cols[e.bad_arg][index] = bad;
                let want = (e.plain)(&element(&cols, index)).unwrap_err();
                let mut out = vec![0.0; n];
                let r = call(&e, &cols, &mut out).unwrap();
                assert_eq!(
                    r,
                    Some(ElementError { index, error: want }),
                    "{} {index} {bad}",
                    e.name
                );
                for i in 0..n {
                    if i == index {
                        assert!(out[i].is_nan());
                    } else {
                        assert_eq!(out[i].to_bits(), reference[i].to_bits(), "{} {i}", e.name);
                    }
                }
            }
        }
    }
}

#[test]
fn the_first_bad_index_is_returned() {
    for e in table() {
        let rows: Vec<Vec<f64>> = fixture_rows(e.name)
            .into_iter()
            .filter(|x| (e.plain)(x).is_ok())
            .collect();
        let mut cols = columns(&rows, 130);
        cols[e.bad_arg][100] = f64::NAN;
        cols[e.bad_arg][70] = f64::INFINITY;
        let mut out = vec![0.0; 130];
        let r = call(&e, &cols, &mut out).unwrap().unwrap();
        assert_eq!(r.index, 70, "{}", e.name);
        assert!(out[70].is_nan() && out[100].is_nan());
    }
}

#[test]
fn a_wrong_length_is_an_error_and_writes_nothing() {
    for e in table() {
        let rows = fixture_rows(e.name);
        let n = 5;
        for k in 0..e.args.len() {
            for found in [0, n - 1, n + 1] {
                let mut cols = columns(&rows, n);
                cols[k].truncate(found);
                while cols[k].len() < found {
                    cols[k].push(1.0);
                }
                let mut out = vec![7.0; n];
                let err = call(&e, &cols, &mut out).unwrap_err();
                assert_eq!(
                    err,
                    BatchError::LengthMismatch {
                        argument: e.args[k],
                        expected: n,
                        found
                    },
                    "{}",
                    e.name
                );
                assert!(
                    out.iter().all(|v| v.to_bits() == 7.0_f64.to_bits()),
                    "{}",
                    e.name
                );
                assert_ne!(err.to_string(), "");
            }
        }
        // A result slice of another length is reported on the first input that differs.
        let cols = columns(&rows, n);
        let mut out = vec![7.0; n + 1];
        let err = call(&e, &cols, &mut out).unwrap_err();
        assert_eq!(
            err,
            BatchError::LengthMismatch {
                argument: e.args[0],
                expected: n + 1,
                found: n
            }
        );
    }
}

#[test]
fn the_kernel_is_scalar() {
    assert_eq!(batch_kernel(), "scalar");
}
