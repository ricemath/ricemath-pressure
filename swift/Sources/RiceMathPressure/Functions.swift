// DO NOT EDIT: written by tools/gen_swift.py from capi/include/ricemath_pressure.h.

import CRiceMathPressure

/// Thin-wall membrane stresses: p in Pa, r and t in m.
/// Units: p Pa; r, t m; stresses Pa. Range: r > 0, t > 0; cylinder with plane strain is refused.
public func thinWallMembraneStresses(p: Double, r: Double, t: Double, shape: Shape, ends: Ends) throws -> Membrane {
    var out = rm_pressure_membrane()
    try invoke { detail in rm_pressure_thin_wall_membrane_stresses(p, r, t, shape.rawValue, ends.rawValue, &out, detail) }
    return try Membrane(out)
}

/// Thin-wall membrane stresses: p in Pa, r and t in m.
/// This form uses `Float` numbers.
/// Units: p Pa; r, t m; stresses Pa. Range: r > 0, t > 0; cylinder with plane strain is refused.
public func thinWallMembraneStresses(p: Float, r: Float, t: Float, shape: Shape, ends: Ends) throws -> MembraneFloat {
    let result = try thinWallMembraneStresses(p: Double(p), r: Double(r), t: Double(t), shape: shape, ends: ends)
    return MembraneFloat(result)
}

/// Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa.
/// Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < eff <= 1.
public func thinWallRequiredThickness(p: Double, r: Double, sigmaAllow: Double, jointEfficiency: Double, shape: Shape) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_thin_wall_required_thickness(p, r, sigmaAllow, jointEfficiency, shape.rawValue, &out, detail) }
    return out
}

/// Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa.
/// This form uses `Float` numbers.
/// Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < eff <= 1.
public func thinWallRequiredThickness(p: Float, r: Float, sigmaAllow: Float, jointEfficiency: Float, shape: Shape) throws -> Float {
    let result = try thinWallRequiredThickness(p: Double(p), r: Double(r), sigmaAllow: Double(sigmaAllow), jointEfficiency: Double(jointEfficiency), shape: shape)
    return Float(result)
}

/// Lame radial stress in Pa at radius r in m.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func lameRadialStress(pI: Double, pO: Double, rI: Double, rO: Double, r: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_lame_radial_stress(pI, pO, rI, rO, r, &out, detail) }
    return out
}

/// Lame radial stress in Pa at radius r in m.
/// This form uses `Float` numbers.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func lameRadialStress(pI: Float, pO: Float, rI: Float, rO: Float, r: Float) throws -> Float {
    let result = try lameRadialStress(pI: Double(pI), pO: Double(pO), rI: Double(rI), rO: Double(rO), r: Double(r))
    return Float(result)
}

/// Lame hoop stress in Pa at radius r in m.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func lameHoopStress(pI: Double, pO: Double, rI: Double, rO: Double, r: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_lame_hoop_stress(pI, pO, rI, rO, r, &out, detail) }
    return out
}

/// Lame hoop stress in Pa at radius r in m.
/// This form uses `Float` numbers.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func lameHoopStress(pI: Float, pO: Float, rI: Float, rO: Float, r: Float) throws -> Float {
    let result = try lameHoopStress(pI: Double(pI), pO: Double(pO), rI: Double(rI), rO: Double(rO), r: Double(r))
    return Float(result)
}

/// Axial stress of a thick cylinder in Pa.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o; nu in [-1, 1/2].
public func thickCylinderAxialStress(pI: Double, pO: Double, rI: Double, rO: Double, nu: Double, ends: Ends) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_thick_cylinder_axial_stress(pI, pO, rI, rO, nu, ends.rawValue, &out, detail) }
    return out
}

/// Axial stress of a thick cylinder in Pa.
/// This form uses `Float` numbers.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o; nu in [-1, 1/2].
public func thickCylinderAxialStress(pI: Float, pO: Float, rI: Float, rO: Float, nu: Float, ends: Ends) throws -> Float {
    let result = try thickCylinderAxialStress(pI: Double(pI), pO: Double(pO), rI: Double(rI), rO: Double(rO), nu: Double(nu), ends: ends)
    return Float(result)
}

/// Radial movement in m at radius r; e_modulus in Pa.
/// Units: p, E Pa; radii m; u m. Range: 0 < r_i < r_o, r_i <= r <= r_o, E > 0, nu in [-1, 1/2].
public func lameRadialDisplacement(pI: Double, pO: Double, rI: Double, rO: Double, r: Double, eModulus: Double, nu: Double, ends: Ends) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_lame_radial_displacement(pI, pO, rI, rO, r, eModulus, nu, ends.rawValue, &out, detail) }
    return out
}

/// Radial movement in m at radius r; e_modulus in Pa.
/// This form uses `Float` numbers.
/// Units: p, E Pa; radii m; u m. Range: 0 < r_i < r_o, r_i <= r <= r_o, E > 0, nu in [-1, 1/2].
public func lameRadialDisplacement(pI: Float, pO: Float, rI: Float, rO: Float, r: Float, eModulus: Float, nu: Float, ends: Ends) throws -> Float {
    let result = try lameRadialDisplacement(pI: Double(pI), pO: Double(pO), rI: Double(rI), rO: Double(rO), r: Double(r), eModulus: Double(eModulus), nu: Double(nu), ends: ends)
    return Float(result)
}

