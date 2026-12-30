// DO NOT EDIT: written by tools/gen_swift.py from capi/include/ricemath_pressure.h.

import RiceMathPressure

typealias Call = @Sendable ([Double], [String]) throws -> Any

let doubleCalls: [String: Call] = [
    "thin_wall_membrane_stresses": { v, o in
        try thinWallMembraneStresses(p: v[0], r: v[1], t: v[2], shape: try option(o, 0), ends: try option(o, 1))
    },
    "thin_wall_required_thickness": { v, o in
        try thinWallRequiredThickness(p: v[0], r: v[1], sigmaAllow: v[2], jointEfficiency: v[3], shape: try option(o, 0))
    },
    "lame_radial_stress": { v, o in
        try lameRadialStress(pI: v[0], pO: v[1], rI: v[2], rO: v[3], r: v[4])
    },
    "lame_hoop_stress": { v, o in
        try lameHoopStress(pI: v[0], pO: v[1], rI: v[2], rO: v[3], r: v[4])
    },
    "thick_cylinder_axial_stress": { v, o in
        try thickCylinderAxialStress(pI: v[0], pO: v[1], rI: v[2], rO: v[3], nu: v[4], ends: try option(o, 0))
    },
    "lame_radial_displacement": { v, o in
        try lameRadialDisplacement(pI: v[0], pO: v[1], rI: v[2], rO: v[3], r: v[4], eModulus: v[5], nu: v[6], ends: try option(o, 0))
    },
    "thick_cylinder_bore_check": { v, o in
        try thickCylinderBoreCheck(pI: v[0], pO: v[1], rI: v[2], rO: v[3], nu: v[4], sy: v[5], ends: try option(o, 0))
    },
    "thick_sphere_stresses": { v, o in
        try thickSphereStresses(pI: v[0], pO: v[1], rI: v[2], rO: v[3], r: v[4])
    },
    "compound_cylinder_interface_pressure": { v, o in
        try compoundCylinderInterfacePressure(delta: v[0], rI: v[1], rC: v[2], rO: v[3], eInner: v[4], nuInner: v[5], eOuter: v[6], nuOuter: v[7])
    },
    "compound_cylinder_stresses": { v, o in
        try compoundCylinderStresses(delta: v[0], pI: v[1], pO: v[2], rI: v[3], rC: v[4], rO: v[5], eInner: v[6], nuInner: v[7], eOuter: v[8], nuOuter: v[9], r: v[10])
    },
    "cylinder_thickness_hoop": { v, o in
        try cylinderThicknessHoop(p: v[0], r: v[1], s: v[2], e: v[3])
    },
    "cylinder_pressure_hoop": { v, o in
        try cylinderPressureHoop(t: v[0], r: v[1], s: v[2], e: v[3])
    },
    "cylinder_thickness_axial": { v, o in
        try cylinderThicknessAxial(p: v[0], r: v[1], s: v[2], e: v[3])
    },
    "cylinder_pressure_axial": { v, o in
        try cylinderPressureAxial(t: v[0], r: v[1], s: v[2], e: v[3])
    },
    "sphere_thickness": { v, o in
        try sphereThickness(p: v[0], r: v[1], s: v[2], e: v[3])
    },
    "sphere_pressure": { v, o in
        try spherePressure(t: v[0], r: v[1], s: v[2], e: v[3])
    },
    "ellipsoidal_head_stresses": { v, o in
        try ellipsoidalHeadStresses(p: v[0], a: v[1], b: v[2], t: v[3])
    },
    "ellipsoidal_head_thickness": { v, o in
        try ellipsoidalHeadThickness(p: v[0], a: v[1], b: v[2], s: v[3], e: v[4])
    },
    "ellipsoidal_head_pressure": { v, o in
        try ellipsoidalHeadPressure(t: v[0], a: v[1], b: v[2], s: v[3], e: v[4])
    },
    "conical_shell_stresses": { v, o in
        try conicalShellStresses(p: v[0], r: v[1], t: v[2], alpha: v[3])
    },
    "conical_shell_thickness": { v, o in
        try conicalShellThickness(p: v[0], r: v[1], s: v[2], e: v[3], alpha: v[4])
    },
    "conical_shell_pressure": { v, o in
        try conicalShellPressure(t: v[0], r: v[1], s: v[2], e: v[3], alpha: v[4])
    },
    "flat_circular_cover_thickness": { v, o in
        try flatCircularCoverThickness(p: v[0], a: v[1], s: v[2], e: v[3], nu: v[4], edge: try option(o, 0))
    },
    "flat_circular_cover_pressure": { v, o in
        try flatCircularCoverPressure(t: v[0], a: v[1], s: v[2], e: v[3], nu: v[4], edge: try option(o, 0))
    },
    "opening_area_balance": { v, o in
        try openingAreaBalance(d: v[0], tR: v[1], t: v[2], width: v[3], tN: v[4], tRn: v[5], height: v[6], extra: v[7])
    },
    "flange_bolt_loads": { v, o in
        try flangeBoltLoads(g: v[0], b: v[1], p: v[2], gasketStressOperation: v[3], gasketStressSeating: v[4], boltStress: v[5])
    },
    "external_collapse_long": { v, o in
        try externalCollapseLong(e: v[0], nu: v[1], t: v[2], d: v[3])
    },
    "external_collapse_finite": { v, o in
        try externalCollapseFinite(e: v[0], nu: v[1], t: v[2], d: v[3], length: v[4])
    },
    "external_collapse": { v, o in
        try externalCollapse(e: v[0], nu: v[1], t: v[2], d: v[3], length: v[4])
    },
    "external_strain_factor": { v, o in
        try externalStrainFactor(nu: v[0], d: v[1], t: v[2], length: v[3])
    },
    "largest_unsupported_length": { v, o in
        try largestUnsupportedLength(p: v[0], e: v[1], nu: v[2], t: v[3], d: v[4], designFactor: v[5])
    },
    "autofrettage_pressure": { v, o in
        try autofrettagePressure(rI: v[0], rO: v[1], c: v[2], sy: v[3], criterion: try option(o, 0))
    },
    "autofrettage_residual_stresses": { v, o in
        try autofrettageResidualStresses(rI: v[0], rO: v[1], c: v[2], sy: v[3], criterion: try option(o, 0), r: v[4])
    },
    "full_yield_pressure": { v, o in
        try fullYieldPressure(rI: v[0], rO: v[1], sy: v[2], criterion: try option(o, 0))
    },
    "thick_cylinder_thermal_stress": { v, o in
        try thickCylinderThermalStress(e: v[0], alpha: v[1], nu: v[2], rI: v[3], rO: v[4], dt: v[5], r: v[6])
    },
    "pipe_pressure_thickness": { v, o in
        try pipePressureThickness(p: v[0], dO: v[1], s: v[2])
    },
    "pipe_pressure_thickness_simple": { v, o in
        try pipePressureThicknessSimple(p: v[0], dO: v[1], s: v[2])
    },
    "pipe_pressure_from_thickness": { v, o in
        try pipePressureFromThickness(t: v[0], dO: v[1], s: v[2])
    },
    "pipe_thickness_with_allowances": { v, o in
        try pipeThicknessWithAllowances(t: v[0], c: v[1])
    },
    "pipe_order_thickness": { v, o in
        try pipeOrderThickness(tM: v[0], tol: v[1])
    },
    "pipe_bending_stress": { v, o in
        try pipeBendingStress(mIn: v[0], mOut: v[1], iIn: v[2], iOut: v[3], z: v[4])
    },
    "pipe_torsion_stress": { v, o in
        try pipeTorsionStress(mT: v[0], z: v[1])
    },
    "pipe_displacement_stress": { v, o in
        try pipeDisplacementStress(sA: v[0], sB: v[1], sT: v[2])
    },
    "pipe_sustained_stress": { v, o in
        try pipeSustainedStress(p: v[0], d: v[1], t: v[2], fAxial: v[3], mIn: v[4], mOut: v[5], mT: v[6], iIn: v[7], iOut: v[8], area: v[9], z: v[10])
    },
    "pipe_sustained_check": { v, o in
        try pipeSustainedCheck(sL: v[0], sH: v[1])
    },
    "saddle_bending_moments": { v, o in
        try saddleBendingMoments(q: v[0], l: v[1], r: v[2], h: v[3], a: v[4])
    },
    "saddle_longitudinal_stress": { v, o in
        try saddleLongitudinalStress(m: v[0], r: v[1], t: v[2], k1: v[3])
    },
    "saddle_shear_stress": { v, o in
        try saddleShearStress(v: v[0], r: v[1], t: v[2])
    },
]

