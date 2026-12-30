import XCTest

@testable import RiceMathPressure

/// Replays the rows of tests/data/*.tsv, the same data as the tests of the Java package.
final class ReplayTests: XCTestCase {
    /// Relative 1e-9; a result near 0 may differ by 1e-12 of the largest input (cancellation).
    func close(_ got: Double, _ want: Double, _ scale: Double) -> Bool {
        abs(got - want) <= 1e-9 * abs(want) + 1e-12 * scale
    }

    /// The same rule for a result of `Float` numbers: relative 1e-3, and 1e-6 of the largest input.
    func closeFloat(_ got: Double, _ want: Double, _ scale: Double) -> Bool {
        abs(got - want) <= 1e-3 * abs(want) + 1e-6 * scale
    }

    func testReplayOfTheReferenceRows() throws {
        var rows = 0
        var seen = Set<String>()
        for file in ["cylinder", "thickness", "external", "piping"] {
            let lines = try readLines("tests/data/\(file).tsv")
            for line in lines.dropFirst() {
                let c = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
                guard c.count >= 6 else { continue }
                guard let call = doubleCalls[c[0]], let floatCall = floatCalls[c[0]] else {
                    XCTFail("no Swift call for \(c[0])")
                    continue
                }
                let options = c[2] == "-" ? [] : c[2].split(separator: ":").map(String.init)
                let values = c[3].split(separator: ";").compactMap { Double($0) }
                let scale = values.map { abs($0) }.max() ?? 0
                guard let want = Double(c[5]) else {
                    XCTFail("\(c[0]) \(c[1]): the value is not a number")
                    continue
                }
                let label = "\(c[0]) \(c[1]) \(c[4])"
                let got = number(try call(values, options), field: c[4])
                XCTAssertTrue(got.map { close($0, want, scale) } ?? false, "\(label): got \(String(describing: got)), expected \(want)")
                let gotFloat = number(try floatCall(values, options), field: c[4])
                XCTAssertTrue(
                    gotFloat.map { closeFloat($0, want, scale) } ?? false,
                    "\(label) (Float): got \(String(describing: gotFloat)), expected \(want)")
                if let uncertainCall = uncertainCalls[c[0]] {
                    let gotU = number(try uncertainCall(values, options), field: c[4])
                    XCTAssertTrue(
                        gotU.map { close($0, want, scale) } ?? false,
                        "\(label) (Measured): got \(String(describing: gotU)), expected \(want)")
                }
                seen.insert(c[0])
                rows += 1
            }
        }
        XCTAssertGreaterThan(rows, 100, "the replay read too few rows")
        for name in try headerNames().plain where !seen.contains(name) {
            print("NO REPLAY DATA: \(name): no row in tests/data/*.tsv; the coverage test checks it")
        }
        print("replay: \(rows) rows")
    }
}
