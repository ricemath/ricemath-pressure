# Written by tools/gen_r_functions.py from the C header. Do not edit.

.rm_enum_shape <- c(cylinder = 0L, sphere = 1L)
.rm_enum_ends <- c(open = 0L, closed = 1L, plane_strain = 2L)
.rm_enum_edge <- c(clamped = 0L, free_turning = 1L)
.rm_enum_criterion <- c(tresca = 0L, von_mises_closed_ends = 1L)

thin_wall_membrane_stresses <- function(p, r, t, shape, ends, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("thin_wall_membrane_stresses", list(p = p, r = r, t = t), list(shape = .rm_enum(.rm_enum_shape, shape, "shape"), ends = .rm_enum(.rm_enum_ends, ends, "ends")), std_dev, correlation, settings)
}

thin_wall_required_thickness <- function(p, r, sigma_allow, joint_efficiency, shape, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("thin_wall_required_thickness", list(p = p, r = r, sigma_allow = sigma_allow, joint_efficiency = joint_efficiency), list(shape = .rm_enum(.rm_enum_shape, shape, "shape")), std_dev, correlation, settings)
}

lame_radial_stress <- function(p_i, p_o, r_i, r_o, r, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("lame_radial_stress", list(p_i = p_i, p_o = p_o, r_i = r_i, r_o = r_o, r = r), list(), std_dev, correlation, settings)
}

lame_hoop_stress <- function(p_i, p_o, r_i, r_o, r, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("lame_hoop_stress", list(p_i = p_i, p_o = p_o, r_i = r_i, r_o = r_o, r = r), list(), std_dev, correlation, settings)
}

thick_cylinder_axial_stress <- function(p_i, p_o, r_i, r_o, nu, ends, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("thick_cylinder_axial_stress", list(p_i = p_i, p_o = p_o, r_i = r_i, r_o = r_o, nu = nu), list(ends = .rm_enum(.rm_enum_ends, ends, "ends")), std_dev, correlation, settings)
}

lame_radial_displacement <- function(p_i, p_o, r_i, r_o, r, e_modulus, nu, ends, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("lame_radial_displacement", list(p_i = p_i, p_o = p_o, r_i = r_i, r_o = r_o, r = r, e_modulus = e_modulus, nu = nu), list(ends = .rm_enum(.rm_enum_ends, ends, "ends")), std_dev, correlation, settings)
}

thick_cylinder_bore_check <- function(p_i, p_o, r_i, r_o, nu, sy, ends, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("thick_cylinder_bore_check", list(p_i = p_i, p_o = p_o, r_i = r_i, r_o = r_o, nu = nu, sy = sy), list(ends = .rm_enum(.rm_enum_ends, ends, "ends")), std_dev, correlation, settings)
}

thick_sphere_stresses <- function(p_i, p_o, r_i, r_o, r, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("thick_sphere_stresses", list(p_i = p_i, p_o = p_o, r_i = r_i, r_o = r_o, r = r), list(), std_dev, correlation, settings)
}

compound_cylinder_interface_pressure <- function(delta, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("compound_cylinder_interface_pressure", list(delta = delta, r_i = r_i, r_c = r_c, r_o = r_o, e_inner = e_inner, nu_inner = nu_inner, e_outer = e_outer, nu_outer = nu_outer), list(), std_dev, correlation, settings)
}

compound_cylinder_stresses <- function(delta, p_i, p_o, r_i, r_c, r_o, e_inner, nu_inner, e_outer, nu_outer, r, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("compound_cylinder_stresses", list(delta = delta, p_i = p_i, p_o = p_o, r_i = r_i, r_c = r_c, r_o = r_o, e_inner = e_inner, nu_inner = nu_inner, e_outer = e_outer, nu_outer = nu_outer, r = r), list(), std_dev, correlation, settings)
}

cylinder_thickness_hoop <- function(p, r, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("cylinder_thickness_hoop", list(p = p, r = r, s = s, e = e), list(), std_dev, correlation, settings)
}

cylinder_pressure_hoop <- function(t, r, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("cylinder_pressure_hoop", list(t = t, r = r, s = s, e = e), list(), std_dev, correlation, settings)
}

cylinder_thickness_axial <- function(p, r, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("cylinder_thickness_axial", list(p = p, r = r, s = s, e = e), list(), std_dev, correlation, settings)
}

cylinder_pressure_axial <- function(t, r, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("cylinder_pressure_axial", list(t = t, r = r, s = s, e = e), list(), std_dev, correlation, settings)
}

