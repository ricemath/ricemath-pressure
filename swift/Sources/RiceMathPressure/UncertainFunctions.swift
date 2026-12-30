// DO NOT EDIT: written by tools/gen_swift.py from capi/include/ricemath_pressure.h.

import CRiceMathPressure

/// Thin-wall membrane stresses: p in Pa, r and t in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; r, t m; stresses Pa. Range: r > 0, t > 0; cylinder with plane strain is refused.
public func thinWallMembraneStresses(p: Measured, r: Measured, t: Measured, shape: Shape, ends: Ends, correlation: [[Double]]? = nil) throws -> MembraneUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 3) { out, detail in
            rm_pressure_thin_wall_membrane_stresses_u(cMeasured(p), cMeasured(r), cMeasured(t), shape.rawValue, ends.rawValue, out, detail)
        }
        return MembraneUncertain(hoop: u[0], axial: u[1], radial: u[2])
    }
    let u = try propagateFields([p, r, t], correlation, count: 3) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_thin_wall_membrane_stresses_propagate(values, deviations, matrix, shape.rawValue, ends.rawValue, out, gradient, detail)
    }
    return MembraneUncertain(hoop: u[0], axial: u[1], radial: u[2])
}

/// Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < eff <= 1.
public func thinWallRequiredThickness(p: Measured, r: Measured, sigmaAllow: Measured, jointEfficiency: Measured, shape: Shape, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_thin_wall_required_thickness_u(cMeasured(p), cMeasured(r), cMeasured(sigmaAllow), cMeasured(jointEfficiency), shape.rawValue, out, detail)
        }
    }
    return try propagateScalar([p, r, sigmaAllow, jointEfficiency], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_thin_wall_required_thickness_propagate(values, deviations, matrix, shape.rawValue, out, gradient, detail)
    }
}

/// Lame radial stress in Pa at radius r in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func lameRadialStress(pI: Measured, pO: Measured, rI: Measured, rO: Measured, r: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_lame_radial_stress_u(cMeasured(pI), cMeasured(pO), cMeasured(rI), cMeasured(rO), cMeasured(r), out, detail)
        }
    }
    return try propagateScalar([pI, pO, rI, rO, r], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_lame_radial_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Lame hoop stress in Pa at radius r in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func lameHoopStress(pI: Measured, pO: Measured, rI: Measured, rO: Measured, r: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_lame_hoop_stress_u(cMeasured(pI), cMeasured(pO), cMeasured(rI), cMeasured(rO), cMeasured(r), out, detail)
        }
    }
    return try propagateScalar([pI, pO, rI, rO, r], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_lame_hoop_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Axial stress of a thick cylinder in Pa.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o; nu in [-1, 1/2].
public func thickCylinderAxialStress(pI: Measured, pO: Measured, rI: Measured, rO: Measured, nu: Measured, ends: Ends, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_thick_cylinder_axial_stress_u(cMeasured(pI), cMeasured(pO), cMeasured(rI), cMeasured(rO), cMeasured(nu), ends.rawValue, out, detail)
        }
    }
    return try propagateScalar([pI, pO, rI, rO, nu], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_thick_cylinder_axial_stress_propagate(values, deviations, matrix, ends.rawValue, out, gradient, detail)
    }
}

/// Radial movement in m at radius r; e_modulus in Pa.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, E Pa; radii m; u m. Range: 0 < r_i < r_o, r_i <= r <= r_o, E > 0, nu in [-1, 1/2].
public func lameRadialDisplacement(pI: Measured, pO: Measured, rI: Measured, rO: Measured, r: Measured, eModulus: Measured, nu: Measured, ends: Ends, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_lame_radial_displacement_u(cMeasured(pI), cMeasured(pO), cMeasured(rI), cMeasured(rO), cMeasured(r), cMeasured(eModulus), cMeasured(nu), ends.rawValue, out, detail)
        }
    }
    return try propagateScalar([pI, pO, rI, rO, r, eModulus, nu], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_lame_radial_displacement_propagate(values, deviations, matrix, ends.rawValue, out, gradient, detail)
    }
}

