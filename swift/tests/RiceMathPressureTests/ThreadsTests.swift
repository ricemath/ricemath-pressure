import XCTest

@testable import RiceMathPressure

final class ThreadsTests: XCTestCase {
    func testFourThreadsGetTheSameResults() async throws {
        let want = try lameHoopStress(pI: 5e7, pO: 0, rI: 0.05, rO: 0.1, r: 0.05)
        let wantU = try lameHoopStress(
            pI: Measured(5e7, stdDev: 1e6), pO: .exact(0), rI: .exact(0.05), rO: .exact(0.1), r: .exact(0.05))
        let bad = await withTaskGroup(of: Int.self) { group in
            for _ in 0..<4 {
                group.addTask {
                    var wrong = 0
                    for _ in 0..<2000 {
                        let one = try? lameHoopStress(pI: 5e7, pO: 0, rI: 0.05, rO: 0.1, r: 0.05)
                        let two = try? lameHoopStress(
                            pI: Measured(5e7, stdDev: 1e6), pO: .exact(0), rI: .exact(0.05),
                            rO: .exact(0.1), r: .exact(0.05))
                        if one != want || two != wantU { wrong += 1 }
                    }
                    return wrong
                }
            }
            return await group.reduce(0, +)
        }
        XCTAssertEqual(bad, 0, "wrong results")
    }
}
