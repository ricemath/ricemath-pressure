import CRiceMathPressure

/// The kind of an error of the library.
public enum PressureErrorKind: Sendable, Equatable {
    case outOfRange
    case notFinite
    case badSetting
    case badStdDev
    case badCorrelation
    case unavailable
    case lengthMismatch
    case config
    case nullPointer
    case internalError
    case bufferTooSmall
    case unknown

    init(status: Int32) {
        switch status {
        case 1: self = .outOfRange
        case 2: self = .notFinite
        case 3: self = .badSetting
        case 10: self = .badStdDev
        case 11: self = .badCorrelation
        case 12: self = .unavailable
        case 13: self = .lengthMismatch
        case 20...29: self = .config
        case 100: self = .nullPointer
        case 101: self = .internalError
        case 102: self = .bufferTooSmall
        default: self = .unknown
        }
    }
}

/// An error of a call: the kind, the name of the argument and the reason.
public struct PressureError: Error, Sendable, Equatable, CustomStringConvertible {
    public let kind: PressureErrorKind
    public let status: Int32
    public let argument: String
    public let reason: String
    /// For a bulk call: the index of the first row that failed.
    public let index: Int?

    public var description: String {
        "\(kind): argument \(argument): \(reason)"
    }

    init(kind: PressureErrorKind, status: Int32, argument: String, reason: String, index: Int? = nil) {
        self.kind = kind
        self.status = status
        self.argument = argument
        self.reason = reason
        self.index = index
    }
}

/// A number with a standard deviation.
public struct Measured: Sendable, Equatable {
    public var value: Double
    public var stdDev: Double

    public init(_ value: Double, stdDev: Double = 0) {
        self.value = value
        self.stdDev = stdDev
    }

    /// A number with no standard deviation.
    public static func exact(_ value: Double) -> Measured {
        Measured(value, stdDev: 0)
    }
}

/// The kind of a warning on a result.
public enum WarningKind: Sendable, Equatable {
    case nearLimit
    case outsideCalibration
    case other
}

/// A note on a result: the kind and the name of the input that causes it.
public struct Warning: Sendable, Equatable {
    public let kind: WarningKind
    public let input: String
}

/// A result with a standard deviation and an optional note.
public struct Uncertain: Sendable, Equatable {
    public let value: Double
    public let stdDev: Double
    public let warning: Warning?
}

func fixedText<T>(_ value: T) -> String {
    var copy = value
    return withUnsafeBytes(of: &copy) { raw in
        String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
    }
}

func detailError(_ status: Int32, _ detail: rm_pressure_detail, index: Int? = nil) -> PressureError {
    PressureError(
        kind: PressureErrorKind(status: status), status: status,
        argument: fixedText(detail.argument), reason: fixedText(detail.reason), index: index)
}

func invoke(_ body: (UnsafeMutablePointer<rm_pressure_detail>) -> Int32) throws {
    var detail = rm_pressure_detail()
    let status = withUnsafeMutablePointer(to: &detail) { body($0) }
    if status != 0 {
        throw detailError(status, detail)
    }
}

func member<T: RawRepresentable>(_ code: Int32) throws -> T where T.RawValue == Int32 {
    guard let found = T(rawValue: code) else {
        throw PressureError(
            kind: .internalError, status: 101, argument: "result", reason: "unknown code \(code)")
    }
    return found
}

func cMeasured(_ number: Measured) -> rm_pressure_measured {
    rm_pressure_measured(value: number.value, std_dev: number.stdDev)
}

func makeUncertain<T>(_ value: Double, _ stdDev: Double, _ kind: Int32, _ input: T) -> Uncertain {
    var warning: Warning?
    switch kind {
    case 0: warning = nil
    case 1: warning = Warning(kind: .nearLimit, input: fixedText(input))
    case 2: warning = Warning(kind: .outsideCalibration, input: fixedText(input))
    default: warning = Warning(kind: .other, input: fixedText(input))
    }
    return Uncertain(value: value, stdDev: stdDev, warning: warning)
}

func fromC(_ number: rm_pressure_uncertain) -> Uncertain {
    makeUncertain(number.value, number.std_dev, number.warning_kind, number.warning_input)
}

func fromField(_ field: rm_pressure_field) throws -> Uncertain {
    if field.status != 0 {
        throw PressureError(
            kind: PressureErrorKind(status: field.status), status: field.status,
            argument: "result", reason: "an output failed")
    }
    return makeUncertain(field.value, field.std_dev, field.warning_kind, field.warning_input)
}