/// Stresses at the bore of a thick cylinder; sy in Pa.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, Sy Pa; radii m; stresses Pa; n no unit. Range: 0 < r_i < r_o; nu in [-1, 1/2]; Sy > 0.
public func thickCylinderBoreCheck(pI: Measured, pO: Measured, rI: Measured, rO: Measured, nu: Measured, sy: Measured, ends: Ends, correlation: [[Double]]? = nil) throws -> BoreCheckUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 6) { out, detail in
            rm_pressure_thick_cylinder_bore_check_u(cMeasured(pI), cMeasured(pO), cMeasured(rI), cMeasured(rO), cMeasured(nu), cMeasured(sy), ends.rawValue, out, detail)
        }
        return BoreCheckUncertain(radial: u[0], hoop: u[1], axial: u[2], vonMises: u[3], tresca: u[4], safetyFactor: u[5])
    }
    let u = try propagateFields([pI, pO, rI, rO, nu, sy], correlation, count: 6) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_thick_cylinder_bore_check_propagate(values, deviations, matrix, ends.rawValue, out, gradient, detail)
    }
    return BoreCheckUncertain(radial: u[0], hoop: u[1], axial: u[2], vonMises: u[3], tresca: u[4], safetyFactor: u[5])
}

/// Stresses of a thick sphere at radius r in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func thickSphereStresses(pI: Measured, pO: Measured, rI: Measured, rO: Measured, r: Measured, correlation: [[Double]]? = nil) throws -> ThickSphereUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 2) { out, detail in
            rm_pressure_thick_sphere_stresses_u(cMeasured(pI), cMeasured(pO), cMeasured(rI), cMeasured(rO), cMeasured(r), out, detail)
        }
        return ThickSphereUncertain(radial: u[0], hoop: u[1])
    }
    let u = try propagateFields([pI, pO, rI, rO, r], correlation, count: 2) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_thick_sphere_stresses_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return ThickSphereUncertain(radial: u[0], hoop: u[1])
}

/// Contact pressure in Pa of a shrink fit; delta is the radial interference in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: delta, radii m; E, p Pa. Range: delta >= 0, 0 < r_i < r_c < r_o, E > 0, nu in [-1, 1/2].
public func compoundCylinderInterfacePressure(delta: Measured, rI: Measured, rC: Measured, rO: Measured, eInner: Measured, nuInner: Measured, eOuter: Measured, nuOuter: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_compound_cylinder_interface_pressure_u(cMeasured(delta), cMeasured(rI), cMeasured(rC), cMeasured(rO), cMeasured(eInner), cMeasured(nuInner), cMeasured(eOuter), cMeasured(nuOuter), out, detail)
        }
    }
    return try propagateScalar([delta, rI, rC, rO, eInner, nuInner, eOuter, nuOuter], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_compound_cylinder_interface_pressure_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Stresses of a compound cylinder at radius r in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: delta, radii m; E, p, stresses Pa. Range: as the interface pressure; r_i <= r <= r_o.
public func compoundCylinderStresses(delta: Measured, pI: Measured, pO: Measured, rI: Measured, rC: Measured, rO: Measured, eInner: Measured, nuInner: Measured, eOuter: Measured, nuOuter: Measured, r: Measured, correlation: [[Double]]? = nil) throws -> CompoundStressesUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 2) { out, detail in
            rm_pressure_compound_cylinder_stresses_u(cMeasured(delta), cMeasured(pI), cMeasured(pO), cMeasured(rI), cMeasured(rC), cMeasured(rO), cMeasured(eInner), cMeasured(nuInner), cMeasured(eOuter), cMeasured(nuOuter), cMeasured(r), out, detail)
        }
        return CompoundStressesUncertain(radial: u[0], hoop: u[1])
    }
    let u = try propagateFields([delta, pI, pO, rI, rC, rO, eInner, nuInner, eOuter, nuOuter, r], correlation, count: 2) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_compound_cylinder_stresses_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return CompoundStressesUncertain(radial: u[0], hoop: u[1])
}

/// Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; r, t m. Range: 0 <= p < s e, r > 0, s > 0, 0 < e <= 1.
public func cylinderThicknessHoop(p: Measured, r: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_cylinder_thickness_hoop_u(cMeasured(p), cMeasured(r), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([p, r, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_cylinder_thickness_hoop_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Pressure in Pa of a cylinder wall t in m for the hoop stress limit.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderPressureHoop(t: Measured, r: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_cylinder_pressure_hoop_u(cMeasured(t), cMeasured(r), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([t, r, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_cylinder_pressure_hoop_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Wall thickness in m of a closed-end cylinder for the axial stress limit.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderThicknessAxial(p: Measured, r: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_cylinder_thickness_axial_u(cMeasured(p), cMeasured(r), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([p, r, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_cylinder_thickness_axial_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderPressureAxial(t: Measured, r: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_cylinder_pressure_axial_u(cMeasured(t), cMeasured(r), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([t, r, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_cylinder_pressure_axial_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Wall thickness in m of a sphere.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; r, t m. Range: 0 <= p < 2 s e, r > 0, s > 0, 0 < e <= 1.
public func sphereThickness(p: Measured, r: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_sphere_thickness_u(cMeasured(p), cMeasured(r), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([p, r, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_sphere_thickness_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Pressure in Pa of a sphere wall t in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func spherePressure(t: Measured, r: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_sphere_pressure_u(cMeasured(t), cMeasured(r), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([t, r, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_sphere_pressure_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Membrane stresses of an ellipsoidal head; a and b in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; a, b, t m; result Pa. Range: p >= 0, a, b, t > 0.
public func ellipsoidalHeadStresses(p: Measured, a: Measured, b: Measured, t: Measured, correlation: [[Double]]? = nil) throws -> HeadStressesUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 3) { out, detail in
            rm_pressure_ellipsoidal_head_stresses_u(cMeasured(p), cMeasured(a), cMeasured(b), cMeasured(t), out, detail)
        }
        return HeadStressesUncertain(crown: u[0], equatorMeridian: u[1], equatorHoop: u[2])
    }
    let u = try propagateFields([p, a, b, t], correlation, count: 3) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_ellipsoidal_head_stresses_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return HeadStressesUncertain(crown: u[0], equatorMeridian: u[1], equatorHoop: u[2])
}

/// Thickness in m of an ellipsoidal head.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; a, b, t m. Range: p >= 0, a, b > 0, s > 0, 0 < e <= 1.
public func ellipsoidalHeadThickness(p: Measured, a: Measured, b: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_ellipsoidal_head_thickness_u(cMeasured(p), cMeasured(a), cMeasured(b), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([p, a, b, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_ellipsoidal_head_thickness_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Pressure in Pa of an ellipsoidal head of wall t in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: t, a, b m; s, P Pa. Range: t >= 0, a, b > 0, s > 0, 0 < e <= 1.
public func ellipsoidalHeadPressure(t: Measured, a: Measured, b: Measured, s: Measured, e: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_ellipsoidal_head_pressure_u(cMeasured(t), cMeasured(a), cMeasured(b), cMeasured(s), cMeasured(e), out, detail)
        }
    }
    return try propagateScalar([t, a, b, s, e], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_ellipsoidal_head_pressure_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Stresses of a cone; alpha in rad.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; r, t m; alpha rad. Range: p >= 0, r, t > 0, 0 <= alpha < pi/2.
public func conicalShellStresses(p: Measured, r: Measured, t: Measured, alpha: Measured, correlation: [[Double]]? = nil) throws -> ConeStressesUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 2) { out, detail in
            rm_pressure_conical_shell_stresses_u(cMeasured(p), cMeasured(r), cMeasured(t), cMeasured(alpha), out, detail)
        }
        return ConeStressesUncertain(hoop: u[0], meridian: u[1])
    }
    let u = try propagateFields([p, r, t, alpha], correlation, count: 2) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_conical_shell_stresses_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return ConeStressesUncertain(hoop: u[0], meridian: u[1])
}

/// Thickness in m of a cone; alpha in rad.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; r, t m; alpha rad. Range: p >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
public func conicalShellThickness(p: Measured, r: Measured, s: Measured, e: Measured, alpha: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_conical_shell_thickness_u(cMeasured(p), cMeasured(r), cMeasured(s), cMeasured(e), cMeasured(alpha), out, detail)
        }
    }
    return try propagateScalar([p, r, s, e, alpha], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_conical_shell_thickness_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Pressure in Pa of a cone of wall t in m; alpha in rad.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: t, r m; s, P Pa; alpha rad. Range: t >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
public func conicalShellPressure(t: Measured, r: Measured, s: Measured, e: Measured, alpha: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_conical_shell_pressure_u(cMeasured(t), cMeasured(r), cMeasured(s), cMeasured(e), cMeasured(alpha), out, detail)
        }
    }
    return try propagateScalar([t, r, s, e, alpha], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_conical_shell_pressure_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Thickness in m of a flat circular cover.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; a, t m. Range: p > 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
public func flatCircularCoverThickness(p: Measured, a: Measured, s: Measured, e: Measured, nu: Measured, edge: CoverEdge, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_flat_circular_cover_thickness_u(cMeasured(p), cMeasured(a), cMeasured(s), cMeasured(e), cMeasured(nu), edge.rawValue, out, detail)
        }
    }
    return try propagateScalar([p, a, s, e, nu], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_flat_circular_cover_thickness_propagate(values, deviations, matrix, edge.rawValue, out, gradient, detail)
    }
}

/// Pressure in Pa of a flat circular cover of wall t in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: t, a m; s, P Pa. Range: t >= 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
public func flatCircularCoverPressure(t: Measured, a: Measured, s: Measured, e: Measured, nu: Measured, edge: CoverEdge, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_flat_circular_cover_pressure_u(cMeasured(t), cMeasured(a), cMeasured(s), cMeasured(e), cMeasured(nu), edge.rawValue, out, detail)
        }
    }
    return try propagateScalar([t, a, s, e, nu], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_flat_circular_cover_pressure_propagate(values, deviations, matrix, edge.rawValue, out, gradient, detail)
    }
}

/// Area balance of an opening in m^2.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: lengths m; areas m^2. Range: d, t > 0, width > d, other arguments >= 0.
public func openingAreaBalance(d: Measured, tR: Measured, t: Measured, width: Measured, tN: Measured, tRn: Measured, height: Measured, extra: Measured, correlation: [[Double]]? = nil) throws -> OpeningBalanceUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 6) { out, detail in
            rm_pressure_opening_area_balance_u(cMeasured(d), cMeasured(tR), cMeasured(t), cMeasured(width), cMeasured(tN), cMeasured(tRn), cMeasured(height), cMeasured(extra), out, detail)
        }
        return OpeningBalanceUncertain(removed: u[0], shell: u[1], nozzle: u[2], extra: u[3], spare: u[4], difference: u[5])
    }
    let u = try propagateFields([d, tR, t, width, tN, tRn, height, extra], correlation, count: 6) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_opening_area_balance_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return OpeningBalanceUncertain(removed: u[0], shell: u[1], nozzle: u[2], extra: u[3], spare: u[4], difference: u[5])
}

/// Flange bolt loads in N and the bolt area in m^2.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: g, b m; stresses, p Pa; loads N; area m^2. Range: g, b, bolt_stress > 0, others >= 0.
public func flangeBoltLoads(g: Measured, b: Measured, p: Measured, gasketStressOperation: Measured, gasketStressSeating: Measured, boltStress: Measured, correlation: [[Double]]? = nil) throws -> BoltLoadsUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 4) { out, detail in
            rm_pressure_flange_bolt_loads_u(cMeasured(g), cMeasured(b), cMeasured(p), cMeasured(gasketStressOperation), cMeasured(gasketStressSeating), cMeasured(boltStress), out, detail)
        }
        return BoltLoadsUncertain(operating: u[0], seating: u[1], governing: u[2], boltArea: u[3])
    }
    let u = try propagateFields([g, b, p, gasketStressOperation, gasketStressSeating, boltStress], correlation, count: 4) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_flange_bolt_loads_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return BoltLoadsUncertain(operating: u[0], seating: u[1], governing: u[2], boltArea: u[3])
}

/// Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: E Pa; t, D m (D to the neutral axis); result Pa. Range: e>0, -1<=nu<=0.5, 0<t<d.
public func externalCollapseLong(e: Measured, nu: Measured, t: Measured, d: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_external_collapse_long_u(cMeasured(e), cMeasured(nu), cMeasured(t), cMeasured(d), out, detail)
        }
    }
    return try propagateScalar([e, nu, t, d], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_external_collapse_long_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Finite-length collapse pressure in Pa: e in Pa, t, d and length in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: E Pa; t, D, L m; result Pa. Range: as the long-tube formula, L/D > 0.45 sqrt(t/D).
public func externalCollapseFinite(e: Measured, nu: Measured, t: Measured, d: Measured, length: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_external_collapse_finite_u(cMeasured(e), cMeasured(nu), cMeasured(t), cMeasured(d), cMeasured(length), out, detail)
        }
    }
    return try propagateScalar([e, nu, t, d, length], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_external_collapse_finite_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Hoop strain at elastic collapse (no unit): d, t and length in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: lengths m; result has no unit. Range: 0<t<d, length>0.
public func externalStrainFactor(nu: Measured, d: Measured, t: Measured, length: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_external_strain_factor_u(cMeasured(nu), cMeasured(d), cMeasured(t), cMeasured(length), out, detail)
        }
    }
    return try propagateScalar([nu, d, t, length], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_external_strain_factor_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Autofrettage pressure in Pa: radii and c in m, sy in Pa.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, r_i<=c<=r_o, sy>0.
public func autofrettagePressure(rI: Measured, rO: Measured, c: Measured, sy: Measured, criterion: Criterion, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_autofrettage_pressure_u(cMeasured(rI), cMeasured(rO), cMeasured(c), cMeasured(sy), criterion.rawValue, out, detail)
        }
    }
    return try propagateScalar([rI, rO, c, sy], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_autofrettage_pressure_propagate(values, deviations, matrix, criterion.rawValue, out, gradient, detail)
    }
}

/// Residual stresses in Pa at radius r in m after autofrettage.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: radii m; stresses Pa. Range: as autofrettage_pressure, r_i<=r<=r_o.
public func autofrettageResidualStresses(rI: Measured, rO: Measured, c: Measured, sy: Measured, criterion: Criterion, r: Measured, correlation: [[Double]]? = nil) throws -> AutofrettageResidualUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 2) { out, detail in
            rm_pressure_autofrettage_residual_stresses_u(cMeasured(rI), cMeasured(rO), cMeasured(c), cMeasured(sy), criterion.rawValue, cMeasured(r), out, detail)
        }
        return AutofrettageResidualUncertain(radial: u[0], hoop: u[1])
    }
    let u = try propagateFields([rI, rO, c, sy, r], correlation, count: 2) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_autofrettage_residual_stresses_propagate(values, deviations, matrix, criterion.rawValue, out, gradient, detail)
    }
    return AutofrettageResidualUncertain(radial: u[0], hoop: u[1])
}

/// Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, sy>0.
public func fullYieldPressure(rI: Measured, rO: Measured, sy: Measured, criterion: Criterion, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_full_yield_pressure_u(cMeasured(rI), cMeasured(rO), cMeasured(sy), criterion.rawValue, out, detail)
        }
    }
    return try propagateScalar([rI, rO, sy], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_full_yield_pressure_propagate(values, deviations, matrix, criterion.rawValue, out, gradient, detail)
    }
}

/// Thermal stresses in Pa of a thick cylinder: dt in K, radii in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: E Pa; alpha 1/K; dT K; radii m; stresses Pa. Range: 0<r_i<r_o, r_i<=r<=r_o, e>0, alpha>0, -1<=nu<=0.5.
public func thickCylinderThermalStress(e: Measured, alpha: Measured, nu: Measured, rI: Measured, rO: Measured, dt: Measured, r: Measured, correlation: [[Double]]? = nil) throws -> ThermalStressesUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 3) { out, detail in
            rm_pressure_thick_cylinder_thermal_stress_u(cMeasured(e), cMeasured(alpha), cMeasured(nu), cMeasured(rI), cMeasured(rO), cMeasured(dt), cMeasured(r), out, detail)
        }
        return ThermalStressesUncertain(radial: u[0], hoop: u[1], axial: u[2])
    }
    let u = try propagateFields([e, alpha, nu, rI, rO, dt, r], correlation, count: 3) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_thick_cylinder_thermal_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return ThermalStressesUncertain(radial: u[0], hoop: u[1], axial: u[2])
}

/// Pipe wall in m for p and s in Pa and d_o in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; d_o, t m. Range: 0 <= p < s, d_o > 0, s > 0.
public func pipePressureThickness(p: Measured, dO: Measured, s: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_pressure_thickness_u(cMeasured(p), cMeasured(dO), cMeasured(s), out, detail)
        }
    }
    return try propagateScalar([p, dO, s], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_pressure_thickness_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Pipe wall in m, p d_o / (2 s).
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; d_o, t m. Range: p >= 0, d_o > 0, s > 0.
public func pipePressureThicknessSimple(p: Measured, dO: Measured, s: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_pressure_thickness_simple_u(cMeasured(p), cMeasured(dO), cMeasured(s), out, detail)
        }
    }
    return try propagateScalar([p, dO, s], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_pressure_thickness_simple_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Pressure in Pa of a pipe wall t in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p, s Pa; d_o, t m. Range: 0 <= t < d_o / 2, d_o > 0, s > 0.
public func pipePressureFromThickness(t: Measured, dO: Measured, s: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_pressure_from_thickness_u(cMeasured(t), cMeasured(dO), cMeasured(s), out, detail)
        }
    }
    return try propagateScalar([t, dO, s], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_pressure_from_thickness_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Wall plus allowances in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: m. Range: t >= 0, c >= 0.
public func pipeThicknessWithAllowances(t: Measured, c: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_thickness_with_allowances_u(cMeasured(t), cMeasured(c), out, detail)
        }
    }
    return try propagateScalar([t, c], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_thickness_with_allowances_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Thickness in m to order for a mill tolerance tol (a fraction).
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: m; tol no unit. Range: t_m >= 0, 0 <= tol < 1.
public func pipeOrderThickness(tM: Measured, tol: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_order_thickness_u(cMeasured(tM), cMeasured(tol), out, detail)
        }
    }
    return try propagateScalar([tM, tol], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_order_thickness_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Bending stress in Pa from moments in N m and section modulus z in m^3.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: moments N m; z m^3; stress Pa. Range: moments finite, factors >= 0, z > 0.
public func pipeBendingStress(mIn: Measured, mOut: Measured, iIn: Measured, iOut: Measured, z: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_bending_stress_u(cMeasured(mIn), cMeasured(mOut), cMeasured(iIn), cMeasured(iOut), cMeasured(z), out, detail)
        }
    }
    return try propagateScalar([mIn, mOut, iIn, iOut, z], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_bending_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Torsion stress in Pa: m_t in N m, z in m^3.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: N m; m^3; Pa. Range: m_t finite, z > 0.
public func pipeTorsionStress(mT: Measured, z: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_torsion_stress_u(cMeasured(mT), cMeasured(z), out, detail)
        }
    }
    return try propagateScalar([mT, z], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_torsion_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Displacement stress range in Pa.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: Pa. Range: s_b >= 0, others finite.
public func pipeDisplacementStress(sA: Measured, sB: Measured, sT: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_displacement_stress_u(cMeasured(sA), cMeasured(sB), cMeasured(sT), out, detail)
        }
    }
    return try propagateScalar([sA, sB, sT], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_displacement_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3. Range: p >= 0, d > 2 t > 0, area > 0, z > 0, factors >= 0.
public func pipeSustainedStress(p: Measured, d: Measured, t: Measured, fAxial: Measured, mIn: Measured, mOut: Measured, mT: Measured, iIn: Measured, iOut: Measured, area: Measured, z: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_pipe_sustained_stress_u(cMeasured(p), cMeasured(d), cMeasured(t), cMeasured(fAxial), cMeasured(mIn), cMeasured(mOut), cMeasured(mT), cMeasured(iIn), cMeasured(iOut), cMeasured(area), cMeasured(z), out, detail)
        }
    }
    return try propagateScalar([p, d, t, fAxial, mIn, mOut, mT, iIn, iOut, area, z], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_sustained_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa).
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: Pa; ratio no unit. Range: s_l >= 0, s_h > 0.
public func pipeSustainedCheck(sL: Measured, sH: Measured, correlation: [[Double]]? = nil) throws -> SustainedCheckUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 2) { out, detail in
            rm_pressure_pipe_sustained_check_u(cMeasured(sL), cMeasured(sH), out, detail)
        }
        return SustainedCheckUncertain(ratio: u[0], margin: u[1])
    }
    let u = try propagateFields([sL, sH], correlation, count: 2) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_pipe_sustained_check_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return SustainedCheckUncertain(ratio: u[0], margin: u[1])
}