/// Stresses at the bore of a thick cylinder; sy in Pa.
/// Units: p, Sy Pa; radii m; stresses Pa; n no unit. Range: 0 < r_i < r_o; nu in [-1, 1/2]; Sy > 0.
public func thickCylinderBoreCheck(pI: Double, pO: Double, rI: Double, rO: Double, nu: Double, sy: Double, ends: Ends) throws -> BoreCheck {
    var out = rm_pressure_bore_check()
    try invoke { detail in rm_pressure_thick_cylinder_bore_check(pI, pO, rI, rO, nu, sy, ends.rawValue, &out, detail) }
    return try BoreCheck(out)
}

/// Stresses at the bore of a thick cylinder; sy in Pa.
/// This form uses `Float` numbers.
/// Units: p, Sy Pa; radii m; stresses Pa; n no unit. Range: 0 < r_i < r_o; nu in [-1, 1/2]; Sy > 0.
public func thickCylinderBoreCheck(pI: Float, pO: Float, rI: Float, rO: Float, nu: Float, sy: Float, ends: Ends) throws -> BoreCheckFloat {
    let result = try thickCylinderBoreCheck(pI: Double(pI), pO: Double(pO), rI: Double(rI), rO: Double(rO), nu: Double(nu), sy: Double(sy), ends: ends)
    return BoreCheckFloat(result)
}

/// Stresses of a thick sphere at radius r in m.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func thickSphereStresses(pI: Double, pO: Double, rI: Double, rO: Double, r: Double) throws -> ThickSphere {
    var out = rm_pressure_thick_sphere()
    try invoke { detail in rm_pressure_thick_sphere_stresses(pI, pO, rI, rO, r, &out, detail) }
    return try ThickSphere(out)
}

/// Stresses of a thick sphere at radius r in m.
/// This form uses `Float` numbers.
/// Units: p Pa; radii m; result Pa. Range: 0 < r_i < r_o, r_i <= r <= r_o.
public func thickSphereStresses(pI: Float, pO: Float, rI: Float, rO: Float, r: Float) throws -> ThickSphereFloat {
    let result = try thickSphereStresses(pI: Double(pI), pO: Double(pO), rI: Double(rI), rO: Double(rO), r: Double(r))
    return ThickSphereFloat(result)
}

/// Contact pressure in Pa of a shrink fit; delta is the radial interference in m.
/// Units: delta, radii m; E, p Pa. Range: delta >= 0, 0 < r_i < r_c < r_o, E > 0, nu in [-1, 1/2].
public func compoundCylinderInterfacePressure(delta: Double, rI: Double, rC: Double, rO: Double, eInner: Double, nuInner: Double, eOuter: Double, nuOuter: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_compound_cylinder_interface_pressure(delta, rI, rC, rO, eInner, nuInner, eOuter, nuOuter, &out, detail) }
    return out
}

/// Contact pressure in Pa of a shrink fit; delta is the radial interference in m.
/// This form uses `Float` numbers.
/// Units: delta, radii m; E, p Pa. Range: delta >= 0, 0 < r_i < r_c < r_o, E > 0, nu in [-1, 1/2].
public func compoundCylinderInterfacePressure(delta: Float, rI: Float, rC: Float, rO: Float, eInner: Float, nuInner: Float, eOuter: Float, nuOuter: Float) throws -> Float {
    let result = try compoundCylinderInterfacePressure(delta: Double(delta), rI: Double(rI), rC: Double(rC), rO: Double(rO), eInner: Double(eInner), nuInner: Double(nuInner), eOuter: Double(eOuter), nuOuter: Double(nuOuter))
    return Float(result)
}

/// Stresses of a compound cylinder at radius r in m.
/// Units: delta, radii m; E, p, stresses Pa. Range: as the interface pressure; r_i <= r <= r_o.
public func compoundCylinderStresses(delta: Double, pI: Double, pO: Double, rI: Double, rC: Double, rO: Double, eInner: Double, nuInner: Double, eOuter: Double, nuOuter: Double, r: Double) throws -> CompoundStresses {
    var out = rm_pressure_compound_stresses()
    try invoke { detail in rm_pressure_compound_cylinder_stresses(delta, pI, pO, rI, rC, rO, eInner, nuInner, eOuter, nuOuter, r, &out, detail) }
    return try CompoundStresses(out)
}

/// Stresses of a compound cylinder at radius r in m.
/// This form uses `Float` numbers.
/// Units: delta, radii m; E, p, stresses Pa. Range: as the interface pressure; r_i <= r <= r_o.
public func compoundCylinderStresses(delta: Float, pI: Float, pO: Float, rI: Float, rC: Float, rO: Float, eInner: Float, nuInner: Float, eOuter: Float, nuOuter: Float, r: Float) throws -> CompoundStressesFloat {
    let result = try compoundCylinderStresses(delta: Double(delta), pI: Double(pI), pO: Double(pO), rI: Double(rI), rC: Double(rC), rO: Double(rO), eInner: Double(eInner), nuInner: Double(nuInner), eOuter: Double(eOuter), nuOuter: Double(nuOuter), r: Double(r))
    return CompoundStressesFloat(result)
}

/// Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e.
/// Units: p, s Pa; r, t m. Range: 0 <= p < s e, r > 0, s > 0, 0 < e <= 1.
public func cylinderThicknessHoop(p: Double, r: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_cylinder_thickness_hoop(p, r, s, e, &out, detail) }
    return out
}

/// Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e.
/// This form uses `Float` numbers.
/// Units: p, s Pa; r, t m. Range: 0 <= p < s e, r > 0, s > 0, 0 < e <= 1.
public func cylinderThicknessHoop(p: Float, r: Float, s: Float, e: Float) throws -> Float {
    let result = try cylinderThicknessHoop(p: Double(p), r: Double(r), s: Double(s), e: Double(e))
    return Float(result)
}

/// Pressure in Pa of a cylinder wall t in m for the hoop stress limit.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderPressureHoop(t: Double, r: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_cylinder_pressure_hoop(t, r, s, e, &out, detail) }
    return out
}

/// Pressure in Pa of a cylinder wall t in m for the hoop stress limit.
/// This form uses `Float` numbers.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderPressureHoop(t: Float, r: Float, s: Float, e: Float) throws -> Float {
    let result = try cylinderPressureHoop(t: Double(t), r: Double(r), s: Double(s), e: Double(e))
    return Float(result)
}

/// Wall thickness in m of a closed-end cylinder for the axial stress limit.
/// Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderThicknessAxial(p: Double, r: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_cylinder_thickness_axial(p, r, s, e, &out, detail) }
    return out
}

/// Wall thickness in m of a closed-end cylinder for the axial stress limit.
/// This form uses `Float` numbers.
/// Units: p, s Pa; r, t m. Range: p >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderThicknessAxial(p: Float, r: Float, s: Float, e: Float) throws -> Float {
    let result = try cylinderThicknessAxial(p: Double(p), r: Double(r), s: Double(s), e: Double(e))
    return Float(result)
}

/// Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderPressureAxial(t: Double, r: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_cylinder_pressure_axial(t, r, s, e, &out, detail) }
    return out
}

/// Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit.
/// This form uses `Float` numbers.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func cylinderPressureAxial(t: Float, r: Float, s: Float, e: Float) throws -> Float {
    let result = try cylinderPressureAxial(t: Double(t), r: Double(r), s: Double(s), e: Double(e))
    return Float(result)
}

/// Wall thickness in m of a sphere.
/// Units: p, s Pa; r, t m. Range: 0 <= p < 2 s e, r > 0, s > 0, 0 < e <= 1.
public func sphereThickness(p: Double, r: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_sphere_thickness(p, r, s, e, &out, detail) }
    return out
}

/// Wall thickness in m of a sphere.
/// This form uses `Float` numbers.
/// Units: p, s Pa; r, t m. Range: 0 <= p < 2 s e, r > 0, s > 0, 0 < e <= 1.
public func sphereThickness(p: Float, r: Float, s: Float, e: Float) throws -> Float {
    let result = try sphereThickness(p: Double(p), r: Double(r), s: Double(s), e: Double(e))
    return Float(result)
}

/// Pressure in Pa of a sphere wall t in m.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func spherePressure(t: Double, r: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_sphere_pressure(t, r, s, e, &out, detail) }
    return out
}

/// Pressure in Pa of a sphere wall t in m.
/// This form uses `Float` numbers.
/// Units: t, r m; s, P Pa. Range: t >= 0, r > 0, s > 0, 0 < e <= 1.
public func spherePressure(t: Float, r: Float, s: Float, e: Float) throws -> Float {
    let result = try spherePressure(t: Double(t), r: Double(r), s: Double(s), e: Double(e))
    return Float(result)
}

/// Membrane stresses of an ellipsoidal head; a and b in m.
/// Units: p Pa; a, b, t m; result Pa. Range: p >= 0, a, b, t > 0.
public func ellipsoidalHeadStresses(p: Double, a: Double, b: Double, t: Double) throws -> HeadStresses {
    var out = rm_pressure_head_stresses()
    try invoke { detail in rm_pressure_ellipsoidal_head_stresses(p, a, b, t, &out, detail) }
    return try HeadStresses(out)
}

/// Membrane stresses of an ellipsoidal head; a and b in m.
/// This form uses `Float` numbers.
/// Units: p Pa; a, b, t m; result Pa. Range: p >= 0, a, b, t > 0.
public func ellipsoidalHeadStresses(p: Float, a: Float, b: Float, t: Float) throws -> HeadStressesFloat {
    let result = try ellipsoidalHeadStresses(p: Double(p), a: Double(a), b: Double(b), t: Double(t))
    return HeadStressesFloat(result)
}

/// Thickness in m of an ellipsoidal head.
/// Units: p, s Pa; a, b, t m. Range: p >= 0, a, b > 0, s > 0, 0 < e <= 1.
public func ellipsoidalHeadThickness(p: Double, a: Double, b: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_ellipsoidal_head_thickness(p, a, b, s, e, &out, detail) }
    return out
}

/// Thickness in m of an ellipsoidal head.
/// This form uses `Float` numbers.
/// Units: p, s Pa; a, b, t m. Range: p >= 0, a, b > 0, s > 0, 0 < e <= 1.
public func ellipsoidalHeadThickness(p: Float, a: Float, b: Float, s: Float, e: Float) throws -> Float {
    let result = try ellipsoidalHeadThickness(p: Double(p), a: Double(a), b: Double(b), s: Double(s), e: Double(e))
    return Float(result)
}

