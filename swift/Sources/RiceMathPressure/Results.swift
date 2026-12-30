// DO NOT EDIT: written by tools/gen_swift.py from capi/include/ricemath_pressure.h.

import CRiceMathPressure

/// The result of a call: membrane.
public struct Membrane: Sendable, Equatable {
    public let hoop: Double
    public let axial: Double
    public let radial: Double
    init(_ c: rm_pressure_membrane) throws {
        hoop = c.hoop
        axial = c.axial
        radial = c.radial
    }
}

/// The result of a call with `Float` numbers: membrane.
public struct MembraneFloat: Sendable, Equatable {
    public let hoop: Float
    public let axial: Float
    public let radial: Float
    init(_ d: Membrane) {
        hoop = Float(d.hoop)
        axial = Float(d.axial)
        radial = Float(d.radial)
    }
}

/// The result of a call with `Measured` numbers: membrane.
public struct MembraneUncertain: Sendable, Equatable {
    public let hoop: Uncertain
    public let axial: Uncertain
    public let radial: Uncertain
}

/// The result of a call: thick sphere.
public struct ThickSphere: Sendable, Equatable {
    public let radial: Double
    public let hoop: Double
    init(_ c: rm_pressure_thick_sphere) throws {
        radial = c.radial
        hoop = c.hoop
    }
}

/// The result of a call with `Float` numbers: thick sphere.
public struct ThickSphereFloat: Sendable, Equatable {
    public let radial: Float
    public let hoop: Float
    init(_ d: ThickSphere) {
        radial = Float(d.radial)
        hoop = Float(d.hoop)
    }
}

/// The result of a call with `Measured` numbers: thick sphere.
public struct ThickSphereUncertain: Sendable, Equatable {
    public let radial: Uncertain
    public let hoop: Uncertain
}

/// The result of a call: bore check.
public struct BoreCheck: Sendable, Equatable {
    public let radial: Double
    public let hoop: Double
    public let axial: Double
    public let vonMises: Double
    public let tresca: Double
    public let safetyFactor: Double
    init(_ c: rm_pressure_bore_check) throws {
        radial = c.radial
        hoop = c.hoop
        axial = c.axial
        vonMises = c.von_mises
        tresca = c.tresca
        safetyFactor = c.safety_factor
    }
}

/// The result of a call with `Float` numbers: bore check.
public struct BoreCheckFloat: Sendable, Equatable {
    public let radial: Float
    public let hoop: Float
    public let axial: Float
    public let vonMises: Float
    public let tresca: Float
    public let safetyFactor: Float
    init(_ d: BoreCheck) {
        radial = Float(d.radial)
        hoop = Float(d.hoop)
        axial = Float(d.axial)
        vonMises = Float(d.vonMises)
        tresca = Float(d.tresca)
        safetyFactor = Float(d.safetyFactor)
    }
}

/// The result of a call with `Measured` numbers: bore check.
public struct BoreCheckUncertain: Sendable, Equatable {
    public let radial: Uncertain
    public let hoop: Uncertain
    public let axial: Uncertain
    public let vonMises: Uncertain
    public let tresca: Uncertain
    public let safetyFactor: Uncertain
}

/// The result of a call: compound stresses.
public struct CompoundStresses: Sendable, Equatable {
    public let radial: Double
    public let hoop: Double
    init(_ c: rm_pressure_compound_stresses) throws {
        radial = c.radial
        hoop = c.hoop
    }
}

/// The result of a call with `Float` numbers: compound stresses.
public struct CompoundStressesFloat: Sendable, Equatable {
    public let radial: Float
    public let hoop: Float
    init(_ d: CompoundStresses) {
        radial = Float(d.radial)
        hoop = Float(d.hoop)
    }
}

/// The result of a call with `Measured` numbers: compound stresses.
public struct CompoundStressesUncertain: Sendable, Equatable {
    public let radial: Uncertain
    public let hoop: Uncertain
}

/// The result of a call: head stresses.
public struct HeadStresses: Sendable, Equatable {
    public let crown: Double
    public let equatorMeridian: Double
    public let equatorHoop: Double
    init(_ c: rm_pressure_head_stresses) throws {
        crown = c.crown
        equatorMeridian = c.equator_meridian
        equatorHoop = c.equator_hoop
    }
}