/// Bending moments in N m of a vessel on two saddles: q in N, lengths in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: q N; lengths m; moments N m. Range: q >= 0, l > 0, r, h >= 0, 0 <= a <= l / 2.
public func saddleBendingMoments(q: Measured, l: Measured, r: Measured, h: Measured, a: Measured, correlation: [[Double]]? = nil) throws -> SaddleMomentsUncertain {
    guard let correlation else {
        let u = try uncertainFields(count: 2) { out, detail in
            rm_pressure_saddle_bending_moments_u(cMeasured(q), cMeasured(l), cMeasured(r), cMeasured(h), cMeasured(a), out, detail)
        }
        return SaddleMomentsUncertain(midspan: u[0], saddle: u[1])
    }
    let u = try propagateFields([q, l, r, h, a], correlation, count: 2) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_saddle_bending_moments_propagate(values, deviations, matrix, out, gradient, detail)
    }
    return SaddleMomentsUncertain(midspan: u[0], saddle: u[1])
}

/// Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: N m; m; Pa. Range: m finite, r, t, k1 > 0.
public func saddleLongitudinalStress(m: Measured, r: Measured, t: Measured, k1: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_saddle_longitudinal_stress_u(cMeasured(m), cMeasured(r), cMeasured(t), cMeasured(k1), out, detail)
        }
    }
    return try propagateScalar([m, r, t, k1], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_saddle_longitudinal_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

/// Shear stress in Pa at a saddle: v in N, r and t in m.
/// This form uses `Measured` numbers and gives a result with a standard deviation.
/// Units: N; m; Pa. Range: v finite, r, t > 0.
public func saddleShearStress(v: Measured, r: Measured, t: Measured, correlation: [[Double]]? = nil) throws -> Uncertain {
    guard let correlation else {
        return try uncertainScalar { out, detail in
            rm_pressure_saddle_shear_stress_u(cMeasured(v), cMeasured(r), cMeasured(t), out, detail)
        }
    }
    return try propagateScalar([v, r, t], correlation) {
        values, deviations, matrix, out, gradient, detail in
        rm_pressure_saddle_shear_stress_propagate(values, deviations, matrix, out, gradient, detail)
    }
}