/// Pressure in Pa of an ellipsoidal head of wall t in m.
/// Units: t, a, b m; s, P Pa. Range: t >= 0, a, b > 0, s > 0, 0 < e <= 1.
public func ellipsoidalHeadPressure(t: Double, a: Double, b: Double, s: Double, e: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_ellipsoidal_head_pressure(t, a, b, s, e, &out, detail) }
    return out
}

/// Pressure in Pa of an ellipsoidal head of wall t in m.
/// This form uses `Float` numbers.
/// Units: t, a, b m; s, P Pa. Range: t >= 0, a, b > 0, s > 0, 0 < e <= 1.
public func ellipsoidalHeadPressure(t: Float, a: Float, b: Float, s: Float, e: Float) throws -> Float {
    let result = try ellipsoidalHeadPressure(t: Double(t), a: Double(a), b: Double(b), s: Double(s), e: Double(e))
    return Float(result)
}

/// Stresses of a cone; alpha in rad.
/// Units: p Pa; r, t m; alpha rad. Range: p >= 0, r, t > 0, 0 <= alpha < pi/2.
public func conicalShellStresses(p: Double, r: Double, t: Double, alpha: Double) throws -> ConeStresses {
    var out = rm_pressure_cone_stresses()
    try invoke { detail in rm_pressure_conical_shell_stresses(p, r, t, alpha, &out, detail) }
    return try ConeStresses(out)
}

/// Stresses of a cone; alpha in rad.
/// This form uses `Float` numbers.
/// Units: p Pa; r, t m; alpha rad. Range: p >= 0, r, t > 0, 0 <= alpha < pi/2.
public func conicalShellStresses(p: Float, r: Float, t: Float, alpha: Float) throws -> ConeStressesFloat {
    let result = try conicalShellStresses(p: Double(p), r: Double(r), t: Double(t), alpha: Double(alpha))
    return ConeStressesFloat(result)
}

/// Thickness in m of a cone; alpha in rad.
/// Units: p, s Pa; r, t m; alpha rad. Range: p >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
public func conicalShellThickness(p: Double, r: Double, s: Double, e: Double, alpha: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_conical_shell_thickness(p, r, s, e, alpha, &out, detail) }
    return out
}

/// Thickness in m of a cone; alpha in rad.
/// This form uses `Float` numbers.
/// Units: p, s Pa; r, t m; alpha rad. Range: p >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
public func conicalShellThickness(p: Float, r: Float, s: Float, e: Float, alpha: Float) throws -> Float {
    let result = try conicalShellThickness(p: Double(p), r: Double(r), s: Double(s), e: Double(e), alpha: Double(alpha))
    return Float(result)
}

/// Pressure in Pa of a cone of wall t in m; alpha in rad.
/// Units: t, r m; s, P Pa; alpha rad. Range: t >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
public func conicalShellPressure(t: Double, r: Double, s: Double, e: Double, alpha: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_conical_shell_pressure(t, r, s, e, alpha, &out, detail) }
    return out
}

/// Pressure in Pa of a cone of wall t in m; alpha in rad.
/// This form uses `Float` numbers.
/// Units: t, r m; s, P Pa; alpha rad. Range: t >= 0, r, s > 0, 0 < e <= 1, 0 <= alpha < pi/2.
public func conicalShellPressure(t: Float, r: Float, s: Float, e: Float, alpha: Float) throws -> Float {
    let result = try conicalShellPressure(t: Double(t), r: Double(r), s: Double(s), e: Double(e), alpha: Double(alpha))
    return Float(result)
}

/// Thickness in m of a flat circular cover.
/// Units: p, s Pa; a, t m. Range: p > 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
public func flatCircularCoverThickness(p: Double, a: Double, s: Double, e: Double, nu: Double, edge: CoverEdge) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_flat_circular_cover_thickness(p, a, s, e, nu, edge.rawValue, &out, detail) }
    return out
}

/// Thickness in m of a flat circular cover.
/// This form uses `Float` numbers.
/// Units: p, s Pa; a, t m. Range: p > 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
public func flatCircularCoverThickness(p: Float, a: Float, s: Float, e: Float, nu: Float, edge: CoverEdge) throws -> Float {
    let result = try flatCircularCoverThickness(p: Double(p), a: Double(a), s: Double(s), e: Double(e), nu: Double(nu), edge: edge)
    return Float(result)
}

/// Pressure in Pa of a flat circular cover of wall t in m.
/// Units: t, a m; s, P Pa. Range: t >= 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
public func flatCircularCoverPressure(t: Double, a: Double, s: Double, e: Double, nu: Double, edge: CoverEdge) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_flat_circular_cover_pressure(t, a, s, e, nu, edge.rawValue, &out, detail) }
    return out
}

/// Pressure in Pa of a flat circular cover of wall t in m.
/// This form uses `Float` numbers.
/// Units: t, a m; s, P Pa. Range: t >= 0, a, s > 0, 0 < e <= 1, -1 <= nu <= 0.5.
public func flatCircularCoverPressure(t: Float, a: Float, s: Float, e: Float, nu: Float, edge: CoverEdge) throws -> Float {
    let result = try flatCircularCoverPressure(t: Double(t), a: Double(a), s: Double(s), e: Double(e), nu: Double(nu), edge: edge)
    return Float(result)
}

