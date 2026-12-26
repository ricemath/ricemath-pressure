/* Written by tools/gen_r_functions.py from capi/include/ricemath_pressure.h. Do not edit. */
#include <stddef.h>
#include "glue.h"

static int f_thin_wall_membrane_stresses(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_thin_wall_membrane_stresses(d[0], d[1], d[2], k[0], k[1], (rm_pressure_membrane *)o, e); }
static int p_thin_wall_membrane_stresses(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_thin_wall_membrane_stresses_propagate(v, s, c, k[0], k[1], (rm_pressure_field *)o, g, e); }
static const rm_field fl_thin_wall_membrane_stresses[] = {{"hoop", 'd', offsetof(rm_pressure_membrane, hoop)}, {"axial", 'd', offsetof(rm_pressure_membrane, axial)}, {"radial", 'd', offsetof(rm_pressure_membrane, radial)}};
static const char *const un_thin_wall_membrane_stresses[] = {"hoop", "axial", "radial"};
static const char *const an_thin_wall_membrane_stresses[] = {"p", "r", "t", "shape", "ends"};
static int f_thin_wall_required_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_thin_wall_required_thickness(d[0], d[1], d[2], d[3], k[0], (double *)o, e); }
static int p_thin_wall_required_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_thin_wall_required_thickness_propagate(v, s, c, k[0], (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_thin_wall_required_thickness[] = {{"value", 'd', 0}};
static const char *const un_thin_wall_required_thickness[] = {"value"};
static const char *const an_thin_wall_required_thickness[] = {"p", "r", "sigma_allow", "joint_efficiency", "shape"};
static int f_lame_radial_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_lame_radial_stress(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_lame_radial_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_lame_radial_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_lame_radial_stress[] = {{"value", 'd', 0}};
static const char *const un_lame_radial_stress[] = {"value"};
static const char *const an_lame_radial_stress[] = {"p_i", "p_o", "r_i", "r_o", "r"};
static int f_lame_hoop_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_lame_hoop_stress(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_lame_hoop_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_lame_hoop_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_lame_hoop_stress[] = {{"value", 'd', 0}};
static const char *const un_lame_hoop_stress[] = {"value"};
static const char *const an_lame_hoop_stress[] = {"p_i", "p_o", "r_i", "r_o", "r"};
static int f_thick_cylinder_axial_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_thick_cylinder_axial_stress(d[0], d[1], d[2], d[3], d[4], k[0], (double *)o, e); }
static int p_thick_cylinder_axial_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_thick_cylinder_axial_stress_propagate(v, s, c, k[0], (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_thick_cylinder_axial_stress[] = {{"value", 'd', 0}};
static const char *const un_thick_cylinder_axial_stress[] = {"value"};
static const char *const an_thick_cylinder_axial_stress[] = {"p_i", "p_o", "r_i", "r_o", "nu", "ends"};
static int f_lame_radial_displacement(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_lame_radial_displacement(d[0], d[1], d[2], d[3], d[4], d[5], d[6], k[0], (double *)o, e); }
static int p_lame_radial_displacement(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_lame_radial_displacement_propagate(v, s, c, k[0], (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_lame_radial_displacement[] = {{"value", 'd', 0}};
static const char *const un_lame_radial_displacement[] = {"value"};
static const char *const an_lame_radial_displacement[] = {"p_i", "p_o", "r_i", "r_o", "r", "e_modulus", "nu", "ends"};
static int f_thick_cylinder_bore_check(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_thick_cylinder_bore_check(d[0], d[1], d[2], d[3], d[4], d[5], k[0], (rm_pressure_bore_check *)o, e); }
static int p_thick_cylinder_bore_check(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_thick_cylinder_bore_check_propagate(v, s, c, k[0], (rm_pressure_field *)o, g, e); }
static const rm_field fl_thick_cylinder_bore_check[] = {{"radial", 'd', offsetof(rm_pressure_bore_check, radial)}, {"hoop", 'd', offsetof(rm_pressure_bore_check, hoop)}, {"axial", 'd', offsetof(rm_pressure_bore_check, axial)}, {"von_mises", 'd', offsetof(rm_pressure_bore_check, von_mises)}, {"tresca", 'd', offsetof(rm_pressure_bore_check, tresca)}, {"safety_factor", 'd', offsetof(rm_pressure_bore_check, safety_factor)}};
static const char *const un_thick_cylinder_bore_check[] = {"radial", "hoop", "axial", "von_mises", "tresca", "safety_factor"};
static const char *const an_thick_cylinder_bore_check[] = {"p_i", "p_o", "r_i", "r_o", "nu", "sy", "ends"};
static int f_thick_sphere_stresses(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_thick_sphere_stresses(d[0], d[1], d[2], d[3], d[4], (rm_pressure_thick_sphere *)o, e); }
static int p_thick_sphere_stresses(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_thick_sphere_stresses_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_thick_sphere_stresses[] = {{"radial", 'd', offsetof(rm_pressure_thick_sphere, radial)}, {"hoop", 'd', offsetof(rm_pressure_thick_sphere, hoop)}};
static const char *const un_thick_sphere_stresses[] = {"radial", "hoop"};
static const char *const an_thick_sphere_stresses[] = {"p_i", "p_o", "r_i", "r_o", "r"};
static int f_compound_cylinder_interface_pressure(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_compound_cylinder_interface_pressure(d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7], (double *)o, e); }
static int p_compound_cylinder_interface_pressure(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_compound_cylinder_interface_pressure_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_compound_cylinder_interface_pressure[] = {{"value", 'd', 0}};
static const char *const un_compound_cylinder_interface_pressure[] = {"value"};
static const char *const an_compound_cylinder_interface_pressure[] = {"delta", "r_i", "r_c", "r_o", "e_inner", "nu_inner", "e_outer", "nu_outer"};
static int f_compound_cylinder_stresses(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_compound_cylinder_stresses(d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8], d[9], d[10], (rm_pressure_compound_stresses *)o, e); }
static int p_compound_cylinder_stresses(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_compound_cylinder_stresses_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_compound_cylinder_stresses[] = {{"radial", 'd', offsetof(rm_pressure_compound_stresses, radial)}, {"hoop", 'd', offsetof(rm_pressure_compound_stresses, hoop)}};
static const char *const un_compound_cylinder_stresses[] = {"radial", "hoop"};
static const char *const an_compound_cylinder_stresses[] = {"delta", "p_i", "p_o", "r_i", "r_c", "r_o", "e_inner", "nu_inner", "e_outer", "nu_outer", "r"};
static int f_cylinder_thickness_hoop(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_cylinder_thickness_hoop(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_cylinder_thickness_hoop(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_cylinder_thickness_hoop_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_cylinder_thickness_hoop[] = {{"value", 'd', 0}};
static const char *const un_cylinder_thickness_hoop[] = {"value"};
static const char *const an_cylinder_thickness_hoop[] = {"p", "r", "s", "e"};
static int f_cylinder_pressure_hoop(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_cylinder_pressure_hoop(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_cylinder_pressure_hoop(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_cylinder_pressure_hoop_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_cylinder_pressure_hoop[] = {{"value", 'd', 0}};
static const char *const un_cylinder_pressure_hoop[] = {"value"};
static const char *const an_cylinder_pressure_hoop[] = {"t", "r", "s", "e"};
static int f_cylinder_thickness_axial(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_cylinder_thickness_axial(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_cylinder_thickness_axial(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_cylinder_thickness_axial_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_cylinder_thickness_axial[] = {{"value", 'd', 0}};
static const char *const un_cylinder_thickness_axial[] = {"value"};
static const char *const an_cylinder_thickness_axial[] = {"p", "r", "s", "e"};
static int f_cylinder_pressure_axial(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_cylinder_pressure_axial(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_cylinder_pressure_axial(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_cylinder_pressure_axial_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_cylinder_pressure_axial[] = {{"value", 'd', 0}};
static const char *const un_cylinder_pressure_axial[] = {"value"};
static const char *const an_cylinder_pressure_axial[] = {"t", "r", "s", "e"};
static int f_sphere_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_sphere_thickness(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_sphere_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_sphere_thickness_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_sphere_thickness[] = {{"value", 'd', 0}};
static const char *const un_sphere_thickness[] = {"value"};
static const char *const an_sphere_thickness[] = {"p", "r", "s", "e"};
static int f_sphere_pressure(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_sphere_pressure(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_sphere_pressure(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_sphere_pressure_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_sphere_pressure[] = {{"value", 'd', 0}};
static const char *const un_sphere_pressure[] = {"value"};
static const char *const an_sphere_pressure[] = {"t", "r", "s", "e"};
static int f_ellipsoidal_head_stresses(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_ellipsoidal_head_stresses(d[0], d[1], d[2], d[3], (rm_pressure_head_stresses *)o, e); }
static int p_ellipsoidal_head_stresses(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_ellipsoidal_head_stresses_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_ellipsoidal_head_stresses[] = {{"crown", 'd', offsetof(rm_pressure_head_stresses, crown)}, {"equator_meridian", 'd', offsetof(rm_pressure_head_stresses, equator_meridian)}, {"equator_hoop", 'd', offsetof(rm_pressure_head_stresses, equator_hoop)}};
static const char *const un_ellipsoidal_head_stresses[] = {"crown", "equator_meridian", "equator_hoop"};
static const char *const an_ellipsoidal_head_stresses[] = {"p", "a", "b", "t"};
static int f_ellipsoidal_head_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_ellipsoidal_head_thickness(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_ellipsoidal_head_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_ellipsoidal_head_thickness_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_ellipsoidal_head_thickness[] = {{"value", 'd', 0}};
static const char *const un_ellipsoidal_head_thickness[] = {"value"};
static const char *const an_ellipsoidal_head_thickness[] = {"p", "a", "b", "s", "e"};
static int f_ellipsoidal_head_pressure(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_ellipsoidal_head_pressure(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_ellipsoidal_head_pressure(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_ellipsoidal_head_pressure_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_ellipsoidal_head_pressure[] = {{"value", 'd', 0}};
static const char *const un_ellipsoidal_head_pressure[] = {"value"};
static const char *const an_ellipsoidal_head_pressure[] = {"t", "a", "b", "s", "e"};
static int f_conical_shell_stresses(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_conical_shell_stresses(d[0], d[1], d[2], d[3], (rm_pressure_cone_stresses *)o, e); }
static int p_conical_shell_stresses(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_conical_shell_stresses_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_conical_shell_stresses[] = {{"hoop", 'd', offsetof(rm_pressure_cone_stresses, hoop)}, {"meridian", 'd', offsetof(rm_pressure_cone_stresses, meridian)}};
static const char *const un_conical_shell_stresses[] = {"hoop", "meridian"};
static const char *const an_conical_shell_stresses[] = {"p", "r", "t", "alpha"};
static int f_conical_shell_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_conical_shell_thickness(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_conical_shell_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_conical_shell_thickness_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_conical_shell_thickness[] = {{"value", 'd', 0}};
static const char *const un_conical_shell_thickness[] = {"value"};
static const char *const an_conical_shell_thickness[] = {"p", "r", "s", "e", "alpha"};
static int f_conical_shell_pressure(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_conical_shell_pressure(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_conical_shell_pressure(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_conical_shell_pressure_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_conical_shell_pressure[] = {{"value", 'd', 0}};
static const char *const un_conical_shell_pressure[] = {"value"};
static const char *const an_conical_shell_pressure[] = {"t", "r", "s", "e", "alpha"};
static int f_flat_circular_cover_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_flat_circular_cover_thickness(d[0], d[1], d[2], d[3], d[4], k[0], (double *)o, e); }
static int p_flat_circular_cover_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_flat_circular_cover_thickness_propagate(v, s, c, k[0], (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_flat_circular_cover_thickness[] = {{"value", 'd', 0}};
static const char *const un_flat_circular_cover_thickness[] = {"value"};
static const char *const an_flat_circular_cover_thickness[] = {"p", "a", "s", "e", "nu", "edge"};
static int f_flat_circular_cover_pressure(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_flat_circular_cover_pressure(d[0], d[1], d[2], d[3], d[4], k[0], (double *)o, e); }
static int p_flat_circular_cover_pressure(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_flat_circular_cover_pressure_propagate(v, s, c, k[0], (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_flat_circular_cover_pressure[] = {{"value", 'd', 0}};
static const char *const un_flat_circular_cover_pressure[] = {"value"};
static const char *const an_flat_circular_cover_pressure[] = {"t", "a", "s", "e", "nu", "edge"};
static int f_opening_area_balance(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_opening_area_balance(d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7], (rm_pressure_opening_balance *)o, e); }
static int p_opening_area_balance(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_opening_area_balance_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_opening_area_balance[] = {{"removed", 'd', offsetof(rm_pressure_opening_balance, removed)}, {"shell", 'd', offsetof(rm_pressure_opening_balance, shell)}, {"nozzle", 'd', offsetof(rm_pressure_opening_balance, nozzle)}, {"extra", 'd', offsetof(rm_pressure_opening_balance, extra)}, {"spare", 'd', offsetof(rm_pressure_opening_balance, spare)}, {"difference", 'd', offsetof(rm_pressure_opening_balance, difference)}};
static const char *const un_opening_area_balance[] = {"removed", "shell", "nozzle", "extra", "spare", "difference"};
static const char *const an_opening_area_balance[] = {"d", "t_r", "t", "width", "t_n", "t_rn", "height", "extra"};
static int f_flange_bolt_loads(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_flange_bolt_loads(d[0], d[1], d[2], d[3], d[4], d[5], (rm_pressure_bolt_loads *)o, e); }
static int p_flange_bolt_loads(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_flange_bolt_loads_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_flange_bolt_loads[] = {{"operating", 'd', offsetof(rm_pressure_bolt_loads, operating)}, {"seating", 'd', offsetof(rm_pressure_bolt_loads, seating)}, {"governing", 'd', offsetof(rm_pressure_bolt_loads, governing)}, {"bolt_area", 'd', offsetof(rm_pressure_bolt_loads, bolt_area)}};
static const char *const un_flange_bolt_loads[] = {"operating", "seating", "governing", "bolt_area"};
static const char *const an_flange_bolt_loads[] = {"g", "b", "p", "gasket_stress_operation", "gasket_stress_seating", "bolt_stress"};
static int f_external_collapse_long(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_external_collapse_long(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_external_collapse_long(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_external_collapse_long_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_external_collapse_long[] = {{"value", 'd', 0}};
static const char *const un_external_collapse_long[] = {"value"};
static const char *const an_external_collapse_long[] = {"e", "nu", "t", "d"};
static int f_external_collapse_finite(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_external_collapse_finite(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_external_collapse_finite(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_external_collapse_finite_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_external_collapse_finite[] = {{"value", 'd', 0}};
static const char *const un_external_collapse_finite[] = {"value"};
static const char *const an_external_collapse_finite[] = {"e", "nu", "t", "d", "length"};
static int f_external_collapse(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_external_collapse(d[0], d[1], d[2], d[3], d[4], (rm_pressure_collapse_result *)o, e); }
static const rm_field fl_external_collapse[] = {{"pressure", 'd', offsetof(rm_pressure_collapse_result, pressure)}, {"governing", 'i', offsetof(rm_pressure_collapse_result, governing)}};
static const char *const un_external_collapse[] = {"pressure"};
static const char *const an_external_collapse[] = {"e", "nu", "t", "d", "length"};
static int f_external_strain_factor(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_external_strain_factor(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_external_strain_factor(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_external_strain_factor_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_external_strain_factor[] = {{"value", 'd', 0}};
static const char *const un_external_strain_factor[] = {"value"};
static const char *const an_external_strain_factor[] = {"nu", "d", "t", "length"};
static int f_largest_unsupported_length(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_largest_unsupported_length(d[0], d[1], d[2], d[3], d[4], d[5], (rm_pressure_length_limit *)o, e); }
static const rm_field fl_largest_unsupported_length[] = {{"kind", 'i', offsetof(rm_pressure_length_limit, kind)}, {"length", 'd', offsetof(rm_pressure_length_limit, length)}};
static const char *const un_largest_unsupported_length[] = {"length"};
static const char *const an_largest_unsupported_length[] = {"p", "e", "nu", "t", "d", "design_factor"};
static int f_autofrettage_pressure(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_autofrettage_pressure(d[0], d[1], d[2], d[3], k[0], (double *)o, e); }
static int p_autofrettage_pressure(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_autofrettage_pressure_propagate(v, s, c, k[0], (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_autofrettage_pressure[] = {{"value", 'd', 0}};
static const char *const un_autofrettage_pressure[] = {"value"};
static const char *const an_autofrettage_pressure[] = {"r_i", "r_o", "c", "sy", "criterion"};
static int f_autofrettage_residual_stresses(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_autofrettage_residual_stresses(d[0], d[1], d[2], d[3], k[0], d[4], (rm_pressure_autofrettage_residual *)o, e); }
static int p_autofrettage_residual_stresses(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_autofrettage_residual_stresses_propagate(v, s, c, k[0], (rm_pressure_field *)o, g, e); }
static const rm_field fl_autofrettage_residual_stresses[] = {{"radial", 'd', offsetof(rm_pressure_autofrettage_residual, radial)}, {"hoop", 'd', offsetof(rm_pressure_autofrettage_residual, hoop)}, {"bore_reyields", 'i', offsetof(rm_pressure_autofrettage_residual, bore_reyields)}};
static const char *const un_autofrettage_residual_stresses[] = {"radial", "hoop"};
static const char *const an_autofrettage_residual_stresses[] = {"r_i", "r_o", "c", "sy", "criterion", "r"};
static int f_full_yield_pressure(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_full_yield_pressure(d[0], d[1], d[2], k[0], (double *)o, e); }
static int p_full_yield_pressure(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_full_yield_pressure_propagate(v, s, c, k[0], (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_full_yield_pressure[] = {{"value", 'd', 0}};
static const char *const un_full_yield_pressure[] = {"value"};
static const char *const an_full_yield_pressure[] = {"r_i", "r_o", "sy", "criterion"};
static int f_thick_cylinder_thermal_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_thick_cylinder_thermal_stress(d[0], d[1], d[2], d[3], d[4], d[5], d[6], (rm_pressure_thermal_stresses *)o, e); }
static int p_thick_cylinder_thermal_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_thick_cylinder_thermal_stress_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_thick_cylinder_thermal_stress[] = {{"radial", 'd', offsetof(rm_pressure_thermal_stresses, radial)}, {"hoop", 'd', offsetof(rm_pressure_thermal_stresses, hoop)}, {"axial", 'd', offsetof(rm_pressure_thermal_stresses, axial)}};
static const char *const un_thick_cylinder_thermal_stress[] = {"radial", "hoop", "axial"};
static const char *const an_thick_cylinder_thermal_stress[] = {"e", "alpha", "nu", "r_i", "r_o", "dt", "r"};
static int f_pipe_pressure_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_pressure_thickness(d[0], d[1], d[2], (double *)o, e); }
static int p_pipe_pressure_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_pressure_thickness_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_pressure_thickness[] = {{"value", 'd', 0}};
static const char *const un_pipe_pressure_thickness[] = {"value"};
static const char *const an_pipe_pressure_thickness[] = {"p", "d_o", "s"};
static int f_pipe_pressure_thickness_simple(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_pressure_thickness_simple(d[0], d[1], d[2], (double *)o, e); }
static int p_pipe_pressure_thickness_simple(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_pressure_thickness_simple_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_pressure_thickness_simple[] = {{"value", 'd', 0}};
static const char *const un_pipe_pressure_thickness_simple[] = {"value"};
static const char *const an_pipe_pressure_thickness_simple[] = {"p", "d_o", "s"};
static int f_pipe_pressure_from_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_pressure_from_thickness(d[0], d[1], d[2], (double *)o, e); }
static int p_pipe_pressure_from_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_pressure_from_thickness_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_pressure_from_thickness[] = {{"value", 'd', 0}};
static const char *const un_pipe_pressure_from_thickness[] = {"value"};
static const char *const an_pipe_pressure_from_thickness[] = {"t", "d_o", "s"};
static int f_pipe_thickness_with_allowances(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_thickness_with_allowances(d[0], d[1], (double *)o, e); }
static int p_pipe_thickness_with_allowances(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_thickness_with_allowances_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_thickness_with_allowances[] = {{"value", 'd', 0}};
static const char *const un_pipe_thickness_with_allowances[] = {"value"};
static const char *const an_pipe_thickness_with_allowances[] = {"t", "c"};
static int f_pipe_order_thickness(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_order_thickness(d[0], d[1], (double *)o, e); }
static int p_pipe_order_thickness(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_order_thickness_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_order_thickness[] = {{"value", 'd', 0}};
static const char *const un_pipe_order_thickness[] = {"value"};
static const char *const an_pipe_order_thickness[] = {"t_m", "tol"};
static int f_pipe_bending_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_bending_stress(d[0], d[1], d[2], d[3], d[4], (double *)o, e); }
static int p_pipe_bending_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_bending_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_bending_stress[] = {{"value", 'd', 0}};
static const char *const un_pipe_bending_stress[] = {"value"};
static const char *const an_pipe_bending_stress[] = {"m_in", "m_out", "i_in", "i_out", "z"};
static int f_pipe_torsion_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_torsion_stress(d[0], d[1], (double *)o, e); }
static int p_pipe_torsion_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_torsion_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_torsion_stress[] = {{"value", 'd', 0}};
static const char *const un_pipe_torsion_stress[] = {"value"};
static const char *const an_pipe_torsion_stress[] = {"m_t", "z"};
static int f_pipe_displacement_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_displacement_stress(d[0], d[1], d[2], (double *)o, e); }
static int p_pipe_displacement_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_displacement_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_displacement_stress[] = {{"value", 'd', 0}};
static const char *const un_pipe_displacement_stress[] = {"value"};
static const char *const an_pipe_displacement_stress[] = {"s_a", "s_b", "s_t"};
static int f_pipe_sustained_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_sustained_stress(d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7], d[8], d[9], d[10], (double *)o, e); }
static int p_pipe_sustained_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_sustained_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_pipe_sustained_stress[] = {{"value", 'd', 0}};
static const char *const un_pipe_sustained_stress[] = {"value"};
static const char *const an_pipe_sustained_stress[] = {"p", "d", "t", "f_axial", "m_in", "m_out", "m_t", "i_in", "i_out", "area", "z"};
static int f_pipe_sustained_check(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_pipe_sustained_check(d[0], d[1], (rm_pressure_sustained_check *)o, e); }
static int p_pipe_sustained_check(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_pipe_sustained_check_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_pipe_sustained_check[] = {{"ratio", 'd', offsetof(rm_pressure_sustained_check, ratio)}, {"margin", 'd', offsetof(rm_pressure_sustained_check, margin)}};
static const char *const un_pipe_sustained_check[] = {"ratio", "margin"};
static const char *const an_pipe_sustained_check[] = {"s_l", "s_h"};
static int f_saddle_bending_moments(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_saddle_bending_moments(d[0], d[1], d[2], d[3], d[4], (rm_pressure_saddle_moments *)o, e); }
static int p_saddle_bending_moments(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_saddle_bending_moments_propagate(v, s, c, (rm_pressure_field *)o, g, e); }
static const rm_field fl_saddle_bending_moments[] = {{"midspan", 'd', offsetof(rm_pressure_saddle_moments, midspan)}, {"saddle", 'd', offsetof(rm_pressure_saddle_moments, saddle)}};
static const char *const un_saddle_bending_moments[] = {"midspan", "saddle"};
static const char *const an_saddle_bending_moments[] = {"q", "l", "r", "h", "a"};
static int f_saddle_longitudinal_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_saddle_longitudinal_stress(d[0], d[1], d[2], d[3], (double *)o, e); }
static int p_saddle_longitudinal_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_saddle_longitudinal_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_saddle_longitudinal_stress[] = {{"value", 'd', 0}};
static const char *const un_saddle_longitudinal_stress[] = {"value"};
static const char *const an_saddle_longitudinal_stress[] = {"m", "r", "t", "k1"};
static int f_saddle_shear_stress(const double *d, const int *k, void *o, rm_pressure_detail *e) { (void)d; (void)k; return rm_pressure_saddle_shear_stress(d[0], d[1], d[2], (double *)o, e); }
static int p_saddle_shear_stress(const double *v, const double *s, const double *c, const int *k, void *o, double *g, rm_pressure_detail *e) { (void)k; return rm_pressure_saddle_shear_stress_propagate(v, s, c, (rm_pressure_uncertain *)o, g, e); }
static const rm_field fl_saddle_shear_stress[] = {{"value", 'd', 0}};
static const char *const un_saddle_shear_stress[] = {"value"};
static const char *const an_saddle_shear_stress[] = {"v", "r", "t"};

const rm_function rm_functions[] = {
    {"thin_wall_membrane_stresses", 3, 2, 0, 3, fl_thin_wall_membrane_stresses, 3, un_thin_wall_membrane_stresses, an_thin_wall_membrane_stresses, sizeof(rm_pressure_membrane), f_thin_wall_membrane_stresses, p_thin_wall_membrane_stresses},
    {"thin_wall_required_thickness", 4, 1, 1, 1, fl_thin_wall_required_thickness, 1, un_thin_wall_required_thickness, an_thin_wall_required_thickness, sizeof(double), f_thin_wall_required_thickness, p_thin_wall_required_thickness},
    {"lame_radial_stress", 5, 0, 1, 1, fl_lame_radial_stress, 1, un_lame_radial_stress, an_lame_radial_stress, sizeof(double), f_lame_radial_stress, p_lame_radial_stress},
    {"lame_hoop_stress", 5, 0, 1, 1, fl_lame_hoop_stress, 1, un_lame_hoop_stress, an_lame_hoop_stress, sizeof(double), f_lame_hoop_stress, p_lame_hoop_stress},
    {"thick_cylinder_axial_stress", 5, 1, 1, 1, fl_thick_cylinder_axial_stress, 1, un_thick_cylinder_axial_stress, an_thick_cylinder_axial_stress, sizeof(double), f_thick_cylinder_axial_stress, p_thick_cylinder_axial_stress},
    {"lame_radial_displacement", 7, 1, 1, 1, fl_lame_radial_displacement, 1, un_lame_radial_displacement, an_lame_radial_displacement, sizeof(double), f_lame_radial_displacement, p_lame_radial_displacement},
    {"thick_cylinder_bore_check", 6, 1, 0, 6, fl_thick_cylinder_bore_check, 6, un_thick_cylinder_bore_check, an_thick_cylinder_bore_check, sizeof(rm_pressure_bore_check), f_thick_cylinder_bore_check, p_thick_cylinder_bore_check},
    {"thick_sphere_stresses", 5, 0, 0, 2, fl_thick_sphere_stresses, 2, un_thick_sphere_stresses, an_thick_sphere_stresses, sizeof(rm_pressure_thick_sphere), f_thick_sphere_stresses, p_thick_sphere_stresses},
    {"compound_cylinder_interface_pressure", 8, 0, 1, 1, fl_compound_cylinder_interface_pressure, 1, un_compound_cylinder_interface_pressure, an_compound_cylinder_interface_pressure, sizeof(double), f_compound_cylinder_interface_pressure, p_compound_cylinder_interface_pressure},
    {"compound_cylinder_stresses", 11, 0, 0, 2, fl_compound_cylinder_stresses, 2, un_compound_cylinder_stresses, an_compound_cylinder_stresses, sizeof(rm_pressure_compound_stresses), f_compound_cylinder_stresses, p_compound_cylinder_stresses},
    {"cylinder_thickness_hoop", 4, 0, 1, 1, fl_cylinder_thickness_hoop, 1, un_cylinder_thickness_hoop, an_cylinder_thickness_hoop, sizeof(double), f_cylinder_thickness_hoop, p_cylinder_thickness_hoop},
    {"cylinder_pressure_hoop", 4, 0, 1, 1, fl_cylinder_pressure_hoop, 1, un_cylinder_pressure_hoop, an_cylinder_pressure_hoop, sizeof(double), f_cylinder_pressure_hoop, p_cylinder_pressure_hoop},
    {"cylinder_thickness_axial", 4, 0, 1, 1, fl_cylinder_thickness_axial, 1, un_cylinder_thickness_axial, an_cylinder_thickness_axial, sizeof(double), f_cylinder_thickness_axial, p_cylinder_thickness_axial},
    {"cylinder_pressure_axial", 4, 0, 1, 1, fl_cylinder_pressure_axial, 1, un_cylinder_pressure_axial, an_cylinder_pressure_axial, sizeof(double), f_cylinder_pressure_axial, p_cylinder_pressure_axial},
    {"sphere_thickness", 4, 0, 1, 1, fl_sphere_thickness, 1, un_sphere_thickness, an_sphere_thickness, sizeof(double), f_sphere_thickness, p_sphere_thickness},
    {"sphere_pressure", 4, 0, 1, 1, fl_sphere_pressure, 1, un_sphere_pressure, an_sphere_pressure, sizeof(double), f_sphere_pressure, p_sphere_pressure},
    {"ellipsoidal_head_stresses", 4, 0, 0, 3, fl_ellipsoidal_head_stresses, 3, un_ellipsoidal_head_stresses, an_ellipsoidal_head_stresses, sizeof(rm_pressure_head_stresses), f_ellipsoidal_head_stresses, p_ellipsoidal_head_stresses},
    {"ellipsoidal_head_thickness", 5, 0, 1, 1, fl_ellipsoidal_head_thickness, 1, un_ellipsoidal_head_thickness, an_ellipsoidal_head_thickness, sizeof(double), f_ellipsoidal_head_thickness, p_ellipsoidal_head_thickness},
    {"ellipsoidal_head_pressure", 5, 0, 1, 1, fl_ellipsoidal_head_pressure, 1, un_ellipsoidal_head_pressure, an_ellipsoidal_head_pressure, sizeof(double), f_ellipsoidal_head_pressure, p_ellipsoidal_head_pressure},
    {"conical_shell_stresses", 4, 0, 0, 2, fl_conical_shell_stresses, 2, un_conical_shell_stresses, an_conical_shell_stresses, sizeof(rm_pressure_cone_stresses), f_conical_shell_stresses, p_conical_shell_stresses},
    {"conical_shell_thickness", 5, 0, 1, 1, fl_conical_shell_thickness, 1, un_conical_shell_thickness, an_conical_shell_thickness, sizeof(double), f_conical_shell_thickness, p_conical_shell_thickness},
    {"conical_shell_pressure", 5, 0, 1, 1, fl_conical_shell_pressure, 1, un_conical_shell_pressure, an_conical_shell_pressure, sizeof(double), f_conical_shell_pressure, p_conical_shell_pressure},
    {"flat_circular_cover_thickness", 5, 1, 1, 1, fl_flat_circular_cover_thickness, 1, un_flat_circular_cover_thickness, an_flat_circular_cover_thickness, sizeof(double), f_flat_circular_cover_thickness, p_flat_circular_cover_thickness},
    {"flat_circular_cover_pressure", 5, 1, 1, 1, fl_flat_circular_cover_pressure, 1, un_flat_circular_cover_pressure, an_flat_circular_cover_pressure, sizeof(double), f_flat_circular_cover_pressure, p_flat_circular_cover_pressure},
    {"opening_area_balance", 8, 0, 0, 6, fl_opening_area_balance, 6, un_opening_area_balance, an_opening_area_balance, sizeof(rm_pressure_opening_balance), f_opening_area_balance, p_opening_area_balance},
    {"flange_bolt_loads", 6, 0, 0, 4, fl_flange_bolt_loads, 4, un_flange_bolt_loads, an_flange_bolt_loads, sizeof(rm_pressure_bolt_loads), f_flange_bolt_loads, p_flange_bolt_loads},
    {"external_collapse_long", 4, 0, 1, 1, fl_external_collapse_long, 1, un_external_collapse_long, an_external_collapse_long, sizeof(double), f_external_collapse_long, p_external_collapse_long},
    {"external_collapse_finite", 5, 0, 1, 1, fl_external_collapse_finite, 1, un_external_collapse_finite, an_external_collapse_finite, sizeof(double), f_external_collapse_finite, p_external_collapse_finite},
    {"external_collapse", 5, 0, 0, 2, fl_external_collapse, 1, un_external_collapse, an_external_collapse, sizeof(rm_pressure_collapse_result), f_external_collapse, NULL},
    {"external_strain_factor", 4, 0, 1, 1, fl_external_strain_factor, 1, un_external_strain_factor, an_external_strain_factor, sizeof(double), f_external_strain_factor, p_external_strain_factor},
    {"largest_unsupported_length", 6, 0, 0, 2, fl_largest_unsupported_length, 1, un_largest_unsupported_length, an_largest_unsupported_length, sizeof(rm_pressure_length_limit), f_largest_unsupported_length, NULL},
    {"autofrettage_pressure", 4, 1, 1, 1, fl_autofrettage_pressure, 1, un_autofrettage_pressure, an_autofrettage_pressure, sizeof(double), f_autofrettage_pressure, p_autofrettage_pressure},
    {"autofrettage_residual_stresses", 5, 1, 0, 3, fl_autofrettage_residual_stresses, 2, un_autofrettage_residual_stresses, an_autofrettage_residual_stresses, sizeof(rm_pressure_autofrettage_residual), f_autofrettage_residual_stresses, p_autofrettage_residual_stresses},
    {"full_yield_pressure", 3, 1, 1, 1, fl_full_yield_pressure, 1, un_full_yield_pressure, an_full_yield_pressure, sizeof(double), f_full_yield_pressure, p_full_yield_pressure},
    {"thick_cylinder_thermal_stress", 7, 0, 0, 3, fl_thick_cylinder_thermal_stress, 3, un_thick_cylinder_thermal_stress, an_thick_cylinder_thermal_stress, sizeof(rm_pressure_thermal_stresses), f_thick_cylinder_thermal_stress, p_thick_cylinder_thermal_stress},
    {"pipe_pressure_thickness", 3, 0, 1, 1, fl_pipe_pressure_thickness, 1, un_pipe_pressure_thickness, an_pipe_pressure_thickness, sizeof(double), f_pipe_pressure_thickness, p_pipe_pressure_thickness},
    {"pipe_pressure_thickness_simple", 3, 0, 1, 1, fl_pipe_pressure_thickness_simple, 1, un_pipe_pressure_thickness_simple, an_pipe_pressure_thickness_simple, sizeof(double), f_pipe_pressure_thickness_simple, p_pipe_pressure_thickness_simple},
    {"pipe_pressure_from_thickness", 3, 0, 1, 1, fl_pipe_pressure_from_thickness, 1, un_pipe_pressure_from_thickness, an_pipe_pressure_from_thickness, sizeof(double), f_pipe_pressure_from_thickness, p_pipe_pressure_from_thickness},
    {"pipe_thickness_with_allowances", 2, 0, 1, 1, fl_pipe_thickness_with_allowances, 1, un_pipe_thickness_with_allowances, an_pipe_thickness_with_allowances, sizeof(double), f_pipe_thickness_with_allowances, p_pipe_thickness_with_allowances},
    {"pipe_order_thickness", 2, 0, 1, 1, fl_pipe_order_thickness, 1, un_pipe_order_thickness, an_pipe_order_thickness, sizeof(double), f_pipe_order_thickness, p_pipe_order_thickness},
    {"pipe_bending_stress", 5, 0, 1, 1, fl_pipe_bending_stress, 1, un_pipe_bending_stress, an_pipe_bending_stress, sizeof(double), f_pipe_bending_stress, p_pipe_bending_stress},
    {"pipe_torsion_stress", 2, 0, 1, 1, fl_pipe_torsion_stress, 1, un_pipe_torsion_stress, an_pipe_torsion_stress, sizeof(double), f_pipe_torsion_stress, p_pipe_torsion_stress},
    {"pipe_displacement_stress", 3, 0, 1, 1, fl_pipe_displacement_stress, 1, un_pipe_displacement_stress, an_pipe_displacement_stress, sizeof(double), f_pipe_displacement_stress, p_pipe_displacement_stress},
    {"pipe_sustained_stress", 11, 0, 1, 1, fl_pipe_sustained_stress, 1, un_pipe_sustained_stress, an_pipe_sustained_stress, sizeof(double), f_pipe_sustained_stress, p_pipe_sustained_stress},
    {"pipe_sustained_check", 2, 0, 0, 2, fl_pipe_sustained_check, 2, un_pipe_sustained_check, an_pipe_sustained_check, sizeof(rm_pressure_sustained_check), f_pipe_sustained_check, p_pipe_sustained_check},
    {"saddle_bending_moments", 5, 0, 0, 2, fl_saddle_bending_moments, 2, un_saddle_bending_moments, an_saddle_bending_moments, sizeof(rm_pressure_saddle_moments), f_saddle_bending_moments, p_saddle_bending_moments},
    {"saddle_longitudinal_stress", 4, 0, 1, 1, fl_saddle_longitudinal_stress, 1, un_saddle_longitudinal_stress, an_saddle_longitudinal_stress, sizeof(double), f_saddle_longitudinal_stress, p_saddle_longitudinal_stress},
    {"saddle_shear_stress", 3, 0, 1, 1, fl_saddle_shear_stress, 1, un_saddle_shear_stress, an_saddle_shear_stress, sizeof(double), f_saddle_shear_stress, p_saddle_shear_stress},
};
const int rm_function_count = 48;
