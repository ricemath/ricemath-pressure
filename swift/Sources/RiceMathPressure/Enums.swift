// DO NOT EDIT: written by tools/gen_swift.py from capi/include/ricemath_pressure.h.

import CRiceMathPressure

/// A choice of the C library: Shape.
public enum Shape: Int32, Sendable, CaseIterable {
    case cylinder = 0
    case sphere = 1
}

/// A choice of the C library: Ends.
public enum Ends: Int32, Sendable, CaseIterable {
    case open = 0
    case closed = 1
    case planeStrain = 2
}

/// A choice of the C library: CoverEdge.
public enum CoverEdge: Int32, Sendable, CaseIterable {
    case clamped = 0
    case freeTurning = 1
}

/// A choice of the C library: CollapseFormula.
public enum CollapseFormula: Int32, Sendable, CaseIterable {
    case longTube = 0
    case finiteLength = 1
}

/// A choice of the C library: Criterion.
public enum Criterion: Int32, Sendable, CaseIterable {
    case tresca = 0
    case vonMisesClosedEnds = 1
}

/// A choice of the C library: LengthLimitKind.
public enum LengthLimitKind: Int32, Sendable, CaseIterable {
    case any = 0
    case limited = 1
}