/// Area balance of an opening in m^2.
/// Units: lengths m; areas m^2. Range: d, t > 0, width > d, other arguments >= 0.
public func openingAreaBalance(d: Double, tR: Double, t: Double, width: Double, tN: Double, tRn: Double, height: Double, extra: Double) throws -> OpeningBalance {
    var out = rm_pressure_opening_balance()
    try invoke { detail in rm_pressure_opening_area_balance(d, tR, t, width, tN, tRn, height, extra, &out, detail) }
    return try OpeningBalance(out)
}

/// Area balance of an opening in m^2.
/// This form uses `Float` numbers.
/// Units: lengths m; areas m^2. Range: d, t > 0, width > d, other arguments >= 0.
public func openingAreaBalance(d: Float, tR: Float, t: Float, width: Float, tN: Float, tRn: Float, height: Float, extra: Float) throws -> OpeningBalanceFloat {
    let result = try openingAreaBalance(d: Double(d), tR: Double(tR), t: Double(t), width: Double(width), tN: Double(tN), tRn: Double(tRn), height: Double(height), extra: Double(extra))
    return OpeningBalanceFloat(result)
}

/// Flange bolt loads in N and the bolt area in m^2.
/// Units: g, b m; stresses, p Pa; loads N; area m^2. Range: g, b, bolt_stress > 0, others >= 0.
public func flangeBoltLoads(g: Double, b: Double, p: Double, gasketStressOperation: Double, gasketStressSeating: Double, boltStress: Double) throws -> BoltLoads {
    var out = rm_pressure_bolt_loads()
    try invoke { detail in rm_pressure_flange_bolt_loads(g, b, p, gasketStressOperation, gasketStressSeating, boltStress, &out, detail) }
    return try BoltLoads(out)
}

/// Flange bolt loads in N and the bolt area in m^2.
/// This form uses `Float` numbers.
/// Units: g, b m; stresses, p Pa; loads N; area m^2. Range: g, b, bolt_stress > 0, others >= 0.
public func flangeBoltLoads(g: Float, b: Float, p: Float, gasketStressOperation: Float, gasketStressSeating: Float, boltStress: Float) throws -> BoltLoadsFloat {
    let result = try flangeBoltLoads(g: Double(g), b: Double(b), p: Double(p), gasketStressOperation: Double(gasketStressOperation), gasketStressSeating: Double(gasketStressSeating), boltStress: Double(boltStress))
    return BoltLoadsFloat(result)
}

/// Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m.
/// Units: E Pa; t, D m (D to the neutral axis); result Pa. Range: e>0, -1<=nu<=0.5, 0<t<d.
public func externalCollapseLong(e: Double, nu: Double, t: Double, d: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_external_collapse_long(e, nu, t, d, &out, detail) }
    return out
}

/// Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m.
/// This form uses `Float` numbers.
/// Units: E Pa; t, D m (D to the neutral axis); result Pa. Range: e>0, -1<=nu<=0.5, 0<t<d.
public func externalCollapseLong(e: Float, nu: Float, t: Float, d: Float) throws -> Float {
    let result = try externalCollapseLong(e: Double(e), nu: Double(nu), t: Double(t), d: Double(d))
    return Float(result)
}

/// Finite-length collapse pressure in Pa: e in Pa, t, d and length in m.
/// Units: E Pa; t, D, L m; result Pa. Range: as the long-tube formula, L/D > 0.45 sqrt(t/D).
public func externalCollapseFinite(e: Double, nu: Double, t: Double, d: Double, length: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_external_collapse_finite(e, nu, t, d, length, &out, detail) }
    return out
}

/// Finite-length collapse pressure in Pa: e in Pa, t, d and length in m.
/// This form uses `Float` numbers.
/// Units: E Pa; t, D, L m; result Pa. Range: as the long-tube formula, L/D > 0.45 sqrt(t/D).
public func externalCollapseFinite(e: Float, nu: Float, t: Float, d: Float, length: Float) throws -> Float {
    let result = try externalCollapseFinite(e: Double(e), nu: Double(nu), t: Double(t), d: Double(d), length: Double(length))
    return Float(result)
}

/// The larger of the two collapse pressures in Pa, and the formula that governs.
/// Units: E Pa; lengths m; result Pa and CollapseMode. Range: as the finite-length formula; a short tube gives the long-tube value.
public func externalCollapse(e: Double, nu: Double, t: Double, d: Double, length: Double) throws -> CollapseResult {
    var out = rm_pressure_collapse_result()
    try invoke { detail in rm_pressure_external_collapse(e, nu, t, d, length, &out, detail) }
    return try CollapseResult(out)
}

/// The larger of the two collapse pressures in Pa, and the formula that governs.
/// This form uses `Float` numbers.
/// Units: E Pa; lengths m; result Pa and CollapseMode. Range: as the finite-length formula; a short tube gives the long-tube value.
public func externalCollapse(e: Float, nu: Float, t: Float, d: Float, length: Float) throws -> CollapseResultFloat {
    let result = try externalCollapse(e: Double(e), nu: Double(nu), t: Double(t), d: Double(d), length: Double(length))
    return CollapseResultFloat(result)
}

