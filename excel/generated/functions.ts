// Written by tools/gen_excel.py from capi/include/ricemath_pressure.h. Do not edit.
// Each entry: id (Excel name), c (C name), js (package name), args [name, kind n|e],
// out and uout (d, s:fields, u, F:fields), uncertain (u, propagate or empty).
export interface Spec {
  id: string;
  c: string;
  js: string;
  args: [string, "n" | "e"][];
  out: string;
  uncertain: string;
  uout: string;
  propagate: boolean;
}

export const SPECS: Spec[] = [
  {"id":"AUTOFRETTAGE_PRESSURE","c":"autofrettage_pressure","js":"autofrettagePressure","args":[["r_i","n"],["r_o","n"],["c","n"],["sy","n"],["criterion","e"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"AUTOFRETTAGE_RESIDUAL_STRESSES","c":"autofrettage_residual_stresses","js":"autofrettageResidualStresses","args":[["r_i","n"],["r_o","n"],["c","n"],["sy","n"],["criterion","e"],["r","n"]],"out":"s:radial,hoop,boreReyields","uncertain":"u","uout":"F:radial,hoop","propagate":true},
  {"id":"COMPOUND_CYLINDER_INTERFACE_PRESSURE","c":"compound_cylinder_interface_pressure","js":"compoundCylinderInterfacePressure","args":[["delta","n"],["r_i","n"],["r_c","n"],["r_o","n"],["e_inner","n"],["nu_inner","n"],["e_outer","n"],["nu_outer","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"COMPOUND_CYLINDER_STRESSES","c":"compound_cylinder_stresses","js":"compoundCylinderStresses","args":[["delta","n"],["p_i","n"],["p_o","n"],["r_i","n"],["r_c","n"],["r_o","n"],["e_inner","n"],["nu_inner","n"],["e_outer","n"],["nu_outer","n"],["r","n"]],"out":"s:radial,hoop","uncertain":"u","uout":"F:radial,hoop","propagate":true},
  {"id":"CONICAL_SHELL_PRESSURE","c":"conical_shell_pressure","js":"conicalShellPressure","args":[["t","n"],["r","n"],["s","n"],["e","n"],["alpha","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"CONICAL_SHELL_STRESSES","c":"conical_shell_stresses","js":"conicalShellStresses","args":[["p","n"],["r","n"],["t","n"],["alpha","n"]],"out":"s:hoop,meridian","uncertain":"u","uout":"F:hoop,meridian","propagate":true},
  {"id":"CONICAL_SHELL_THICKNESS","c":"conical_shell_thickness","js":"conicalShellThickness","args":[["p","n"],["r","n"],["s","n"],["e","n"],["alpha","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"CYLINDER_PRESSURE_AXIAL","c":"cylinder_pressure_axial","js":"cylinderPressureAxial","args":[["t","n"],["r","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"CYLINDER_PRESSURE_HOOP","c":"cylinder_pressure_hoop","js":"cylinderPressureHoop","args":[["t","n"],["r","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"CYLINDER_THICKNESS_AXIAL","c":"cylinder_thickness_axial","js":"cylinderThicknessAxial","args":[["p","n"],["r","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"CYLINDER_THICKNESS_HOOP","c":"cylinder_thickness_hoop","js":"cylinderThicknessHoop","args":[["p","n"],["r","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"ELLIPSOIDAL_HEAD_PRESSURE","c":"ellipsoidal_head_pressure","js":"ellipsoidalHeadPressure","args":[["t","n"],["a","n"],["b","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"ELLIPSOIDAL_HEAD_STRESSES","c":"ellipsoidal_head_stresses","js":"ellipsoidalHeadStresses","args":[["p","n"],["a","n"],["b","n"],["t","n"]],"out":"s:crown,equatorMeridian,equatorHoop","uncertain":"u","uout":"F:crown,equatorMeridian,equatorHoop","propagate":true},
  {"id":"ELLIPSOIDAL_HEAD_THICKNESS","c":"ellipsoidal_head_thickness","js":"ellipsoidalHeadThickness","args":[["p","n"],["a","n"],["b","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"EXTERNAL_COLLAPSE","c":"external_collapse","js":"externalCollapse","args":[["e","n"],["nu","n"],["t","n"],["d","n"],["length","n"]],"out":"s:pressure,governing","uncertain":"","uout":"","propagate":false},
  {"id":"EXTERNAL_COLLAPSE_FINITE","c":"external_collapse_finite","js":"externalCollapseFinite","args":[["e","n"],["nu","n"],["t","n"],["d","n"],["length","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"EXTERNAL_COLLAPSE_LONG","c":"external_collapse_long","js":"externalCollapseLong","args":[["e","n"],["nu","n"],["t","n"],["d","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"EXTERNAL_STRAIN_FACTOR","c":"external_strain_factor","js":"externalStrainFactor","args":[["nu","n"],["d","n"],["t","n"],["length","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"FLANGE_BOLT_LOADS","c":"flange_bolt_loads","js":"flangeBoltLoads","args":[["g","n"],["b","n"],["p","n"],["gasket_stress_operation","n"],["gasket_stress_seating","n"],["bolt_stress","n"]],"out":"s:operating,seating,governing,boltArea","uncertain":"u","uout":"F:operating,seating,governing,boltArea","propagate":true},
  {"id":"FLAT_CIRCULAR_COVER_PRESSURE","c":"flat_circular_cover_pressure","js":"flatCircularCoverPressure","args":[["t","n"],["a","n"],["s","n"],["e","n"],["nu","n"],["edge","e"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"FLAT_CIRCULAR_COVER_THICKNESS","c":"flat_circular_cover_thickness","js":"flatCircularCoverThickness","args":[["p","n"],["a","n"],["s","n"],["e","n"],["nu","n"],["edge","e"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"FULL_YIELD_PRESSURE","c":"full_yield_pressure","js":"fullYieldPressure","args":[["r_i","n"],["r_o","n"],["sy","n"],["criterion","e"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"LAME_HOOP_STRESS","c":"lame_hoop_stress","js":"lameHoopStress","args":[["p_i","n"],["p_o","n"],["r_i","n"],["r_o","n"],["r","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"LAME_RADIAL_DISPLACEMENT","c":"lame_radial_displacement","js":"lameRadialDisplacement","args":[["p_i","n"],["p_o","n"],["r_i","n"],["r_o","n"],["r","n"],["e_modulus","n"],["nu","n"],["ends","e"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"LAME_RADIAL_STRESS","c":"lame_radial_stress","js":"lameRadialStress","args":[["p_i","n"],["p_o","n"],["r_i","n"],["r_o","n"],["r","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"LARGEST_UNSUPPORTED_LENGTH","c":"largest_unsupported_length","js":"largestUnsupportedLength","args":[["p","n"],["e","n"],["nu","n"],["t","n"],["d","n"],["design_factor","n"]],"out":"s:kind,length","uncertain":"","uout":"","propagate":false},
  {"id":"OPENING_AREA_BALANCE","c":"opening_area_balance","js":"openingAreaBalance","args":[["d","n"],["t_r","n"],["t","n"],["width","n"],["t_n","n"],["t_rn","n"],["height","n"],["extra","n"]],"out":"s:removed,shell,nozzle,extra,spare,difference","uncertain":"u","uout":"F:removed,shell,nozzle,extra,spare,difference","propagate":true},
  {"id":"PIPE_BENDING_STRESS","c":"pipe_bending_stress","js":"pipeBendingStress","args":[["m_in","n"],["m_out","n"],["i_in","n"],["i_out","n"],["z","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_DISPLACEMENT_STRESS","c":"pipe_displacement_stress","js":"pipeDisplacementStress","args":[["s_a","n"],["s_b","n"],["s_t","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_ORDER_THICKNESS","c":"pipe_order_thickness","js":"pipeOrderThickness","args":[["t_m","n"],["tol","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_PRESSURE_FROM_THICKNESS","c":"pipe_pressure_from_thickness","js":"pipePressureFromThickness","args":[["t","n"],["d_o","n"],["s","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_PRESSURE_THICKNESS","c":"pipe_pressure_thickness","js":"pipePressureThickness","args":[["p","n"],["d_o","n"],["s","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_PRESSURE_THICKNESS_SIMPLE","c":"pipe_pressure_thickness_simple","js":"pipePressureThicknessSimple","args":[["p","n"],["d_o","n"],["s","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_SUSTAINED_CHECK","c":"pipe_sustained_check","js":"pipeSustainedCheck","args":[["s_l","n"],["s_h","n"]],"out":"s:ratio,margin","uncertain":"u","uout":"F:ratio,margin","propagate":true},
  {"id":"PIPE_SUSTAINED_STRESS","c":"pipe_sustained_stress","js":"pipeSustainedStress","args":[["p","n"],["d","n"],["t","n"],["f_axial","n"],["m_in","n"],["m_out","n"],["m_t","n"],["i_in","n"],["i_out","n"],["area","n"],["z","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_THICKNESS_WITH_ALLOWANCES","c":"pipe_thickness_with_allowances","js":"pipeThicknessWithAllowances","args":[["t","n"],["c","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"PIPE_TORSION_STRESS","c":"pipe_torsion_stress","js":"pipeTorsionStress","args":[["m_t","n"],["z","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"SADDLE_BENDING_MOMENTS","c":"saddle_bending_moments","js":"saddleBendingMoments","args":[["q","n"],["l","n"],["r","n"],["h","n"],["a","n"]],"out":"s:midspan,saddle","uncertain":"u","uout":"F:midspan,saddle","propagate":true},
  {"id":"SADDLE_LONGITUDINAL_STRESS","c":"saddle_longitudinal_stress","js":"saddleLongitudinalStress","args":[["m","n"],["r","n"],["t","n"],["k1","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"SADDLE_SHEAR_STRESS","c":"saddle_shear_stress","js":"saddleShearStress","args":[["v","n"],["r","n"],["t","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"SPHERE_PRESSURE","c":"sphere_pressure","js":"spherePressure","args":[["t","n"],["r","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"SPHERE_THICKNESS","c":"sphere_thickness","js":"sphereThickness","args":[["p","n"],["r","n"],["s","n"],["e","n"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"THICK_CYLINDER_AXIAL_STRESS","c":"thick_cylinder_axial_stress","js":"thickCylinderAxialStress","args":[["p_i","n"],["p_o","n"],["r_i","n"],["r_o","n"],["nu","n"],["ends","e"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
  {"id":"THICK_CYLINDER_BORE_CHECK","c":"thick_cylinder_bore_check","js":"thickCylinderBoreCheck","args":[["p_i","n"],["p_o","n"],["r_i","n"],["r_o","n"],["nu","n"],["sy","n"],["ends","e"]],"out":"s:radial,hoop,axial,vonMises,tresca,safetyFactor","uncertain":"u","uout":"F:radial,hoop,axial,vonMises,tresca,safetyFactor","propagate":true},
  {"id":"THICK_CYLINDER_THERMAL_STRESS","c":"thick_cylinder_thermal_stress","js":"thickCylinderThermalStress","args":[["e","n"],["alpha","n"],["nu","n"],["r_i","n"],["r_o","n"],["dt","n"],["r","n"]],"out":"s:radial,hoop,axial","uncertain":"u","uout":"F:radial,hoop,axial","propagate":true},
  {"id":"THICK_SPHERE_STRESSES","c":"thick_sphere_stresses","js":"thickSphereStresses","args":[["p_i","n"],["p_o","n"],["r_i","n"],["r_o","n"],["r","n"]],"out":"s:radial,hoop","uncertain":"u","uout":"F:radial,hoop","propagate":true},
  {"id":"THIN_WALL_MEMBRANE_STRESSES","c":"thin_wall_membrane_stresses","js":"thinWallMembraneStresses","args":[["p","n"],["r","n"],["t","n"],["shape","e"],["ends","e"]],"out":"s:hoop,axial,radial","uncertain":"u","uout":"F:hoop,axial,radial","propagate":true},
  {"id":"THIN_WALL_REQUIRED_THICKNESS","c":"thin_wall_required_thickness","js":"thinWallRequiredThickness","args":[["p","n"],["r","n"],["sigma_allow","n"],["joint_efficiency","n"],["shape","e"]],"out":"d","uncertain":"u","uout":"u","propagate":true},
];