/// The result of a call with `Float` numbers: head stresses.
public struct HeadStressesFloat: Sendable, Equatable {
    public let crown: Float
    public let equatorMeridian: Float
    public let equatorHoop: Float
    init(_ d: HeadStresses) {
        crown = Float(d.crown)
        equatorMeridian = Float(d.equatorMeridian)
        equatorHoop = Float(d.equatorHoop)
    }
}

/// The result of a call with `Measured` numbers: head stresses.
public struct HeadStressesUncertain: Sendable, Equatable {
    public let crown: Uncertain
    public let equatorMeridian: Uncertain
    public let equatorHoop: Uncertain
}

/// The result of a call: cone stresses.
public struct ConeStresses: Sendable, Equatable {
    public let hoop: Double
    public let meridian: Double
    init(_ c: rm_pressure_cone_stresses) throws {
        hoop = c.hoop
        meridian = c.meridian
    }
}

/// The result of a call with `Float` numbers: cone stresses.
public struct ConeStressesFloat: Sendable, Equatable {
    public let hoop: Float
    public let meridian: Float
    init(_ d: ConeStresses) {
        hoop = Float(d.hoop)
        meridian = Float(d.meridian)
    }
}

/// The result of a call with `Measured` numbers: cone stresses.
public struct ConeStressesUncertain: Sendable, Equatable {
    public let hoop: Uncertain
    public let meridian: Uncertain
}

/// The result of a call: opening balance.
public struct OpeningBalance: Sendable, Equatable {
    public let removed: Double
    public let shell: Double
    public let nozzle: Double
    public let extra: Double
    public let spare: Double
    public let difference: Double
    init(_ c: rm_pressure_opening_balance) throws {
        removed = c.removed
        shell = c.shell
        nozzle = c.nozzle
        extra = c.extra
        spare = c.spare
        difference = c.difference
    }
}

/// The result of a call with `Float` numbers: opening balance.
public struct OpeningBalanceFloat: Sendable, Equatable {
    public let removed: Float
    public let shell: Float
    public let nozzle: Float
    public let extra: Float
    public let spare: Float
    public let difference: Float
    init(_ d: OpeningBalance) {
        removed = Float(d.removed)
        shell = Float(d.shell)
        nozzle = Float(d.nozzle)
        extra = Float(d.extra)
        spare = Float(d.spare)
        difference = Float(d.difference)
    }
}

/// The result of a call with `Measured` numbers: opening balance.
public struct OpeningBalanceUncertain: Sendable, Equatable {
    public let removed: Uncertain
    public let shell: Uncertain
    public let nozzle: Uncertain
    public let extra: Uncertain
    public let spare: Uncertain
    public let difference: Uncertain
}

/// The result of a call: bolt loads.
public struct BoltLoads: Sendable, Equatable {
    public let operating: Double
    public let seating: Double
    public let governing: Double
    public let boltArea: Double
    init(_ c: rm_pressure_bolt_loads) throws {
        operating = c.operating
        seating = c.seating
        governing = c.governing
        boltArea = c.bolt_area
    }
}

/// The result of a call with `Float` numbers: bolt loads.
public struct BoltLoadsFloat: Sendable, Equatable {
    public let operating: Float
    public let seating: Float
    public let governing: Float
    public let boltArea: Float
    init(_ d: BoltLoads) {
        operating = Float(d.operating)
        seating = Float(d.seating)
        governing = Float(d.governing)
        boltArea = Float(d.boltArea)
    }
}

/// The result of a call with `Measured` numbers: bolt loads.
public struct BoltLoadsUncertain: Sendable, Equatable {
    public let operating: Uncertain
    public let seating: Uncertain
    public let governing: Uncertain
    public let boltArea: Uncertain
}

/// The result of a call: collapse result.
public struct CollapseResult: Sendable, Equatable {
    public let pressure: Double
    public let governing: CollapseFormula
    init(_ c: rm_pressure_collapse_result) throws {
        pressure = c.pressure
        governing = try member(c.governing)
    }
}

/// The result of a call with `Float` numbers: collapse result.
public struct CollapseResultFloat: Sendable, Equatable {
    public let pressure: Float
    public let governing: CollapseFormula
    init(_ d: CollapseResult) {
        pressure = Float(d.pressure)
        governing = d.governing
    }
}