/// Hoop strain at elastic collapse (no unit): d, t and length in m.
/// Units: lengths m; result has no unit. Range: 0<t<d, length>0.
public func externalStrainFactor(nu: Double, d: Double, t: Double, length: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_external_strain_factor(nu, d, t, length, &out, detail) }
    return out
}

/// Hoop strain at elastic collapse (no unit): d, t and length in m.
/// This form uses `Float` numbers.
/// Units: lengths m; result has no unit. Range: 0<t<d, length>0.
public func externalStrainFactor(nu: Float, d: Float, t: Float, length: Float) throws -> Float {
    let result = try externalStrainFactor(nu: Double(nu), d: Double(d), t: Double(t), length: Double(length))
    return Float(result)
}

/// Longest unsupported length in m for the external pressure p in Pa and a design factor.
/// Units: p, E Pa; lengths m; result m or AnyLength. Range: p>0, design_factor>0.
public func largestUnsupportedLength(p: Double, e: Double, nu: Double, t: Double, d: Double, designFactor: Double) throws -> LengthLimit {
    var out = rm_pressure_length_limit()
    try invoke { detail in rm_pressure_largest_unsupported_length(p, e, nu, t, d, designFactor, &out, detail) }
    return try LengthLimit(out)
}

/// Longest unsupported length in m for the external pressure p in Pa and a design factor.
/// This form uses `Float` numbers.
/// Units: p, E Pa; lengths m; result m or AnyLength. Range: p>0, design_factor>0.
public func largestUnsupportedLength(p: Float, e: Float, nu: Float, t: Float, d: Float, designFactor: Float) throws -> LengthLimitFloat {
    let result = try largestUnsupportedLength(p: Double(p), e: Double(e), nu: Double(nu), t: Double(t), d: Double(d), designFactor: Double(designFactor))
    return LengthLimitFloat(result)
}

/// Autofrettage pressure in Pa: radii and c in m, sy in Pa.
/// Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, r_i<=c<=r_o, sy>0.
public func autofrettagePressure(rI: Double, rO: Double, c: Double, sy: Double, criterion: Criterion) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_autofrettage_pressure(rI, rO, c, sy, criterion.rawValue, &out, detail) }
    return out
}

/// Autofrettage pressure in Pa: radii and c in m, sy in Pa.
/// This form uses `Float` numbers.
/// Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, r_i<=c<=r_o, sy>0.
public func autofrettagePressure(rI: Float, rO: Float, c: Float, sy: Float, criterion: Criterion) throws -> Float {
    let result = try autofrettagePressure(rI: Double(rI), rO: Double(rO), c: Double(c), sy: Double(sy), criterion: criterion)
    return Float(result)
}

/// Residual stresses in Pa at radius r in m after autofrettage.
/// Units: radii m; stresses Pa. Range: as autofrettage_pressure, r_i<=r<=r_o.
public func autofrettageResidualStresses(rI: Double, rO: Double, c: Double, sy: Double, criterion: Criterion, r: Double) throws -> AutofrettageResidual {
    var out = rm_pressure_autofrettage_residual()
    try invoke { detail in rm_pressure_autofrettage_residual_stresses(rI, rO, c, sy, criterion.rawValue, r, &out, detail) }
    return try AutofrettageResidual(out)
}

/// Residual stresses in Pa at radius r in m after autofrettage.
/// This form uses `Float` numbers.
/// Units: radii m; stresses Pa. Range: as autofrettage_pressure, r_i<=r<=r_o.
public func autofrettageResidualStresses(rI: Float, rO: Float, c: Float, sy: Float, criterion: Criterion, r: Float) throws -> AutofrettageResidualFloat {
    let result = try autofrettageResidualStresses(rI: Double(rI), rO: Double(rO), c: Double(c), sy: Double(sy), criterion: criterion, r: Double(r))
    return AutofrettageResidualFloat(result)
}

/// Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa.
/// Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, sy>0.
public func fullYieldPressure(rI: Double, rO: Double, sy: Double, criterion: Criterion) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_full_yield_pressure(rI, rO, sy, criterion.rawValue, &out, detail) }
    return out
}

/// Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa.
/// This form uses `Float` numbers.
/// Units: radii m; Sy, p Pa. Range: 0<r_i<r_o, sy>0.
public func fullYieldPressure(rI: Float, rO: Float, sy: Float, criterion: Criterion) throws -> Float {
    let result = try fullYieldPressure(rI: Double(rI), rO: Double(rO), sy: Double(sy), criterion: criterion)
    return Float(result)
}

/// Thermal stresses in Pa of a thick cylinder: dt in K, radii in m.
/// Units: E Pa; alpha 1/K; dT K; radii m; stresses Pa. Range: 0<r_i<r_o, r_i<=r<=r_o, e>0, alpha>0, -1<=nu<=0.5.
public func thickCylinderThermalStress(e: Double, alpha: Double, nu: Double, rI: Double, rO: Double, dt: Double, r: Double) throws -> ThermalStresses {
    var out = rm_pressure_thermal_stresses()
    try invoke { detail in rm_pressure_thick_cylinder_thermal_stress(e, alpha, nu, rI, rO, dt, r, &out, detail) }
    return try ThermalStresses(out)
}

