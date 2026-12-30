// DO NOT EDIT: written by tools/gen_swift.py from capi/include/ricemath_pressure.h.

import CRiceMathPressure

/// Batch pipe_pressure_thickness: inputs in Pa, m, Pa; results in m.
/// Each array has one number for each row; the arrays have the same length.
public func pipePressureThicknessBatch(p: [Double], dO: [Double], s: [Double]) throws -> [Double] {
    try runBatch([p, dO, s]) { a, n, out, bad, detail in
        rm_pressure_pipe_pressure_thickness_batch(a[0], a[1], a[2], n, out, bad, detail)
    }
}

/// Batch pipe_pressure_thickness: inputs in Pa, m, Pa; results in m. This form uses `Float` numbers.
public func pipePressureThicknessBatch(p: [Float], dO: [Float], s: [Float]) throws -> [Float] {
    try pipePressureThicknessBatch(p: p.map(Double.init), dO: dO.map(Double.init), s: s.map(Double.init)).map(Float.init)
}

/// Batch pipe_pressure_thickness_simple: inputs in Pa, m, Pa; results in m.
/// Each array has one number for each row; the arrays have the same length.
public func pipePressureThicknessSimpleBatch(p: [Double], dO: [Double], s: [Double]) throws -> [Double] {
    try runBatch([p, dO, s]) { a, n, out, bad, detail in
        rm_pressure_pipe_pressure_thickness_simple_batch(a[0], a[1], a[2], n, out, bad, detail)
    }
}

/// Batch pipe_pressure_thickness_simple: inputs in Pa, m, Pa; results in m. This form uses `Float` numbers.
public func pipePressureThicknessSimpleBatch(p: [Float], dO: [Float], s: [Float]) throws -> [Float] {
    try pipePressureThicknessSimpleBatch(p: p.map(Double.init), dO: dO.map(Double.init), s: s.map(Double.init)).map(Float.init)
}

/// Batch pipe_bending_stress: inputs in N m, N m, factors, factors, m^3; results in Pa.
/// Each array has one number for each row; the arrays have the same length.
public func pipeBendingStressBatch(mIn: [Double], mOut: [Double], iIn: [Double], iOut: [Double], z: [Double]) throws -> [Double] {
    try runBatch([mIn, mOut, iIn, iOut, z]) { a, n, out, bad, detail in
        rm_pressure_pipe_bending_stress_batch(a[0], a[1], a[2], a[3], a[4], n, out, bad, detail)
    }
}

/// Batch pipe_bending_stress: inputs in N m, N m, factors, factors, m^3; results in Pa. This form uses `Float` numbers.
public func pipeBendingStressBatch(mIn: [Float], mOut: [Float], iIn: [Float], iOut: [Float], z: [Float]) throws -> [Float] {
    try pipeBendingStressBatch(mIn: mIn.map(Double.init), mOut: mOut.map(Double.init), iIn: iIn.map(Double.init), iOut: iOut.map(Double.init), z: z.map(Double.init)).map(Float.init)
}

/// Batch pipe_displacement_stress: inputs in Pa; results in Pa.
/// Each array has one number for each row; the arrays have the same length.
public func pipeDisplacementStressBatch(sA: [Double], sB: [Double], sT: [Double]) throws -> [Double] {
    try runBatch([sA, sB, sT]) { a, n, out, bad, detail in
        rm_pressure_pipe_displacement_stress_batch(a[0], a[1], a[2], n, out, bad, detail)
    }
}

/// Batch pipe_displacement_stress: inputs in Pa; results in Pa. This form uses `Float` numbers.
public func pipeDisplacementStressBatch(sA: [Float], sB: [Float], sT: [Float]) throws -> [Float] {
    try pipeDisplacementStressBatch(sA: sA.map(Double.init), sB: sB.map(Double.init), sT: sT.map(Double.init)).map(Float.init)
}

/// Batch saddle_shear_stress: inputs in N, m, m; results in Pa.
/// Each array has one number for each row; the arrays have the same length.
public func saddleShearStressBatch(v: [Double], r: [Double], t: [Double]) throws -> [Double] {
    try runBatch([v, r, t]) { a, n, out, bad, detail in
        rm_pressure_saddle_shear_stress_batch(a[0], a[1], a[2], n, out, bad, detail)
    }
}

/// Batch saddle_shear_stress: inputs in N, m, m; results in Pa. This form uses `Float` numbers.
public func saddleShearStressBatch(v: [Float], r: [Float], t: [Float]) throws -> [Float] {
    try saddleShearStressBatch(v: v.map(Double.init), r: r.map(Double.init), t: t.map(Double.init)).map(Float.init)
}

/// Batch saddle_longitudinal_stress: inputs in N m, m, m, factor; results in Pa.
/// Each array has one number for each row; the arrays have the same length.
public func saddleLongitudinalStressBatch(m: [Double], r: [Double], t: [Double], k1: [Double]) throws -> [Double] {
    try runBatch([m, r, t, k1]) { a, n, out, bad, detail in
        rm_pressure_saddle_longitudinal_stress_batch(a[0], a[1], a[2], a[3], n, out, bad, detail)
    }
}

/// Batch saddle_longitudinal_stress: inputs in N m, m, m, factor; results in Pa. This form uses `Float` numbers.
public func saddleLongitudinalStressBatch(m: [Float], r: [Float], t: [Float], k1: [Float]) throws -> [Float] {
    try saddleLongitudinalStressBatch(m: m.map(Double.init), r: r.map(Double.init), t: t.map(Double.init), k1: k1.map(Double.init)).map(Float.init)
}

/// Batch cylinder_thickness_hoop: inputs in Pa, m, Pa, joint factor; results in m.
/// Each array has one number for each row; the arrays have the same length.
public func cylinderThicknessHoopBatch(p: [Double], r: [Double], s: [Double], e: [Double]) throws -> [Double] {
    try runBatch([p, r, s, e]) { a, n, out, bad, detail in
        rm_pressure_cylinder_thickness_hoop_batch(a[0], a[1], a[2], a[3], n, out, bad, detail)
    }
}

/// Batch cylinder_thickness_hoop: inputs in Pa, m, Pa, joint factor; results in m. This form uses `Float` numbers.
public func cylinderThicknessHoopBatch(p: [Float], r: [Float], s: [Float], e: [Float]) throws -> [Float] {
    try cylinderThicknessHoopBatch(p: p.map(Double.init), r: r.map(Double.init), s: s.map(Double.init), e: e.map(Double.init)).map(Float.init)
}

/// Batch cylinder_pressure_hoop: inputs in m, m, Pa, joint factor; results in Pa.
/// Each array has one number for each row; the arrays have the same length.
public func cylinderPressureHoopBatch(t: [Double], r: [Double], s: [Double], e: [Double]) throws -> [Double] {
    try runBatch([t, r, s, e]) { a, n, out, bad, detail in
        rm_pressure_cylinder_pressure_hoop_batch(a[0], a[1], a[2], a[3], n, out, bad, detail)
    }
}

/// Batch cylinder_pressure_hoop: inputs in m, m, Pa, joint factor; results in Pa. This form uses `Float` numbers.
public func cylinderPressureHoopBatch(t: [Float], r: [Float], s: [Float], e: [Float]) throws -> [Float] {
    try cylinderPressureHoopBatch(t: t.map(Double.init), r: r.map(Double.init), s: s.map(Double.init), e: e.map(Double.init)).map(Float.init)
}