/// The result of a call with `Measured` numbers: collapse result.
public struct CollapseResultUncertain: Sendable, Equatable {
    public let pressure: Uncertain
}

/// The result of a call: length limit.
public struct LengthLimit: Sendable, Equatable {
    public let kind: LengthLimitKind
    public let length: Double
    init(_ c: rm_pressure_length_limit) throws {
        kind = try member(c.kind)
        length = c.length
    }
}

/// The result of a call with `Float` numbers: length limit.
public struct LengthLimitFloat: Sendable, Equatable {
    public let kind: LengthLimitKind
    public let length: Float
    init(_ d: LengthLimit) {
        kind = d.kind
        length = Float(d.length)
    }
}

/// The result of a call with `Measured` numbers: length limit.
public struct LengthLimitUncertain: Sendable, Equatable {
    public let length: Uncertain
}

/// The result of a call: autofrettage residual.
public struct AutofrettageResidual: Sendable, Equatable {
    public let radial: Double
    public let hoop: Double
    public let boreReyields: Bool
    init(_ c: rm_pressure_autofrettage_residual) throws {
        radial = c.radial
        hoop = c.hoop
        boreReyields = c.bore_reyields != 0
    }
}

/// The result of a call with `Float` numbers: autofrettage residual.
public struct AutofrettageResidualFloat: Sendable, Equatable {
    public let radial: Float
    public let hoop: Float
    public let boreReyields: Bool
    init(_ d: AutofrettageResidual) {
        radial = Float(d.radial)
        hoop = Float(d.hoop)
        boreReyields = d.boreReyields
    }
}

/// The result of a call with `Measured` numbers: autofrettage residual.
public struct AutofrettageResidualUncertain: Sendable, Equatable {
    public let radial: Uncertain
    public let hoop: Uncertain
}

/// The result of a call: thermal stresses.
public struct ThermalStresses: Sendable, Equatable {
    public let radial: Double
    public let hoop: Double
    public let axial: Double
    init(_ c: rm_pressure_thermal_stresses) throws {
        radial = c.radial
        hoop = c.hoop
        axial = c.axial
    }
}

/// The result of a call with `Float` numbers: thermal stresses.
public struct ThermalStressesFloat: Sendable, Equatable {
    public let radial: Float
    public let hoop: Float
    public let axial: Float
    init(_ d: ThermalStresses) {
        radial = Float(d.radial)
        hoop = Float(d.hoop)
        axial = Float(d.axial)
    }
}

/// The result of a call with `Measured` numbers: thermal stresses.
public struct ThermalStressesUncertain: Sendable, Equatable {
    public let radial: Uncertain
    public let hoop: Uncertain
    public let axial: Uncertain
}

/// The result of a call: sustained check.
public struct SustainedCheck: Sendable, Equatable {
    public let ratio: Double
    public let margin: Double
    init(_ c: rm_pressure_sustained_check) throws {
        ratio = c.ratio
        margin = c.margin
    }
}

/// The result of a call with `Float` numbers: sustained check.
public struct SustainedCheckFloat: Sendable, Equatable {
    public let ratio: Float
    public let margin: Float
    init(_ d: SustainedCheck) {
        ratio = Float(d.ratio)
        margin = Float(d.margin)
    }
}

/// The result of a call with `Measured` numbers: sustained check.
public struct SustainedCheckUncertain: Sendable, Equatable {
    public let ratio: Uncertain
    public let margin: Uncertain
}

/// The result of a call: saddle moments.
public struct SaddleMoments: Sendable, Equatable {
    public let midspan: Double
    public let saddle: Double
    init(_ c: rm_pressure_saddle_moments) throws {
        midspan = c.midspan
        saddle = c.saddle
    }
}

/// The result of a call with `Float` numbers: saddle moments.
public struct SaddleMomentsFloat: Sendable, Equatable {
    public let midspan: Float
    public let saddle: Float
    init(_ d: SaddleMoments) {
        midspan = Float(d.midspan)
        saddle = Float(d.saddle)
    }
}

/// The result of a call with `Measured` numbers: saddle moments.
public struct SaddleMomentsUncertain: Sendable, Equatable {
    public let midspan: Uncertain
    public let saddle: Uncertain
}

