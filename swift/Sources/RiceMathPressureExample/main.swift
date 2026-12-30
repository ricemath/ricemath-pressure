import RiceMathPressure

// A number gives a number: hoop stress at the bore of a thick cylinder, in Pa.
let hoop = try lameHoopStress(pI: 50e6, pO: 0, rI: 0.05, rO: 0.1, r: 0.05)
print("hoop stress: \(hoop) Pa")

// A Measured number gives a result with a standard deviation and an optional note.
let result = try lameHoopStress(
    pI: Measured(50e6, stdDev: 1e6), pO: .exact(0), rI: .exact(0.05), rO: .exact(0.1), r: .exact(0.05))
print("with uncertainty: \(result.value) Pa, standard deviation \(result.stdDev) Pa")
print("note: \(result.warning == nil ? "none" : "yes")")

// A wrong input throws a PressureError with the kind, the argument and the reason.
do {
    _ = try lameHoopStress(pI: 50e6, pO: 0, rI: 0.05, rO: 0.1, r: 0.5)
} catch let error as PressureError {
    print("error kind: \(error.kind)")
}