sphere_thickness <- function(p, r, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("sphere_thickness", list(p = p, r = r, s = s, e = e), list(), std_dev, correlation, settings)
}

sphere_pressure <- function(t, r, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("sphere_pressure", list(t = t, r = r, s = s, e = e), list(), std_dev, correlation, settings)
}

ellipsoidal_head_stresses <- function(p, a, b, t, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("ellipsoidal_head_stresses", list(p = p, a = a, b = b, t = t), list(), std_dev, correlation, settings)
}

ellipsoidal_head_thickness <- function(p, a, b, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("ellipsoidal_head_thickness", list(p = p, a = a, b = b, s = s, e = e), list(), std_dev, correlation, settings)
}

ellipsoidal_head_pressure <- function(t, a, b, s, e, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("ellipsoidal_head_pressure", list(t = t, a = a, b = b, s = s, e = e), list(), std_dev, correlation, settings)
}

conical_shell_stresses <- function(p, r, t, alpha, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("conical_shell_stresses", list(p = p, r = r, t = t, alpha = alpha), list(), std_dev, correlation, settings)
}

conical_shell_thickness <- function(p, r, s, e, alpha, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("conical_shell_thickness", list(p = p, r = r, s = s, e = e, alpha = alpha), list(), std_dev, correlation, settings)
}

conical_shell_pressure <- function(t, r, s, e, alpha, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("conical_shell_pressure", list(t = t, r = r, s = s, e = e, alpha = alpha), list(), std_dev, correlation, settings)
}

flat_circular_cover_thickness <- function(p, a, s, e, nu, edge, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("flat_circular_cover_thickness", list(p = p, a = a, s = s, e = e, nu = nu), list(edge = .rm_enum(.rm_enum_edge, edge, "edge")), std_dev, correlation, settings)
}

flat_circular_cover_pressure <- function(t, a, s, e, nu, edge, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("flat_circular_cover_pressure", list(t = t, a = a, s = s, e = e, nu = nu), list(edge = .rm_enum(.rm_enum_edge, edge, "edge")), std_dev, correlation, settings)
}

opening_area_balance <- function(d, t_r, t, width, t_n, t_rn, height, extra, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("opening_area_balance", list(d = d, t_r = t_r, t = t, width = width, t_n = t_n, t_rn = t_rn, height = height, extra = extra), list(), std_dev, correlation, settings)
}

flange_bolt_loads <- function(g, b, p, gasket_stress_operation, gasket_stress_seating, bolt_stress, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("flange_bolt_loads", list(g = g, b = b, p = p, gasket_stress_operation = gasket_stress_operation, gasket_stress_seating = gasket_stress_seating, bolt_stress = bolt_stress), list(), std_dev, correlation, settings)
}

external_collapse_long <- function(e, nu, t, d, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("external_collapse_long", list(e = e, nu = nu, t = t, d = d), list(), std_dev, correlation, settings)
}

external_collapse_finite <- function(e, nu, t, d, length, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("external_collapse_finite", list(e = e, nu = nu, t = t, d = d, length = length), list(), std_dev, correlation, settings)
}

external_collapse <- function(e, nu, t, d, length, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("external_collapse", list(e = e, nu = nu, t = t, d = d, length = length), list(), std_dev, correlation, settings)
}

external_strain_factor <- function(nu, d, t, length, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("external_strain_factor", list(nu = nu, d = d, t = t, length = length), list(), std_dev, correlation, settings)
}

largest_unsupported_length <- function(p, e, nu, t, d, design_factor, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("largest_unsupported_length", list(p = p, e = e, nu = nu, t = t, d = d, design_factor = design_factor), list(), std_dev, correlation, settings)
}

autofrettage_pressure <- function(r_i, r_o, c, sy, criterion, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("autofrettage_pressure", list(r_i = r_i, r_o = r_o, c = c, sy = sy), list(criterion = .rm_enum(.rm_enum_criterion, criterion, "criterion")), std_dev, correlation, settings)
}

autofrettage_residual_stresses <- function(r_i, r_o, c, sy, criterion, r, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("autofrettage_residual_stresses", list(r_i = r_i, r_o = r_o, c = c, sy = sy, r = r), list(criterion = .rm_enum(.rm_enum_criterion, criterion, "criterion")), std_dev, correlation, settings)
}

full_yield_pressure <- function(r_i, r_o, sy, criterion, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("full_yield_pressure", list(r_i = r_i, r_o = r_o, sy = sy), list(criterion = .rm_enum(.rm_enum_criterion, criterion, "criterion")), std_dev, correlation, settings)
}