let floatCalls: [String: Call] = [
    "thin_wall_membrane_stresses": { v, o in
        try thinWallMembraneStresses(p: Float(v[0]), r: Float(v[1]), t: Float(v[2]), shape: try option(o, 0), ends: try option(o, 1))
    },
    "thin_wall_required_thickness": { v, o in
        try thinWallRequiredThickness(p: Float(v[0]), r: Float(v[1]), sigmaAllow: Float(v[2]), jointEfficiency: Float(v[3]), shape: try option(o, 0))
    },
    "lame_radial_stress": { v, o in
        try lameRadialStress(pI: Float(v[0]), pO: Float(v[1]), rI: Float(v[2]), rO: Float(v[3]), r: Float(v[4]))
    },
    "lame_hoop_stress": { v, o in
        try lameHoopStress(pI: Float(v[0]), pO: Float(v[1]), rI: Float(v[2]), rO: Float(v[3]), r: Float(v[4]))
    },
    "thick_cylinder_axial_stress": { v, o in
        try thickCylinderAxialStress(pI: Float(v[0]), pO: Float(v[1]), rI: Float(v[2]), rO: Float(v[3]), nu: Float(v[4]), ends: try option(o, 0))
    },
    "lame_radial_displacement": { v, o in
        try lameRadialDisplacement(pI: Float(v[0]), pO: Float(v[1]), rI: Float(v[2]), rO: Float(v[3]), r: Float(v[4]), eModulus: Float(v[5]), nu: Float(v[6]), ends: try option(o, 0))
    },
    "thick_cylinder_bore_check": { v, o in
        try thickCylinderBoreCheck(pI: Float(v[0]), pO: Float(v[1]), rI: Float(v[2]), rO: Float(v[3]), nu: Float(v[4]), sy: Float(v[5]), ends: try option(o, 0))
    },
    "thick_sphere_stresses": { v, o in
        try thickSphereStresses(pI: Float(v[0]), pO: Float(v[1]), rI: Float(v[2]), rO: Float(v[3]), r: Float(v[4]))
    },
    "compound_cylinder_interface_pressure": { v, o in
        try compoundCylinderInterfacePressure(delta: Float(v[0]), rI: Float(v[1]), rC: Float(v[2]), rO: Float(v[3]), eInner: Float(v[4]), nuInner: Float(v[5]), eOuter: Float(v[6]), nuOuter: Float(v[7]))
    },
    "compound_cylinder_stresses": { v, o in
        try compoundCylinderStresses(delta: Float(v[0]), pI: Float(v[1]), pO: Float(v[2]), rI: Float(v[3]), rC: Float(v[4]), rO: Float(v[5]), eInner: Float(v[6]), nuInner: Float(v[7]), eOuter: Float(v[8]), nuOuter: Float(v[9]), r: Float(v[10]))
    },
    "cylinder_thickness_hoop": { v, o in
        try cylinderThicknessHoop(p: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]))
    },
    "cylinder_pressure_hoop": { v, o in
        try cylinderPressureHoop(t: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]))
    },
    "cylinder_thickness_axial": { v, o in
        try cylinderThicknessAxial(p: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]))
    },
    "cylinder_pressure_axial": { v, o in
        try cylinderPressureAxial(t: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]))
    },
    "sphere_thickness": { v, o in
        try sphereThickness(p: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]))
    },
    "sphere_pressure": { v, o in
        try spherePressure(t: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]))
    },
    "ellipsoidal_head_stresses": { v, o in
        try ellipsoidalHeadStresses(p: Float(v[0]), a: Float(v[1]), b: Float(v[2]), t: Float(v[3]))
    },
    "ellipsoidal_head_thickness": { v, o in
        try ellipsoidalHeadThickness(p: Float(v[0]), a: Float(v[1]), b: Float(v[2]), s: Float(v[3]), e: Float(v[4]))
    },
    "ellipsoidal_head_pressure": { v, o in
        try ellipsoidalHeadPressure(t: Float(v[0]), a: Float(v[1]), b: Float(v[2]), s: Float(v[3]), e: Float(v[4]))
    },
    "conical_shell_stresses": { v, o in
        try conicalShellStresses(p: Float(v[0]), r: Float(v[1]), t: Float(v[2]), alpha: Float(v[3]))
    },
    "conical_shell_thickness": { v, o in
        try conicalShellThickness(p: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]), alpha: Float(v[4]))
    },
    "conical_shell_pressure": { v, o in
        try conicalShellPressure(t: Float(v[0]), r: Float(v[1]), s: Float(v[2]), e: Float(v[3]), alpha: Float(v[4]))
    },
    "flat_circular_cover_thickness": { v, o in
        try flatCircularCoverThickness(p: Float(v[0]), a: Float(v[1]), s: Float(v[2]), e: Float(v[3]), nu: Float(v[4]), edge: try option(o, 0))
    },
    "flat_circular_cover_pressure": { v, o in
        try flatCircularCoverPressure(t: Float(v[0]), a: Float(v[1]), s: Float(v[2]), e: Float(v[3]), nu: Float(v[4]), edge: try option(o, 0))
    },
    "opening_area_balance": { v, o in
        try openingAreaBalance(d: Float(v[0]), tR: Float(v[1]), t: Float(v[2]), width: Float(v[3]), tN: Float(v[4]), tRn: Float(v[5]), height: Float(v[6]), extra: Float(v[7]))
    },
    "flange_bolt_loads": { v, o in
        try flangeBoltLoads(g: Float(v[0]), b: Float(v[1]), p: Float(v[2]), gasketStressOperation: Float(v[3]), gasketStressSeating: Float(v[4]), boltStress: Float(v[5]))
    },
    "external_collapse_long": { v, o in
        try externalCollapseLong(e: Float(v[0]), nu: Float(v[1]), t: Float(v[2]), d: Float(v[3]))
    },
    "external_collapse_finite": { v, o in
        try externalCollapseFinite(e: Float(v[0]), nu: Float(v[1]), t: Float(v[2]), d: Float(v[3]), length: Float(v[4]))
    },
    "external_collapse": { v, o in
        try externalCollapse(e: Float(v[0]), nu: Float(v[1]), t: Float(v[2]), d: Float(v[3]), length: Float(v[4]))
    },
    "external_strain_factor": { v, o in
        try externalStrainFactor(nu: Float(v[0]), d: Float(v[1]), t: Float(v[2]), length: Float(v[3]))
    },
    "largest_unsupported_length": { v, o in
        try largestUnsupportedLength(p: Float(v[0]), e: Float(v[1]), nu: Float(v[2]), t: Float(v[3]), d: Float(v[4]), designFactor: Float(v[5]))
    },
    "autofrettage_pressure": { v, o in
        try autofrettagePressure(rI: Float(v[0]), rO: Float(v[1]), c: Float(v[2]), sy: Float(v[3]), criterion: try option(o, 0))
    },
    "autofrettage_residual_stresses": { v, o in
        try autofrettageResidualStresses(rI: Float(v[0]), rO: Float(v[1]), c: Float(v[2]), sy: Float(v[3]), criterion: try option(o, 0), r: Float(v[4]))
    },
    "full_yield_pressure": { v, o in
        try fullYieldPressure(rI: Float(v[0]), rO: Float(v[1]), sy: Float(v[2]), criterion: try option(o, 0))
    },
    "thick_cylinder_thermal_stress": { v, o in
        try thickCylinderThermalStress(e: Float(v[0]), alpha: Float(v[1]), nu: Float(v[2]), rI: Float(v[3]), rO: Float(v[4]), dt: Float(v[5]), r: Float(v[6]))
    },
    "pipe_pressure_thickness": { v, o in
        try pipePressureThickness(p: Float(v[0]), dO: Float(v[1]), s: Float(v[2]))
    },
    "pipe_pressure_thickness_simple": { v, o in
        try pipePressureThicknessSimple(p: Float(v[0]), dO: Float(v[1]), s: Float(v[2]))
    },
    "pipe_pressure_from_thickness": { v, o in
        try pipePressureFromThickness(t: Float(v[0]), dO: Float(v[1]), s: Float(v[2]))
    },
    "pipe_thickness_with_allowances": { v, o in
        try pipeThicknessWithAllowances(t: Float(v[0]), c: Float(v[1]))
    },
    "pipe_order_thickness": { v, o in
        try pipeOrderThickness(tM: Float(v[0]), tol: Float(v[1]))
    },
    "pipe_bending_stress": { v, o in
        try pipeBendingStress(mIn: Float(v[0]), mOut: Float(v[1]), iIn: Float(v[2]), iOut: Float(v[3]), z: Float(v[4]))
    },
    "pipe_torsion_stress": { v, o in
        try pipeTorsionStress(mT: Float(v[0]), z: Float(v[1]))
    },
    "pipe_displacement_stress": { v, o in
        try pipeDisplacementStress(sA: Float(v[0]), sB: Float(v[1]), sT: Float(v[2]))
    },
    "pipe_sustained_stress": { v, o in
        try pipeSustainedStress(p: Float(v[0]), d: Float(v[1]), t: Float(v[2]), fAxial: Float(v[3]), mIn: Float(v[4]), mOut: Float(v[5]), mT: Float(v[6]), iIn: Float(v[7]), iOut: Float(v[8]), area: Float(v[9]), z: Float(v[10]))
    },
    "pipe_sustained_check": { v, o in
        try pipeSustainedCheck(sL: Float(v[0]), sH: Float(v[1]))
    },
    "saddle_bending_moments": { v, o in
        try saddleBendingMoments(q: Float(v[0]), l: Float(v[1]), r: Float(v[2]), h: Float(v[3]), a: Float(v[4]))
    },
    "saddle_longitudinal_stress": { v, o in
        try saddleLongitudinalStress(m: Float(v[0]), r: Float(v[1]), t: Float(v[2]), k1: Float(v[3]))
    },
    "saddle_shear_stress": { v, o in
        try saddleShearStress(v: Float(v[0]), r: Float(v[1]), t: Float(v[2]))
    },
]

