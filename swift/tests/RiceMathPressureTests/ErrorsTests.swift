import XCTest

@testable import RiceMathPressure

final class ErrorsTests: XCTestCase {
    func kind(of body: () throws -> Void) -> PressureError? {
        do {
            try body()
        } catch let error as PressureError {
            return error
        } catch {
            XCTFail("not a PressureError: \(error)")
        }
        return nil
    }

    func testOutOfRange() {
        let error = kind { _ = try lameHoopStress(pI: 5e7, pO: 0, rI: 0.1, rO: 0.05, r: 0.05) }
        XCTAssertEqual(error?.kind, .outOfRange)
        XCTAssertFalse(error?.argument.isEmpty ?? true)
        XCTAssertFalse(error?.reason.isEmpty ?? true)
        XCTAssertTrue(error?.description.contains("outOfRange") ?? false)
    }

    func testNotANumber() {
        let error = kind { _ = try lameHoopStress(pI: .nan, pO: 0, rI: 0.05, rO: 0.1, r: 0.05) }
        XCTAssertNotNil(error, "a number that is not a number is refused")
        let infinite = kind { _ = try lameHoopStress(pI: .infinity, pO: 0, rI: 0.05, rO: 0.1, r: 0.05) }
        XCTAssertNotNil(infinite, "an infinite number is refused")
    }

    func testFloatForm() {
        let error = kind { _ = try lameHoopStress(pI: Float(5e7), pO: 0, rI: 0.1, rO: 0.05, r: 0.05) }
        XCTAssertEqual(error?.kind, .outOfRange)
    }

    func testBadStandardDeviation() {
        let bad = Measured(5e7, stdDev: -1)
        let error = kind {
            _ = try lameHoopStress(
                pI: bad, pO: .exact(0), rI: .exact(0.05), rO: .exact(0.1), r: .exact(0.05))
        }
        XCTAssertEqual(error?.kind, .badStdDev)
    }

    func testCorrelation() throws {
        let inputs: [Measured] = [Measured(5e7, stdDev: 1e6), .exact(0), .exact(0.05), .exact(0.1), .exact(0.05)]
        let wrong = kind {
            _ = try lameHoopStress(
                pI: inputs[0], pO: inputs[1], rI: inputs[2], rO: inputs[3], r: inputs[4], correlation: [[1]])
        }
        XCTAssertEqual(wrong?.kind, .badCorrelation)
        var identity = [[Double]](repeating: [Double](repeating: 0, count: 5), count: 5)
        for index in 0..<5 { identity[index][index] = 1 }
        let withMatrix = try lameHoopStress(
            pI: inputs[0], pO: inputs[1], rI: inputs[2], rO: inputs[3], r: inputs[4], correlation: identity)
        let without = try lameHoopStress(pI: inputs[0], pO: inputs[1], rI: inputs[2], rO: inputs[3], r: inputs[4])
        XCTAssertEqual(withMatrix.value, without.value, accuracy: 1e-6)
        XCTAssertEqual(withMatrix.stdDev, without.stdDev, accuracy: 1e-6 * without.stdDev)
        XCTAssertEqual(without.stdDev, 1.6666666666666667e6, accuracy: 1e-3)
        XCTAssertNil(without.warning)
    }

    func testStructResultsAndEnums() throws {
        let stresses = try thinWallMembraneStresses(p: 1e6, r: 0.5, t: 0.01, shape: .cylinder, ends: .closed)
        XCTAssertEqual(stresses.hoop, 5e7, accuracy: 1)
        let single = try thinWallMembraneStresses(p: Float(1e6), r: 0.5, t: 0.01, shape: .cylinder, ends: .closed)
        XCTAssertEqual(single.hoop, 5e7, accuracy: 5e3)
        let measured = try thinWallMembraneStresses(
            p: Measured(1e6, stdDev: 1e4), r: .exact(0.5), t: .exact(0.01), shape: .cylinder, ends: .closed)
        XCTAssertEqual(measured.hoop.value, 5e7, accuracy: 1)
        XCTAssertEqual(measured.hoop.stdDev, 5e5, accuracy: 1)
    }

    func testBulkCallsAgreeWithTheSingleCall() throws {
        let p = [1e6, 2e6, 3e6], r = [0.5, 0.5, 0.5], s = [1.4e8, 1.4e8, 1.4e8], e = [1.0, 0.85, 0.7]
        let bulk = try cylinderThicknessHoopBatch(p: p, r: r, s: s, e: e)
        XCTAssertEqual(bulk.count, 3)
        for index in 0..<3 {
            let single = try cylinderThicknessHoop(p: p[index], r: r[index], s: s[index], e: e[index])
            XCTAssertEqual(bulk[index], single, accuracy: 1e-12)
        }
        let floats = try cylinderThicknessHoopBatch(
            p: p.map(Float.init), r: r.map(Float.init), s: s.map(Float.init), e: e.map(Float.init))
        XCTAssertEqual(Double(floats[0]), bulk[0], accuracy: 1e-6)
        let none: [Double] = []
        XCTAssertEqual(try cylinderThicknessHoopBatch(p: none, r: none, s: none, e: none), none)
    }

    func testBulkCallErrors() {
        let mismatch = kind { _ = try cylinderThicknessHoopBatch(p: [1.0], r: [1.0, 2.0], s: [1.0], e: [1.0]) }
        XCTAssertEqual(mismatch?.kind, .lengthMismatch)
        let bad = kind {
            _ = try cylinderThicknessHoopBatch(p: [1e6, -1.0], r: [0.5, 0.5], s: [1.4e8, 1.4e8], e: [1.0, 1.0])
        }
        XCTAssertEqual(bad?.kind, .outOfRange)
        XCTAssertEqual(bad?.index, 1)
    }
}