thick_cylinder_thermal_stress <- function(e, alpha, nu, r_i, r_o, dt, r, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("thick_cylinder_thermal_stress", list(e = e, alpha = alpha, nu = nu, r_i = r_i, r_o = r_o, dt = dt, r = r), list(), std_dev, correlation, settings)
}

pipe_pressure_thickness <- function(p, d_o, s, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_pressure_thickness", list(p = p, d_o = d_o, s = s), list(), std_dev, correlation, settings)
}

pipe_pressure_thickness_simple <- function(p, d_o, s, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_pressure_thickness_simple", list(p = p, d_o = d_o, s = s), list(), std_dev, correlation, settings)
}

pipe_pressure_from_thickness <- function(t, d_o, s, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_pressure_from_thickness", list(t = t, d_o = d_o, s = s), list(), std_dev, correlation, settings)
}

pipe_thickness_with_allowances <- function(t, c, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_thickness_with_allowances", list(t = t, c = c), list(), std_dev, correlation, settings)
}

pipe_order_thickness <- function(t_m, tol, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_order_thickness", list(t_m = t_m, tol = tol), list(), std_dev, correlation, settings)
}

pipe_bending_stress <- function(m_in, m_out, i_in, i_out, z, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_bending_stress", list(m_in = m_in, m_out = m_out, i_in = i_in, i_out = i_out, z = z), list(), std_dev, correlation, settings)
}

pipe_torsion_stress <- function(m_t, z, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_torsion_stress", list(m_t = m_t, z = z), list(), std_dev, correlation, settings)
}

pipe_displacement_stress <- function(s_a, s_b, s_t, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_displacement_stress", list(s_a = s_a, s_b = s_b, s_t = s_t), list(), std_dev, correlation, settings)
}

pipe_sustained_stress <- function(p, d, t, f_axial, m_in, m_out, m_t, i_in, i_out, area, z, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_sustained_stress", list(p = p, d = d, t = t, f_axial = f_axial, m_in = m_in, m_out = m_out, m_t = m_t, i_in = i_in, i_out = i_out, area = area, z = z), list(), std_dev, correlation, settings)
}

pipe_sustained_check <- function(s_l, s_h, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("pipe_sustained_check", list(s_l = s_l, s_h = s_h), list(), std_dev, correlation, settings)
}

saddle_bending_moments <- function(q, l, r, h, a, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("saddle_bending_moments", list(q = q, l = l, r = r, h = h, a = a), list(), std_dev, correlation, settings)
}

saddle_longitudinal_stress <- function(m, r, t, k1, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("saddle_longitudinal_stress", list(m = m, r = r, t = t, k1 = k1), list(), std_dev, correlation, settings)
}

saddle_shear_stress <- function(v, r, t, std_dev = NULL, correlation = NULL, settings = NULL) {
  .rm_call("saddle_shear_stress", list(v = v, r = r, t = t), list(), std_dev, correlation, settings)
}

rm_function_names <- c("thin_wall_membrane_stresses", "thin_wall_required_thickness", "lame_radial_stress", "lame_hoop_stress", "thick_cylinder_axial_stress", "lame_radial_displacement", "thick_cylinder_bore_check", "thick_sphere_stresses", "compound_cylinder_interface_pressure", "compound_cylinder_stresses", "cylinder_thickness_hoop", "cylinder_pressure_hoop", "cylinder_thickness_axial", "cylinder_pressure_axial", "sphere_thickness", "sphere_pressure", "ellipsoidal_head_stresses", "ellipsoidal_head_thickness", "ellipsoidal_head_pressure", "conical_shell_stresses", "conical_shell_thickness", "conical_shell_pressure", "flat_circular_cover_thickness", "flat_circular_cover_pressure", "opening_area_balance", "flange_bolt_loads", "external_collapse_long", "external_collapse_finite", "external_collapse", "external_strain_factor", "largest_unsupported_length", "autofrettage_pressure", "autofrettage_residual_stresses", "full_yield_pressure", "thick_cylinder_thermal_stress", "pipe_pressure_thickness", "pipe_pressure_thickness_simple", "pipe_pressure_from_thickness", "pipe_thickness_with_allowances", "pipe_order_thickness", "pipe_bending_stress", "pipe_torsion_stress", "pipe_displacement_stress", "pipe_sustained_stress", "pipe_sustained_check", "saddle_bending_moments", "saddle_longitudinal_stress", "saddle_shear_stress")
