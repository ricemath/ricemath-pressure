import Foundation
import XCTest

@testable import RiceMathPressure

struct TestFault: Error, CustomStringConvertible {
    let description: String
}

/// The root of the repository: this file is swift/tests/RiceMathPressureTests/TestSupport.swift.
let repoRoot: URL = {
    var url = URL(fileURLWithPath: #filePath)
    for _ in 0..<4 {
        url.deleteLastPathComponent()
    }
    return url
}()

func readText(_ relative: String) throws -> String {
    try String(contentsOf: repoRoot.appendingPathComponent(relative), encoding: .utf8)
}

func readLines(_ relative: String) throws -> [String] {
    try readText(relative).split(separator: "\n").map(String.init)
}

func lowerCamel(_ snake: String) -> String {
    let words = snake.split(separator: "_").map(String.init)
    guard let first = words.first else { return snake }
    return first + words.dropFirst().map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
}

/// The member of an enum that an option of the data names: an exact match first, then a part.
func option<T: CaseIterable & RawRepresentable>(_ options: [String], _ index: Int) throws -> T
where T.RawValue == Int32 {
    guard options.indices.contains(index) else {
        throw TestFault(description: "option \(index) is missing")
    }
    let want = options[index].replacingOccurrences(of: "_", with: "").lowercased()
    let names = T.allCases.map { (member: $0, name: "\($0)".lowercased()) }
    if let exact = names.first(where: { $0.name == want }) {
        return exact.member
    }
    if let part = names.first(where: { $0.name.contains(want) }) {
        return part.member
    }
    throw TestFault(description: "no member for option \(options[index])")
}

/// The number of a field of a result (or the result itself), for the replay.
func number(_ result: Any, field: String) -> Double? {
    if let value = result as? Double { return value }
    if let value = result as? Float { return Double(value) }
    if let value = result as? Uncertain { return value.value }
    let child = Mirror(reflecting: result).children.first { $0.label == lowerCamel(field) }
    guard let found = child?.value else { return nil }
    if let value = found as? Double { return value }
    if let value = found as? Float { return Double(value) }
    if let value = found as? Bool { return value ? 1 : 0 }
    if let value = found as? Uncertain { return value.value }
    if let value = found as? any RawRepresentable<Int32> { return Double(value.rawValue) }
    return nil
}

/// The names of the functions of the C header: plain, with an uncertain form, and the other calls.
struct HeaderNames {
    var all: [String] = []
    var plain: [String] = []
    var uncertain: Set<String> = []
}

func headerNames() throws -> HeaderNames {
    let text = try readText("capi/include/ricemath_pressure.h")
    let pattern = try NSRegularExpression(
        pattern: "^int32_t rm_pressure_(\\w+)\\(", options: [.anchorsMatchLines])
    var names = HeaderNames()
    let whole = NSRange(text.startIndex..., in: text)
    for match in pattern.matches(in: text, range: whole) {
        guard let range = Range(match.range(at: 1), in: text) else { continue }
        let name = String(text[range])
        names.all.append(name)
        if name.hasSuffix("_propagate") {
            names.uncertain.insert(String(name.dropLast(10)))
        } else if !(name.hasPrefix("settings_") || name.hasSuffix("_u") || name.hasSuffix("_batch")) {
            names.plain.append(name)
        }
    }
    return names
}