let uncertainCalls: [String: Call] = [
    "thin_wall_membrane_stresses": { v, o in
        try thinWallMembraneStresses(p: Measured(v[0]), r: Measured(v[1]), t: Measured(v[2]), shape: try option(o, 0), ends: try option(o, 1))
    },
    "thin_wall_required_thickness": { v, o in
        try thinWallRequiredThickness(p: Measured(v[0]), r: Measured(v[1]), sigmaAllow: Measured(v[2]), jointEfficiency: Measured(v[3]), shape: try option(o, 0))
    },
    "lame_radial_stress": { v, o in
        try lameRadialStress(pI: Measured(v[0]), pO: Measured(v[1]), rI: Measured(v[2]), rO: Measured(v[3]), r: Measured(v[4]))
    },
    "lame_hoop_stress": { v, o in
        try lameHoopStress(pI: Measured(v[0]), pO: Measured(v[1]), rI: Measured(v[2]), rO: Measured(v[3]), r: Measured(v[4]))
    },
    "thick_cylinder_axial_stress": { v, o in
        try thickCylinderAxialStress(pI: Measured(v[0]), pO: Measured(v[1]), rI: Measured(v[2]), rO: Measured(v[3]), nu: Measured(v[4]), ends: try option(o, 0))
    },
    "lame_radial_displacement": { v, o in
        try lameRadialDisplacement(pI: Measured(v[0]), pO: Measured(v[1]), rI: Measured(v[2]), rO: Measured(v[3]), r: Measured(v[4]), eModulus: Measured(v[5]), nu: Measured(v[6]), ends: try option(o, 0))
    },
    "thick_cylinder_bore_check": { v, o in
        try thickCylinderBoreCheck(pI: Measured(v[0]), pO: Measured(v[1]), rI: Measured(v[2]), rO: Measured(v[3]), nu: Measured(v[4]), sy: Measured(v[5]), ends: try option(o, 0))
    },
    "thick_sphere_stresses": { v, o in
        try thickSphereStresses(pI: Measured(v[0]), pO: Measured(v[1]), rI: Measured(v[2]), rO: Measured(v[3]), r: Measured(v[4]))
    },
    "compound_cylinder_interface_pressure": { v, o in
        try compoundCylinderInterfacePressure(delta: Measured(v[0]), rI: Measured(v[1]), rC: Measured(v[2]), rO: Measured(v[3]), eInner: Measured(v[4]), nuInner: Measured(v[5]), eOuter: Measured(v[6]), nuOuter: Measured(v[7]))
    },
    "compound_cylinder_stresses": { v, o in
        try compoundCylinderStresses(delta: Measured(v[0]), pI: Measured(v[1]), pO: Measured(v[2]), rI: Measured(v[3]), rC: Measured(v[4]), rO: Measured(v[5]), eInner: Measured(v[6]), nuInner: Measured(v[7]), eOuter: Measured(v[8]), nuOuter: Measured(v[9]), r: Measured(v[10]))
    },
    "cylinder_thickness_hoop": { v, o in
        try cylinderThicknessHoop(p: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]))
    },
    "cylinder_pressure_hoop": { v, o in
        try cylinderPressureHoop(t: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]))
    },
    "cylinder_thickness_axial": { v, o in
        try cylinderThicknessAxial(p: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]))
    },
    "cylinder_pressure_axial": { v, o in
        try cylinderPressureAxial(t: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]))
    },
    "sphere_thickness": { v, o in
        try sphereThickness(p: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]))
    },
    "sphere_pressure": { v, o in
        try spherePressure(t: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]))
    },
    "ellipsoidal_head_stresses": { v, o in
        try ellipsoidalHeadStresses(p: Measured(v[0]), a: Measured(v[1]), b: Measured(v[2]), t: Measured(v[3]))
    },
    "ellipsoidal_head_thickness": { v, o in
        try ellipsoidalHeadThickness(p: Measured(v[0]), a: Measured(v[1]), b: Measured(v[2]), s: Measured(v[3]), e: Measured(v[4]))
    },
    "ellipsoidal_head_pressure": { v, o in
        try ellipsoidalHeadPressure(t: Measured(v[0]), a: Measured(v[1]), b: Measured(v[2]), s: Measured(v[3]), e: Measured(v[4]))
    },
    "conical_shell_stresses": { v, o in
        try conicalShellStresses(p: Measured(v[0]), r: Measured(v[1]), t: Measured(v[2]), alpha: Measured(v[3]))
    },
    "conical_shell_thickness": { v, o in
        try conicalShellThickness(p: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]), alpha: Measured(v[4]))
    },
    "conical_shell_pressure": { v, o in
        try conicalShellPressure(t: Measured(v[0]), r: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]), alpha: Measured(v[4]))
    },
    "flat_circular_cover_thickness": { v, o in
        try flatCircularCoverThickness(p: Measured(v[0]), a: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]), nu: Measured(v[4]), edge: try option(o, 0))
    },
    "flat_circular_cover_pressure": { v, o in
        try flatCircularCoverPressure(t: Measured(v[0]), a: Measured(v[1]), s: Measured(v[2]), e: Measured(v[3]), nu: Measured(v[4]), edge: try option(o, 0))
    },
    "opening_area_balance": { v, o in
        try openingAreaBalance(d: Measured(v[0]), tR: Measured(v[1]), t: Measured(v[2]), width: Measured(v[3]), tN: Measured(v[4]), tRn: Measured(v[5]), height: Measured(v[6]), extra: Measured(v[7]))
    },
    "flange_bolt_loads": { v, o in
        try flangeBoltLoads(g: Measured(v[0]), b: Measured(v[1]), p: Measured(v[2]), gasketStressOperation: Measured(v[3]), gasketStressSeating: Measured(v[4]), boltStress: Measured(v[5]))
    },
    "external_collapse_long": { v, o in
        try externalCollapseLong(e: Measured(v[0]), nu: Measured(v[1]), t: Measured(v[2]), d: Measured(v[3]))
    },
    "external_collapse_finite": { v, o in
        try externalCollapseFinite(e: Measured(v[0]), nu: Measured(v[1]), t: Measured(v[2]), d: Measured(v[3]), length: Measured(v[4]))
    },
    "external_strain_factor": { v, o in
        try externalStrainFactor(nu: Measured(v[0]), d: Measured(v[1]), t: Measured(v[2]), length: Measured(v[3]))
    },
    "autofrettage_pressure": { v, o in
        try autofrettagePressure(rI: Measured(v[0]), rO: Measured(v[1]), c: Measured(v[2]), sy: Measured(v[3]), criterion: try option(o, 0))
    },
    "autofrettage_residual_stresses": { v, o in
        try autofrettageResidualStresses(rI: Measured(v[0]), rO: Measured(v[1]), c: Measured(v[2]), sy: Measured(v[3]), criterion: try option(o, 0), r: Measured(v[4]))
    },
    "full_yield_pressure": { v, o in
        try fullYieldPressure(rI: Measured(v[0]), rO: Measured(v[1]), sy: Measured(v[2]), criterion: try option(o, 0))
    },
    "thick_cylinder_thermal_stress": { v, o in
        try thickCylinderThermalStress(e: Measured(v[0]), alpha: Measured(v[1]), nu: Measured(v[2]), rI: Measured(v[3]), rO: Measured(v[4]), dt: Measured(v[5]), r: Measured(v[6]))
    },
    "pipe_pressure_thickness": { v, o in
        try pipePressureThickness(p: Measured(v[0]), dO: Measured(v[1]), s: Measured(v[2]))
    },
    "pipe_pressure_thickness_simple": { v, o in
        try pipePressureThicknessSimple(p: Measured(v[0]), dO: Measured(v[1]), s: Measured(v[2]))
    },
    "pipe_pressure_from_thickness": { v, o in
        try pipePressureFromThickness(t: Measured(v[0]), dO: Measured(v[1]), s: Measured(v[2]))
    },
    "pipe_thickness_with_allowances": { v, o in
        try pipeThicknessWithAllowances(t: Measured(v[0]), c: Measured(v[1]))
    },
    "pipe_order_thickness": { v, o in
        try pipeOrderThickness(tM: Measured(v[0]), tol: Measured(v[1]))
    },
    "pipe_bending_stress": { v, o in
        try pipeBendingStress(mIn: Measured(v[0]), mOut: Measured(v[1]), iIn: Measured(v[2]), iOut: Measured(v[3]), z: Measured(v[4]))
    },
    "pipe_torsion_stress": { v, o in
        try pipeTorsionStress(mT: Measured(v[0]), z: Measured(v[1]))
    },
    "pipe_displacement_stress": { v, o in
        try pipeDisplacementStress(sA: Measured(v[0]), sB: Measured(v[1]), sT: Measured(v[2]))
    },
    "pipe_sustained_stress": { v, o in
        try pipeSustainedStress(p: Measured(v[0]), d: Measured(v[1]), t: Measured(v[2]), fAxial: Measured(v[3]), mIn: Measured(v[4]), mOut: Measured(v[5]), mT: Measured(v[6]), iIn: Measured(v[7]), iOut: Measured(v[8]), area: Measured(v[9]), z: Measured(v[10]))
    },
    "pipe_sustained_check": { v, o in
        try pipeSustainedCheck(sL: Measured(v[0]), sH: Measured(v[1]))
    },
    "saddle_bending_moments": { v, o in
        try saddleBendingMoments(q: Measured(v[0]), l: Measured(v[1]), r: Measured(v[2]), h: Measured(v[3]), a: Measured(v[4]))
    },
    "saddle_longitudinal_stress": { v, o in
        try saddleLongitudinalStress(m: Measured(v[0]), r: Measured(v[1]), t: Measured(v[2]), k1: Measured(v[3]))
    },
    "saddle_shear_stress": { v, o in
        try saddleShearStress(v: Measured(v[0]), r: Measured(v[1]), t: Measured(v[2]))
    },
]