/// Thermal stresses in Pa of a thick cylinder: dt in K, radii in m.
/// This form uses `Float` numbers.
/// Units: E Pa; alpha 1/K; dT K; radii m; stresses Pa. Range: 0<r_i<r_o, r_i<=r<=r_o, e>0, alpha>0, -1<=nu<=0.5.
public func thickCylinderThermalStress(e: Float, alpha: Float, nu: Float, rI: Float, rO: Float, dt: Float, r: Float) throws -> ThermalStressesFloat {
    let result = try thickCylinderThermalStress(e: Double(e), alpha: Double(alpha), nu: Double(nu), rI: Double(rI), rO: Double(rO), dt: Double(dt), r: Double(r))
    return ThermalStressesFloat(result)
}

/// Pipe wall in m for p and s in Pa and d_o in m.
/// Units: p, s Pa; d_o, t m. Range: 0 <= p < s, d_o > 0, s > 0.
public func pipePressureThickness(p: Double, dO: Double, s: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_pressure_thickness(p, dO, s, &out, detail) }
    return out
}

/// Pipe wall in m for p and s in Pa and d_o in m.
/// This form uses `Float` numbers.
/// Units: p, s Pa; d_o, t m. Range: 0 <= p < s, d_o > 0, s > 0.
public func pipePressureThickness(p: Float, dO: Float, s: Float) throws -> Float {
    let result = try pipePressureThickness(p: Double(p), dO: Double(dO), s: Double(s))
    return Float(result)
}

/// Pipe wall in m, p d_o / (2 s).
/// Units: p, s Pa; d_o, t m. Range: p >= 0, d_o > 0, s > 0.
public func pipePressureThicknessSimple(p: Double, dO: Double, s: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_pressure_thickness_simple(p, dO, s, &out, detail) }
    return out
}

/// Pipe wall in m, p d_o / (2 s).
/// This form uses `Float` numbers.
/// Units: p, s Pa; d_o, t m. Range: p >= 0, d_o > 0, s > 0.
public func pipePressureThicknessSimple(p: Float, dO: Float, s: Float) throws -> Float {
    let result = try pipePressureThicknessSimple(p: Double(p), dO: Double(dO), s: Double(s))
    return Float(result)
}

/// Pressure in Pa of a pipe wall t in m.
/// Units: p, s Pa; d_o, t m. Range: 0 <= t < d_o / 2, d_o > 0, s > 0.
public func pipePressureFromThickness(t: Double, dO: Double, s: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_pressure_from_thickness(t, dO, s, &out, detail) }
    return out
}

/// Pressure in Pa of a pipe wall t in m.
/// This form uses `Float` numbers.
/// Units: p, s Pa; d_o, t m. Range: 0 <= t < d_o / 2, d_o > 0, s > 0.
public func pipePressureFromThickness(t: Float, dO: Float, s: Float) throws -> Float {
    let result = try pipePressureFromThickness(t: Double(t), dO: Double(dO), s: Double(s))
    return Float(result)
}

/// Wall plus allowances in m.
/// Units: m. Range: t >= 0, c >= 0.
public func pipeThicknessWithAllowances(t: Double, c: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_thickness_with_allowances(t, c, &out, detail) }
    return out
}

/// Wall plus allowances in m.
/// This form uses `Float` numbers.
/// Units: m. Range: t >= 0, c >= 0.
public func pipeThicknessWithAllowances(t: Float, c: Float) throws -> Float {
    let result = try pipeThicknessWithAllowances(t: Double(t), c: Double(c))
    return Float(result)
}

/// Thickness in m to order for a mill tolerance tol (a fraction).
/// Units: m; tol no unit. Range: t_m >= 0, 0 <= tol < 1.
public func pipeOrderThickness(tM: Double, tol: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_order_thickness(tM, tol, &out, detail) }
    return out
}

/// Thickness in m to order for a mill tolerance tol (a fraction).
/// This form uses `Float` numbers.
/// Units: m; tol no unit. Range: t_m >= 0, 0 <= tol < 1.
public func pipeOrderThickness(tM: Float, tol: Float) throws -> Float {
    let result = try pipeOrderThickness(tM: Double(tM), tol: Double(tol))
    return Float(result)
}

/// Bending stress in Pa from moments in N m and section modulus z in m^3.
/// Units: moments N m; z m^3; stress Pa. Range: moments finite, factors >= 0, z > 0.
public func pipeBendingStress(mIn: Double, mOut: Double, iIn: Double, iOut: Double, z: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_bending_stress(mIn, mOut, iIn, iOut, z, &out, detail) }
    return out
}

/// Bending stress in Pa from moments in N m and section modulus z in m^3.
/// This form uses `Float` numbers.
/// Units: moments N m; z m^3; stress Pa. Range: moments finite, factors >= 0, z > 0.
public func pipeBendingStress(mIn: Float, mOut: Float, iIn: Float, iOut: Float, z: Float) throws -> Float {
    let result = try pipeBendingStress(mIn: Double(mIn), mOut: Double(mOut), iIn: Double(iIn), iOut: Double(iOut), z: Double(z))
    return Float(result)
}

/// Torsion stress in Pa: m_t in N m, z in m^3.
/// Units: N m; m^3; Pa. Range: m_t finite, z > 0.
public func pipeTorsionStress(mT: Double, z: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_torsion_stress(mT, z, &out, detail) }
    return out
}