typealias UncertainBody = (UnsafeMutablePointer<rm_pressure_uncertain>, UnsafeMutablePointer<rm_pressure_detail>) -> Int32
typealias FieldsBody = (UnsafeMutablePointer<rm_pressure_field>, UnsafeMutablePointer<rm_pressure_detail>) -> Int32
typealias PropagateInputs = (UnsafePointer<Double>, UnsafePointer<Double>, UnsafePointer<Double>?, UnsafeMutablePointer<Double>)
typealias PropagateScalarBody = (
    UnsafePointer<Double>, UnsafePointer<Double>, UnsafePointer<Double>?,
    UnsafeMutablePointer<rm_pressure_uncertain>, UnsafeMutablePointer<Double>,
    UnsafeMutablePointer<rm_pressure_detail>
) -> Int32
typealias PropagateFieldsBody = (
    UnsafePointer<Double>, UnsafePointer<Double>, UnsafePointer<Double>?,
    UnsafeMutablePointer<rm_pressure_field>, UnsafeMutablePointer<Double>,
    UnsafeMutablePointer<rm_pressure_detail>
) -> Int32

func uncertainScalar(_ body: UncertainBody) throws -> Uncertain {
    var out = rm_pressure_uncertain()
    try invoke { detail in withUnsafeMutablePointer(to: &out) { body($0, detail) } }
    return fromC(out)
}

func uncertainFields(count: Int, _ body: FieldsBody) throws -> [Uncertain] {
    var out = [rm_pressure_field](repeating: rm_pressure_field(), count: count)
    try invoke { detail in
        out.withUnsafeMutableBufferPointer { body($0.baseAddress!, detail) }
    }
    return try out.map(fromField)
}

func withInputs<R>(
    _ numbers: [Measured], _ correlation: [[Double]]?, outputs: Int,
    _ body: (UnsafePointer<Double>, UnsafePointer<Double>, UnsafePointer<Double>?, UnsafeMutablePointer<Double>) throws -> R
) throws -> R {
    let count = numbers.count
    var flat: [Double]?
    if let matrix = correlation {
        guard matrix.count == count, matrix.allSatisfy({ $0.count == count }) else {
            throw PressureError(
                kind: .badCorrelation, status: 11, argument: "correlation",
                reason: "need \(count) x \(count) values")
        }
        flat = matrix.flatMap { $0 }
    }
    let values = numbers.map(\.value)
    let deviations = numbers.map(\.stdDev)
    var gradient = [Double](repeating: 0, count: count * outputs)
    return try values.withUnsafeBufferPointer { vp in
        try deviations.withUnsafeBufferPointer { sp in
            try gradient.withUnsafeMutableBufferPointer { gp in
                if let flat {
                    return try flat.withUnsafeBufferPointer { cp in
                        try body(vp.baseAddress!, sp.baseAddress!, cp.baseAddress!, gp.baseAddress!)
                    }
                }
                return try body(vp.baseAddress!, sp.baseAddress!, nil, gp.baseAddress!)
            }
        }
    }
}

func propagateScalar(
    _ numbers: [Measured], _ correlation: [[Double]]?, _ body: PropagateScalarBody
) throws -> Uncertain {
    var out = rm_pressure_uncertain()
    try withInputs(numbers, correlation, outputs: 1) { values, deviations, matrix, gradient in
        try invoke { detail in
            withUnsafeMutablePointer(to: &out) {
                body(values, deviations, matrix, $0, gradient, detail)
            }
        }
    }
    return fromC(out)
}

func propagateFields(
    _ numbers: [Measured], _ correlation: [[Double]]?, count: Int, _ body: PropagateFieldsBody
) throws -> [Uncertain] {
    var out = [rm_pressure_field](repeating: rm_pressure_field(), count: count)
    try withInputs(numbers, correlation, outputs: count) { values, deviations, matrix, gradient in
        try invoke { detail in
            out.withUnsafeMutableBufferPointer {
                body(values, deviations, matrix, $0.baseAddress!, gradient, detail)
            }
        }
    }
    return try out.map(fromField)
}

typealias BatchBody = (
    [UnsafePointer<Double>], Int, UnsafeMutablePointer<Double>, UnsafeMutablePointer<Int>,
    UnsafeMutablePointer<rm_pressure_detail>
) -> Int32

private func withPointers<R>(
    _ arrays: ArraySlice<[Double]>, _ done: [UnsafePointer<Double>],
    _ body: ([UnsafePointer<Double>]) throws -> R
) rethrows -> R {
    guard let first = arrays.first else {
        return try body(done)
    }
    return try first.withUnsafeBufferPointer { buffer in
        try withPointers(arrays.dropFirst(), done + [buffer.baseAddress!], body)
    }
}

func runBatch(_ inputs: [[Double]], _ body: BatchBody) throws -> [Double] {
    let count = inputs.first?.count ?? 0
    guard inputs.allSatisfy({ $0.count == count }) else {
        throw PressureError(
            kind: .lengthMismatch, status: 13, argument: "inputs",
            reason: "the arrays have not the same length")
    }
    if count == 0 {
        return []
    }
    var out = [Double](repeating: 0, count: count)
    var bad = 0
    var detail = rm_pressure_detail()
    let status = withPointers(inputs[...], []) { pointers in
        out.withUnsafeMutableBufferPointer { buffer in
            body(pointers, count, buffer.baseAddress!, &bad, &detail)
        }
    }
    if status != 0 {
        throw detailError(status, detail, index: bad)
    }
    return out
}
