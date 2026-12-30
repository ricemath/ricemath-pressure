import XCTest

@testable import RiceMathPressure

/// Reads the C header when it runs: each function needs a call in the wrapper, or a reason.
final class CoverageTests: XCTestCase {
    func reasons() throws -> [String: String] {
        var table: [String: String] = [:]
        for line in try readLines("swift/not-in-this-package.tsv") where !line.hasPrefix("#") {
            let parts = line.split(separator: "\t", maxSplits: 1).map(String.init)
            XCTAssertEqual(parts.count, 2, "a line of not-in-this-package.tsv needs a function, a tab and a reason: \(line)")
            if parts.count == 2 { table[parts[0]] = parts[1] }
        }
        return table
    }

    func testEveryFunctionOfTheHeaderHasAWrapperOrAReason() throws {
        let names = try headerNames()
        XCTAssertFalse(names.all.isEmpty, "no function found in the header")
        XCTAssertFalse(names.uncertain.isEmpty, "no uncertain form found in the header")
        let folder = repoRoot.appendingPathComponent("swift/Sources/RiceMathPressure")
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".swift") }
        XCTAssertFalse(files.isEmpty, "no wrapper file found")
        var sources = ""
        for file in files {
            sources += try String(contentsOf: folder.appendingPathComponent(file), encoding: .utf8)
        }
        let reasons = try reasons()
        for name in reasons.keys {
            XCTAssertTrue(names.all.contains(name), "not-in-this-package.tsv names \(name), which is not in the header")
        }
        for name in names.all {
            if let reason = reasons[name] {
                XCTAssertFalse(reason.isEmpty, "\(name): the reason is empty")
            } else {
                XCTAssertTrue(
                    sources.contains("rm_pressure_\(name)("),
                    "\(name): no call in the wrapper and no line in swift/not-in-this-package.tsv")
            }
        }
    }

    func testFormsAgreeWithTheHeader() throws {
        let names = try headerNames()
        XCTAssertFalse(names.plain.isEmpty, "no plain function found in the header")
        for name in names.plain {
            XCTAssertNotNil(doubleCalls[name], "\(name): no Double call")
            XCTAssertNotNil(floatCalls[name], "\(name): no Float call")
            XCTAssertEqual(
                uncertainCalls[name] != nil, names.uncertain.contains(name),
                "\(name): the uncertain form differs from the header")
        }
        for name in names.uncertain {
            XCTAssertTrue(names.plain.contains(name), "\(name): uncertain form without plain function")
        }
    }
}