/// Torsion stress in Pa: m_t in N m, z in m^3.
/// This form uses `Float` numbers.
/// Units: N m; m^3; Pa. Range: m_t finite, z > 0.
public func pipeTorsionStress(mT: Float, z: Float) throws -> Float {
    let result = try pipeTorsionStress(mT: Double(mT), z: Double(z))
    return Float(result)
}

/// Displacement stress range in Pa.
/// Units: Pa. Range: s_b >= 0, others finite.
public func pipeDisplacementStress(sA: Double, sB: Double, sT: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_displacement_stress(sA, sB, sT, &out, detail) }
    return out
}

/// Displacement stress range in Pa.
/// This form uses `Float` numbers.
/// Units: Pa. Range: s_b >= 0, others finite.
public func pipeDisplacementStress(sA: Float, sB: Float, sT: Float) throws -> Float {
    let result = try pipeDisplacementStress(sA: Double(sA), sB: Double(sB), sT: Double(sT))
    return Float(result)
}

/// Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3.
/// Units: p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3. Range: p >= 0, d > 2 t > 0, area > 0, z > 0, factors >= 0.
public func pipeSustainedStress(p: Double, d: Double, t: Double, fAxial: Double, mIn: Double, mOut: Double, mT: Double, iIn: Double, iOut: Double, area: Double, z: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_pipe_sustained_stress(p, d, t, fAxial, mIn, mOut, mT, iIn, iOut, area, z, &out, detail) }
    return out
}

/// Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3.
/// This form uses `Float` numbers.
/// Units: p Pa; d, t m; f_axial N; moments N m; area m^2; z m^3. Range: p >= 0, d > 2 t > 0, area > 0, z > 0, factors >= 0.
public func pipeSustainedStress(p: Float, d: Float, t: Float, fAxial: Float, mIn: Float, mOut: Float, mT: Float, iIn: Float, iOut: Float, area: Float, z: Float) throws -> Float {
    let result = try pipeSustainedStress(p: Double(p), d: Double(d), t: Double(t), fAxial: Double(fAxial), mIn: Double(mIn), mOut: Double(mOut), mT: Double(mT), iIn: Double(iIn), iOut: Double(iOut), area: Double(area), z: Double(z))
    return Float(result)
}

/// Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa).
/// Units: Pa; ratio no unit. Range: s_l >= 0, s_h > 0.
public func pipeSustainedCheck(sL: Double, sH: Double) throws -> SustainedCheck {
    var out = rm_pressure_sustained_check()
    try invoke { detail in rm_pressure_pipe_sustained_check(sL, sH, &out, detail) }
    return try SustainedCheck(out)
}

/// Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa).
/// This form uses `Float` numbers.
/// Units: Pa; ratio no unit. Range: s_l >= 0, s_h > 0.
public func pipeSustainedCheck(sL: Float, sH: Float) throws -> SustainedCheckFloat {
    let result = try pipeSustainedCheck(sL: Double(sL), sH: Double(sH))
    return SustainedCheckFloat(result)
}

/// Bending moments in N m of a vessel on two saddles: q in N, lengths in m.
/// Units: q N; lengths m; moments N m. Range: q >= 0, l > 0, r, h >= 0, 0 <= a <= l / 2.
public func saddleBendingMoments(q: Double, l: Double, r: Double, h: Double, a: Double) throws -> SaddleMoments {
    var out = rm_pressure_saddle_moments()
    try invoke { detail in rm_pressure_saddle_bending_moments(q, l, r, h, a, &out, detail) }
    return try SaddleMoments(out)
}

/// Bending moments in N m of a vessel on two saddles: q in N, lengths in m.
/// This form uses `Float` numbers.
/// Units: q N; lengths m; moments N m. Range: q >= 0, l > 0, r, h >= 0, 0 <= a <= l / 2.
public func saddleBendingMoments(q: Float, l: Float, r: Float, h: Float, a: Float) throws -> SaddleMomentsFloat {
    let result = try saddleBendingMoments(q: Double(q), l: Double(l), r: Double(r), h: Double(h), a: Double(a))
    return SaddleMomentsFloat(result)
}

/// Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit.
/// Units: N m; m; Pa. Range: m finite, r, t, k1 > 0.
public func saddleLongitudinalStress(m: Double, r: Double, t: Double, k1: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_saddle_longitudinal_stress(m, r, t, k1, &out, detail) }
    return out
}

/// Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit.
/// This form uses `Float` numbers.
/// Units: N m; m; Pa. Range: m finite, r, t, k1 > 0.
public func saddleLongitudinalStress(m: Float, r: Float, t: Float, k1: Float) throws -> Float {
    let result = try saddleLongitudinalStress(m: Double(m), r: Double(r), t: Double(t), k1: Double(k1))
    return Float(result)
}

/// Shear stress in Pa at a saddle: v in N, r and t in m.
/// Units: N; m; Pa. Range: v finite, r, t > 0.
public func saddleShearStress(v: Double, r: Double, t: Double) throws -> Double {
    var out = 0.0
    try invoke { detail in rm_pressure_saddle_shear_stress(v, r, t, &out, detail) }
    return out
}

/// Shear stress in Pa at a saddle: v in N, r and t in m.
/// This form uses `Float` numbers.
/// Units: N; m; Pa. Range: v finite, r, t > 0.
public func saddleShearStress(v: Float, r: Float, t: Float) throws -> Float {
    let result = try saddleShearStress(v: Double(v), r: Double(r), t: Double(t))
    return Float(result)
}

