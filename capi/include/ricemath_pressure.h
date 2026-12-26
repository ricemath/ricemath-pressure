/* ricemath_pressure.h: written by tools/gen_capi.py from capi/src/lib.rs, capi/src/calls.rs, capi/src/calls_other.rs, capi/src/calls_u.rs and capi/src/calls_batch.rs. Do not edit. */
#ifndef RICEMATH_PRESSURE_H
#define RICEMATH_PRESSURE_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Success. */
#define RM_PRESSURE_OK 0

/* `Error::OutOfRange`. */
#define RM_PRESSURE_ERR_OUT_OF_RANGE 1

/* `Error::NotFinite`. */
#define RM_PRESSURE_ERR_NOT_FINITE 2

/* `Error::BadSetting`. */
#define RM_PRESSURE_ERR_BAD_SETTING 3

/* `UncertainError::BadStdDev`. */
#define RM_PRESSURE_ERR_BAD_STD_DEV 10

/* `UncertainError::BadCorrelation`. */
#define RM_PRESSURE_ERR_BAD_CORRELATION 11

/* `UncertainError::Unavailable`. */
#define RM_PRESSURE_ERR_UNAVAILABLE 12

/* A batch slice has not the length of the result (cannot happen with one length `n`). */
#define RM_PRESSURE_ERR_LENGTH_MISMATCH 13

/* `ConfigErrorKind::UnknownKey`. */
#define RM_PRESSURE_CFG_UNKNOWN_KEY 20

/* `ConfigErrorKind::UnknownSet`. */
#define RM_PRESSURE_CFG_UNKNOWN_SET 21

/* `ConfigErrorKind::BadNumber`. */
#define RM_PRESSURE_CFG_BAD_NUMBER 22

/* `ConfigErrorKind::OutOfRange`. */
#define RM_PRESSURE_CFG_OUT_OF_RANGE 23

/* `ConfigErrorKind::NegativeStdDev`. */
#define RM_PRESSURE_CFG_NEGATIVE_STD_DEV 24

/* `ConfigErrorKind::BadSyntax` (also a text that is not UTF-8). */
#define RM_PRESSURE_CFG_BAD_SYNTAX 25

/* `ConfigErrorKind::TooDeep`. */
#define RM_PRESSURE_CFG_TOO_DEEP 26

/* `ConfigErrorKind::DuplicateKey`. */
#define RM_PRESSURE_CFG_DUPLICATE_KEY 27

/* `ConfigErrorKind::DuplicateSection`. */
#define RM_PRESSURE_CFG_DUPLICATE_SECTION 28

/* `ConfigErrorKind::NotSupported`. */
#define RM_PRESSURE_CFG_NOT_SUPPORTED 29

/* A required pointer is NULL. */
#define RM_PRESSURE_ERR_NULL_POINTER 100

/* An internal error (a panic, or a settings block that is not aligned). */
#define RM_PRESSURE_ERR_INTERNAL 101

/* The caller buffer is too small; `needed` holds the size. */
#define RM_PRESSURE_ERR_BUFFER_TOO_SMALL 102

/* Info field: the key. */
#define RM_PRESSURE_INFO_KEY 0

/* Info field: the unit. */
#define RM_PRESSURE_INFO_UNIT 1

/* Info field: the citation. */
#define RM_PRESSURE_INFO_CITATION 2

/* Info field: the locator. */
#define RM_PRESSURE_INFO_LOCATOR 3

/* Info field: the text. */
#define RM_PRESSURE_INFO_TEXT 4

/* Warning kind: no warning. */
#define RM_PRESSURE_WARN_NONE 0

/* Warning kind: the value is near a limit. */
#define RM_PRESSURE_WARN_NEAR_LIMIT 1

/* Warning kind: an input is outside the calibration. */
#define RM_PRESSURE_WARN_OUTSIDE_CALIBRATION 2

/* Details of an error: the status again, the argument name, the reason, and the place in a config text. */
typedef struct rm_pressure_detail {
    int32_t kind;
    char argument[48];
    char reason[64];
    uint32_t line;
    uint32_t start;
    uint32_t end;
} rm_pressure_detail;

/* A measured number. */
typedef struct rm_pressure_measured {
    double value;
    double std_dev;
} rm_pressure_measured;

/* An uncertain result. */
typedef struct rm_pressure_uncertain {
    double value;
    double std_dev;
    int32_t warning_kind;
    char warning_input[48];
} rm_pressure_uncertain;

/* The budget of an estimate. */
typedef struct rm_pressure_budget {
    double value;
    double from_inputs;
    double from_settings;
    double scatter;
    double total;
    int32_t warning_kind;
    char warning_input[48];
} rm_pressure_budget;

/* The size in bytes of the settings block that the caller gives. */
int32_t rm_pressure_settings_size(size_t *out);

/* The alignment in bytes of the settings block. */
int32_t rm_pressure_settings_align(size_t *out);

/* Writes the default settings (`Settings::DEFAULT`) into the block. */
int32_t rm_pressure_settings_default(void *settings, size_t size, rm_pressure_detail *detail);

/* Reads a number by key. */
int32_t rm_pressure_settings_get(const void *settings, const char *key, size_t key_len, rm_pressure_measured *result, rm_pressure_detail *detail);

/* Sets a number and its standard deviation by key. For a key `name_sd` the `value` is the standard deviation. */
int32_t rm_pressure_settings_set(void *settings, const char *key, size_t key_len, double value, double std_dev, rm_pressure_detail *detail);

/* Sets a number by key to the fraction `num/den` (standard deviation 0). */
int32_t rm_pressure_settings_set_fraction(void *settings, const char *key, size_t key_len, int64_t num, int64_t den, rm_pressure_detail *detail);

/* Selects a named set for a set field. */
int32_t rm_pressure_settings_set_named(void *settings, const char *key, size_t key_len, const char *set_key, size_t set_key_len, rm_pressure_detail *detail);

/* Applies the text of a `.yml` file. `applied` gets the number of lines applied. */
int32_t rm_pressure_settings_apply_yaml(void *settings, const char *text, size_t text_len, size_t *applied, rm_pressure_detail *detail);

/* Applies the text of a `.env` file. `applied` gets the number of lines applied. */
int32_t rm_pressure_settings_apply_env_text(void *settings, const char *text, size_t text_len, size_t *applied, rm_pressure_detail *detail);

/* Applies one environment variable. `applied` gets 1, or 0 when the name is not for this library. */
int32_t rm_pressure_settings_apply_env_var(void *settings, const char *name, size_t name_len, const char *value, size_t value_len, int32_t *applied, rm_pressure_detail *detail);

/*
 * Writes the settings as config text (NUL-terminated) into the caller buffer. `needed` gets the
 * size with the NUL byte. `buf` may be NULL when `cap` is 0, to ask for the size.
 */
int32_t rm_pressure_settings_yaml(const void *settings, char *buf, size_t cap, size_t *needed, rm_pressure_detail *detail);

/* The fingerprint (FNV-1a, 64 bit, of the config text) of the settings. */
int32_t rm_pressure_settings_fingerprint(const void *settings, uint64_t *result, rm_pressure_detail *detail);

/* Checks that each value is finite and in its range. */
int32_t rm_pressure_settings_validate(const void *settings, rm_pressure_detail *detail);

/* The number of entries for `rm_pressure_settings_info`. */
int32_t rm_pressure_settings_info_count(size_t *out);

/* Gives one field (`RM_PRESSURE_INFO_*`) of one entry of the table of settings as text, like `rm_pressure_settings_yaml`. */
int32_t rm_pressure_settings_info(size_t index, int32_t field, char *buf, size_t cap, size_t *needed, rm_pressure_detail *detail);

/* Shape: a long circular cylinder. */
#define RM_PRESSURE_SHAPE_CYLINDER 0

/* Shape: a sphere. */
#define RM_PRESSURE_SHAPE_SPHERE 1

/* End condition: open ends. */
#define RM_PRESSURE_ENDS_OPEN 0

/* End condition: closed ends. */
#define RM_PRESSURE_ENDS_CLOSED 1

/* End condition: plane strain. */
#define RM_PRESSURE_ENDS_PLANE_STRAIN 2

/* Cover edge: clamped. */
#define RM_PRESSURE_COVER_EDGE_CLAMPED 0

/* Cover edge: free to turn. */
#define RM_PRESSURE_COVER_EDGE_FREE_TURNING 1

/* Stresses of a thin wall in Pa. */
typedef struct rm_pressure_membrane {
    double hoop;
    double axial;
    double radial;
} rm_pressure_membrane;

/* Stresses of a thick sphere in Pa. */
typedef struct rm_pressure_thick_sphere {
    double radial;
    double hoop;
} rm_pressure_thick_sphere;

/* Stresses at the bore in Pa, and the safety factor (no unit). */
typedef struct rm_pressure_bore_check {
    double radial;
    double hoop;
    double axial;
    double von_mises;
    double tresca;
    double safety_factor;
} rm_pressure_bore_check;

/* Stresses of a compound cylinder in Pa. */
typedef struct rm_pressure_compound_stresses {
    double radial;
    double hoop;
} rm_pressure_compound_stresses;

/* Stresses of an ellipsoidal head in Pa. */
typedef struct rm_pressure_head_stresses {
    double crown;
    double equator_meridian;
    double equator_hoop;
} rm_pressure_head_stresses;

/* Stresses of a cone in Pa. */
typedef struct rm_pressure_cone_stresses {
    double hoop;
    double meridian;
} rm_pressure_cone_stresses;

/* Areas of an opening in m^2. */
typedef struct rm_pressure_opening_balance {
    double removed;
    double shell;
    double nozzle;
    double extra;
    double spare;
    double difference;
} rm_pressure_opening_balance;

/* Loads in N and the bolt area in m^2. */
typedef struct rm_pressure_bolt_loads {
    double operating;
    double seating;
    double governing;
    double bolt_area;
} rm_pressure_bolt_loads;

/* Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m. */
int32_t rm_pressure_thin_wall_membrane_stresses(double p, double r, double t, int32_t shape, int32_t ends, rm_pressure_membrane *out, rm_pressure_detail *detail);

/* Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa. */
int32_t rm_pressure_thin_wall_required_thickness(double p, double r, double sigma_allow, double joint_efficiency, int32_t shape, double *out, rm_pressure_detail *detail);

/* Lame radial stress in Pa at radius `r` in m. */
int32_t rm_pressure_lame_radial_stress(double p_i, double p_o, double r_i, double r_o, double r, double *out, rm_pressure_detail *detail);

/* Lame hoop stress in Pa at radius `r` in m. */
int32_t rm_pressure_lame_hoop_stress(double p_i, double p_o, double r_i, double r_o, double r, double *out, rm_pressure_detail *detail);

/* Axial stress of a thick cylinder in Pa. */
int32_t rm_pressure_thick_cylinder_axial_stress(double p_i, double p_o, double r_i, double r_o, double nu, int32_t ends, double *out, rm_pressure_detail *detail);

/* Radial movement in m at radius `r`; `e_modulus` in Pa. */
int32_t rm_pressure_lame_radial_displacement(double p_i, double p_o, double r_i, double r_o, double r, double e_modulus, double nu, int32_t ends, double *out, rm_pressure_detail *detail);

/* Stresses at the bore of a thick cylinder; `sy` in Pa. */
int32_t rm_pressure_thick_cylinder_bore_check(double p_i, double p_o, double r_i, double r_o, double nu, double sy, int32_t ends, rm_pressure_bore_check *out, rm_pressure_detail *detail);

/* Stresses of a thick sphere at radius `r` in m. */
int32_t rm_pressure_thick_sphere_stresses(double p_i, double p_o, double r_i, double r_o, double r, rm_pressure_thick_sphere *out, rm_pressure_detail *detail);

/* Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m. */
int32_t rm_pressure_compound_cylinder_interface_pressure(double delta, double r_i, double r_c, double r_o, double e_inner, double nu_inner, double e_outer, double nu_outer, double *out, rm_pressure_detail *detail);

/* Stresses of a compound cylinder at radius `r` in m. */
int32_t rm_pressure_compound_cylinder_stresses(double delta, double p_i, double p_o, double r_i, double r_c, double r_o, double e_inner, double nu_inner, double e_outer, double nu_outer, double r, rm_pressure_compound_stresses *out, rm_pressure_detail *detail);

/* Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`. */
int32_t rm_pressure_cylinder_thickness_hoop(double p, double r, double s, double e, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit. */
int32_t rm_pressure_cylinder_pressure_hoop(double t, double r, double s, double e, double *out, rm_pressure_detail *detail);

/* Wall thickness in m of a closed-end cylinder for the axial stress limit. */
int32_t rm_pressure_cylinder_thickness_axial(double p, double r, double s, double e, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit. */
int32_t rm_pressure_cylinder_pressure_axial(double t, double r, double s, double e, double *out, rm_pressure_detail *detail);

/* Wall thickness in m of a sphere. */
int32_t rm_pressure_sphere_thickness(double p, double r, double s, double e, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of a sphere wall `t` in m. */
int32_t rm_pressure_sphere_pressure(double t, double r, double s, double e, double *out, rm_pressure_detail *detail);

/* Membrane stresses of an ellipsoidal head; `a` and `b` in m. */
int32_t rm_pressure_ellipsoidal_head_stresses(double p, double a, double b, double t, rm_pressure_head_stresses *out, rm_pressure_detail *detail);

/* Thickness in m of an ellipsoidal head. */
int32_t rm_pressure_ellipsoidal_head_thickness(double p, double a, double b, double s, double e, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of an ellipsoidal head of wall `t` in m. */
int32_t rm_pressure_ellipsoidal_head_pressure(double t, double a, double b, double s, double e, double *out, rm_pressure_detail *detail);

/* Stresses of a cone; `alpha` in rad. */
int32_t rm_pressure_conical_shell_stresses(double p, double r, double t, double alpha, rm_pressure_cone_stresses *out, rm_pressure_detail *detail);

/* Thickness in m of a cone; `alpha` in rad. */
int32_t rm_pressure_conical_shell_thickness(double p, double r, double s, double e, double alpha, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of a cone of wall `t` in m; `alpha` in rad. */
int32_t rm_pressure_conical_shell_pressure(double t, double r, double s, double e, double alpha, double *out, rm_pressure_detail *detail);

/* Thickness in m of a flat circular cover. */
int32_t rm_pressure_flat_circular_cover_thickness(double p, double a, double s, double e, double nu, int32_t edge, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of a flat circular cover of wall `t` in m. */
int32_t rm_pressure_flat_circular_cover_pressure(double t, double a, double s, double e, double nu, int32_t edge, double *out, rm_pressure_detail *detail);

/* Area balance of an opening in m^2. */
int32_t rm_pressure_opening_area_balance(double d, double t_r, double t, double width, double t_n, double t_rn, double height, double extra, rm_pressure_opening_balance *out, rm_pressure_detail *detail);

/* Flange bolt loads in N and the bolt area in m^2. */
int32_t rm_pressure_flange_bolt_loads(double g, double b, double p, double gasket_stress_operation, double gasket_stress_seating, double bolt_stress, rm_pressure_bolt_loads *out, rm_pressure_detail *detail);

/* Collapse formula: the long-tube formula governs. */
#define RM_PRESSURE_COLLAPSE_LONG_TUBE 0

/* Collapse formula: the finite-length formula governs. */
#define RM_PRESSURE_COLLAPSE_FINITE_LENGTH 1

/* Yield criterion: Tresca. */
#define RM_PRESSURE_CRITERION_TRESCA 0

/* Yield criterion: von Mises for a wall that does not get longer. */
#define RM_PRESSURE_CRITERION_VON_MISES_CLOSED_ENDS 1

/* Length limit: any length is allowed. */
#define RM_PRESSURE_LENGTH_ANY 0

/* Length limit: the `length` field holds the longest unsupported length. */
#define RM_PRESSURE_LENGTH_LIMITED 1

/* Collapse pressure in Pa and the governing formula (`RM_PRESSURE_COLLAPSE_*`). */
typedef struct rm_pressure_collapse_result {
    double pressure;
    int32_t governing;
} rm_pressure_collapse_result;

/* Answer of the length limit: a `RM_PRESSURE_LENGTH_*` kind and the length in m (0 for any length). */
typedef struct rm_pressure_length_limit {
    int32_t kind;
    double length;
} rm_pressure_length_limit;

/* Residual stresses in Pa after autofrettage, and 1 when the bore yields again on unloading. */
typedef struct rm_pressure_autofrettage_residual {
    double radial;
    double hoop;
    int32_t bore_reyields;
} rm_pressure_autofrettage_residual;

/* Thermal stresses of a thick cylinder in Pa. */
typedef struct rm_pressure_thermal_stresses {
    double radial;
    double hoop;
    double axial;
} rm_pressure_thermal_stresses;

/* Ratio of the sustained stress to the permitted stress (no unit) and the margin in Pa. */
typedef struct rm_pressure_sustained_check {
    double ratio;
    double margin;
} rm_pressure_sustained_check;

/* Bending moments in N m at midspan and at the saddle. */
typedef struct rm_pressure_saddle_moments {
    double midspan;
    double saddle;
} rm_pressure_saddle_moments;

/* Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m. */
int32_t rm_pressure_external_collapse_long(double e, double nu, double t, double d, double *out, rm_pressure_detail *detail);

/* Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m. */
int32_t rm_pressure_external_collapse_finite(double e, double nu, double t, double d, double length, double *out, rm_pressure_detail *detail);

/* The larger of the two collapse pressures in Pa, and the formula that governs. */
int32_t rm_pressure_external_collapse(double e, double nu, double t, double d, double length, rm_pressure_collapse_result *out, rm_pressure_detail *detail);

/* Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m. */
int32_t rm_pressure_external_strain_factor(double nu, double d, double t, double length, double *out, rm_pressure_detail *detail);

/* Longest unsupported length in m for the external pressure `p` in Pa and a design factor. */
int32_t rm_pressure_largest_unsupported_length(double p, double e, double nu, double t, double d, double design_factor, rm_pressure_length_limit *out, rm_pressure_detail *detail);

/* Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa. */
int32_t rm_pressure_autofrettage_pressure(double r_i, double r_o, double c, double sy, int32_t criterion, double *out, rm_pressure_detail *detail);

/* Residual stresses in Pa at radius `r` in m after autofrettage. */
int32_t rm_pressure_autofrettage_residual_stresses(double r_i, double r_o, double c, double sy, int32_t criterion, double r, rm_pressure_autofrettage_residual *out, rm_pressure_detail *detail);

/* Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa. */
int32_t rm_pressure_full_yield_pressure(double r_i, double r_o, double sy, int32_t criterion, double *out, rm_pressure_detail *detail);

/* Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m. */
int32_t rm_pressure_thick_cylinder_thermal_stress(double e, double alpha, double nu, double r_i, double r_o, double dt, double r, rm_pressure_thermal_stresses *out, rm_pressure_detail *detail);

/* Pipe wall in m for `p` and `s` in Pa and `d_o` in m. */
int32_t rm_pressure_pipe_pressure_thickness(double p, double d_o, double s, double *out, rm_pressure_detail *detail);

/* Pipe wall in m, `p d_o / (2 s)`. */
int32_t rm_pressure_pipe_pressure_thickness_simple(double p, double d_o, double s, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of a pipe wall `t` in m. */
int32_t rm_pressure_pipe_pressure_from_thickness(double t, double d_o, double s, double *out, rm_pressure_detail *detail);

/* Wall plus allowances in m. */
int32_t rm_pressure_pipe_thickness_with_allowances(double t, double c, double *out, rm_pressure_detail *detail);

/* Thickness in m to order for a mill tolerance `tol` (a fraction). */
int32_t rm_pressure_pipe_order_thickness(double t_m, double tol, double *out, rm_pressure_detail *detail);

/* Bending stress in Pa from moments in N m and section modulus `z` in m^3. */
int32_t rm_pressure_pipe_bending_stress(double m_in, double m_out, double i_in, double i_out, double z, double *out, rm_pressure_detail *detail);

/* Torsion stress in Pa: `m_t` in N m, `z` in m^3. */
int32_t rm_pressure_pipe_torsion_stress(double m_t, double z, double *out, rm_pressure_detail *detail);

/* Displacement stress range in Pa. */
int32_t rm_pressure_pipe_displacement_stress(double s_a, double s_b, double s_t, double *out, rm_pressure_detail *detail);

/* Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3. */
int32_t rm_pressure_pipe_sustained_stress(double p, double d, double t, double f_axial, double m_in, double m_out, double m_t, double i_in, double i_out, double area, double z, double *out, rm_pressure_detail *detail);

/* Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa). */
int32_t rm_pressure_pipe_sustained_check(double s_l, double s_h, rm_pressure_sustained_check *out, rm_pressure_detail *detail);

/* Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m. */
int32_t rm_pressure_saddle_bending_moments(double q, double l, double r, double h, double a, rm_pressure_saddle_moments *out, rm_pressure_detail *detail);

/* Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit. */
int32_t rm_pressure_saddle_longitudinal_stress(double m, double r, double t, double k1, double *out, rm_pressure_detail *detail);

/* Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m. */
int32_t rm_pressure_saddle_shear_stress(double v, double r, double t, double *out, rm_pressure_detail *detail);

/* One output of a call with several outputs. */
typedef struct rm_pressure_field {
    int32_t status;
    double value;
    double std_dev;
    int32_t warning_kind;
    char warning_input[48];
} rm_pressure_field;

/* `lame_radial_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_lame_radial_stress_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `lame_radial_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_lame_radial_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `lame_hoop_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_lame_hoop_stress_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `lame_hoop_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_lame_hoop_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `thick_cylinder_axial_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_thick_cylinder_axial_stress_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured nu, int32_t ends, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `thick_cylinder_axial_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_thick_cylinder_axial_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, int32_t ends, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `lame_radial_displacement` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_lame_radial_displacement_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_measured e_modulus, rm_pressure_measured nu, int32_t ends, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `lame_radial_displacement` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_lame_radial_displacement_propagate(const double *values, const double *std_devs, const double *correlation /* 7 x 7 row by row, or NULL */, int32_t ends, rm_pressure_uncertain *out, double *gradient /* 7 values */, rm_pressure_detail *detail);

/* `thin_wall_required_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_thin_wall_required_thickness_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured sigma_allow, rm_pressure_measured joint_efficiency, int32_t shape, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `thin_wall_required_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_thin_wall_required_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, int32_t shape, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `compound_cylinder_interface_pressure` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_compound_cylinder_interface_pressure_u(rm_pressure_measured delta, rm_pressure_measured r_i, rm_pressure_measured r_c, rm_pressure_measured r_o, rm_pressure_measured e_inner, rm_pressure_measured nu_inner, rm_pressure_measured e_outer, rm_pressure_measured nu_outer, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `compound_cylinder_interface_pressure` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_compound_cylinder_interface_pressure_propagate(const double *values, const double *std_devs, const double *correlation /* 8 x 8 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 8 values */, rm_pressure_detail *detail);

/* `thin_wall_membrane_stresses` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_thin_wall_membrane_stresses_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured t, int32_t shape, int32_t ends, rm_pressure_field *outputs /* 3 fields: hoop, axial, radial */, rm_pressure_detail *detail);

/* `thin_wall_membrane_stresses` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_thin_wall_membrane_stresses_propagate(const double *values, const double *std_devs, const double *correlation /* 3 x 3 row by row, or NULL */, int32_t shape, int32_t ends, rm_pressure_field *outputs /* 3 fields: hoop, axial, radial */, double *gradient /* 3 rows of 3 values */, rm_pressure_detail *detail);

/* `thick_sphere_stresses` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_thick_sphere_stresses_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_field *outputs /* 2 fields: radial, hoop */, rm_pressure_detail *detail);

/* `thick_sphere_stresses` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_thick_sphere_stresses_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_field *outputs /* 2 fields: radial, hoop */, double *gradient /* 2 rows of 5 values */, rm_pressure_detail *detail);

/* `thick_cylinder_bore_check` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_thick_cylinder_bore_check_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured nu, rm_pressure_measured sy, int32_t ends, rm_pressure_field *outputs /* 6 fields: radial, hoop, axial, von_mises, tresca, safety_factor */, rm_pressure_detail *detail);

/* `thick_cylinder_bore_check` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_thick_cylinder_bore_check_propagate(const double *values, const double *std_devs, const double *correlation /* 6 x 6 row by row, or NULL */, int32_t ends, rm_pressure_field *outputs /* 6 fields: radial, hoop, axial, von_mises, tresca, safety_factor */, double *gradient /* 6 rows of 6 values */, rm_pressure_detail *detail);

/* `compound_cylinder_stresses` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_compound_cylinder_stresses_u(rm_pressure_measured delta, rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_c, rm_pressure_measured r_o, rm_pressure_measured e_inner, rm_pressure_measured nu_inner, rm_pressure_measured e_outer, rm_pressure_measured nu_outer, rm_pressure_measured r, rm_pressure_field *outputs /* 2 fields: radial, hoop */, rm_pressure_detail *detail);

/* `compound_cylinder_stresses` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_compound_cylinder_stresses_propagate(const double *values, const double *std_devs, const double *correlation /* 11 x 11 row by row, or NULL */, rm_pressure_field *outputs /* 2 fields: radial, hoop */, double *gradient /* 2 rows of 11 values */, rm_pressure_detail *detail);

/* `cylinder_thickness_hoop` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_cylinder_thickness_hoop_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `cylinder_thickness_hoop` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_cylinder_thickness_hoop_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `cylinder_thickness_axial` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_cylinder_thickness_axial_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `cylinder_thickness_axial` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_cylinder_thickness_axial_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `sphere_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_sphere_thickness_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `sphere_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_sphere_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `cylinder_pressure_hoop` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_cylinder_pressure_hoop_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `cylinder_pressure_hoop` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_cylinder_pressure_hoop_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `cylinder_pressure_axial` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_cylinder_pressure_axial_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `cylinder_pressure_axial` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_cylinder_pressure_axial_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `sphere_pressure` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_sphere_pressure_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `sphere_pressure` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_sphere_pressure_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `ellipsoidal_head_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_ellipsoidal_head_thickness_u(rm_pressure_measured p, rm_pressure_measured a, rm_pressure_measured b, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `ellipsoidal_head_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_ellipsoidal_head_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `ellipsoidal_head_pressure` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_ellipsoidal_head_pressure_u(rm_pressure_measured t, rm_pressure_measured a, rm_pressure_measured b, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `ellipsoidal_head_pressure` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_ellipsoidal_head_pressure_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `conical_shell_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_conical_shell_thickness_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured alpha, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `conical_shell_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_conical_shell_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `conical_shell_pressure` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_conical_shell_pressure_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured alpha, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `conical_shell_pressure` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_conical_shell_pressure_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `flat_circular_cover_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_flat_circular_cover_thickness_u(rm_pressure_measured p, rm_pressure_measured a, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured nu, int32_t edge, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `flat_circular_cover_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_flat_circular_cover_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, int32_t edge, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `flat_circular_cover_pressure` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_flat_circular_cover_pressure_u(rm_pressure_measured t, rm_pressure_measured a, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured nu, int32_t edge, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `flat_circular_cover_pressure` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_flat_circular_cover_pressure_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, int32_t edge, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `ellipsoidal_head_stresses` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_ellipsoidal_head_stresses_u(rm_pressure_measured p, rm_pressure_measured a, rm_pressure_measured b, rm_pressure_measured t, rm_pressure_field *outputs /* 3 fields: crown, equator_meridian, equator_hoop */, rm_pressure_detail *detail);

/* `ellipsoidal_head_stresses` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_ellipsoidal_head_stresses_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_field *outputs /* 3 fields: crown, equator_meridian, equator_hoop */, double *gradient /* 3 rows of 4 values */, rm_pressure_detail *detail);

/* `conical_shell_stresses` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_conical_shell_stresses_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured t, rm_pressure_measured alpha, rm_pressure_field *outputs /* 2 fields: hoop, meridian */, rm_pressure_detail *detail);

/* `conical_shell_stresses` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_conical_shell_stresses_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_field *outputs /* 2 fields: hoop, meridian */, double *gradient /* 2 rows of 4 values */, rm_pressure_detail *detail);

/* `opening_area_balance` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_opening_area_balance_u(rm_pressure_measured d, rm_pressure_measured t_r, rm_pressure_measured t, rm_pressure_measured width, rm_pressure_measured t_n, rm_pressure_measured t_rn, rm_pressure_measured height, rm_pressure_measured extra, rm_pressure_field *outputs /* 6 fields: removed, shell, nozzle, extra, spare, difference */, rm_pressure_detail *detail);

/* `opening_area_balance` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_opening_area_balance_propagate(const double *values, const double *std_devs, const double *correlation /* 8 x 8 row by row, or NULL */, rm_pressure_field *outputs /* 6 fields: removed, shell, nozzle, extra, spare, difference */, double *gradient /* 6 rows of 8 values */, rm_pressure_detail *detail);

/* `flange_bolt_loads` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_flange_bolt_loads_u(rm_pressure_measured g, rm_pressure_measured b, rm_pressure_measured p, rm_pressure_measured gasket_stress_operation, rm_pressure_measured gasket_stress_seating, rm_pressure_measured bolt_stress, rm_pressure_field *outputs /* 4 fields: operating, seating, governing, bolt_area */, rm_pressure_detail *detail);

/* `flange_bolt_loads` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_flange_bolt_loads_propagate(const double *values, const double *std_devs, const double *correlation /* 6 x 6 row by row, or NULL */, rm_pressure_field *outputs /* 4 fields: operating, seating, governing, bolt_area */, double *gradient /* 4 rows of 6 values */, rm_pressure_detail *detail);

/* `external_collapse_long` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_external_collapse_long_u(rm_pressure_measured e, rm_pressure_measured nu, rm_pressure_measured t, rm_pressure_measured d, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `external_collapse_long` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_external_collapse_long_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `external_collapse_finite` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_external_collapse_finite_u(rm_pressure_measured e, rm_pressure_measured nu, rm_pressure_measured t, rm_pressure_measured d, rm_pressure_measured length, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `external_collapse_finite` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_external_collapse_finite_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `external_strain_factor` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_external_strain_factor_u(rm_pressure_measured nu, rm_pressure_measured d, rm_pressure_measured t, rm_pressure_measured length, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `external_strain_factor` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_external_strain_factor_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `autofrettage_pressure` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_autofrettage_pressure_u(rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured c, rm_pressure_measured sy, int32_t criterion, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `autofrettage_pressure` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_autofrettage_pressure_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, int32_t criterion, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `full_yield_pressure` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_full_yield_pressure_u(rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured sy, int32_t criterion, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `full_yield_pressure` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_full_yield_pressure_propagate(const double *values, const double *std_devs, const double *correlation /* 3 x 3 row by row, or NULL */, int32_t criterion, rm_pressure_uncertain *out, double *gradient /* 3 values */, rm_pressure_detail *detail);

/* `autofrettage_residual_stresses` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_autofrettage_residual_stresses_u(rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured c, rm_pressure_measured sy, int32_t criterion, rm_pressure_measured r, rm_pressure_field *outputs /* 2 fields: radial, hoop */, rm_pressure_detail *detail);

/* `autofrettage_residual_stresses` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_autofrettage_residual_stresses_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, int32_t criterion, rm_pressure_field *outputs /* 2 fields: radial, hoop */, double *gradient /* 2 rows of 5 values */, rm_pressure_detail *detail);

/* `thick_cylinder_thermal_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_thick_cylinder_thermal_stress_u(rm_pressure_measured e, rm_pressure_measured alpha, rm_pressure_measured nu, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured dt, rm_pressure_measured r, rm_pressure_field *outputs /* 3 fields: radial, hoop, axial */, rm_pressure_detail *detail);

/* `thick_cylinder_thermal_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_thick_cylinder_thermal_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 7 x 7 row by row, or NULL */, rm_pressure_field *outputs /* 3 fields: radial, hoop, axial */, double *gradient /* 3 rows of 7 values */, rm_pressure_detail *detail);

/* `pipe_pressure_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_pressure_thickness_u(rm_pressure_measured p, rm_pressure_measured d_o, rm_pressure_measured s, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_pressure_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_pressure_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 3 x 3 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 3 values */, rm_pressure_detail *detail);

/* `pipe_pressure_thickness_simple` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_pressure_thickness_simple_u(rm_pressure_measured p, rm_pressure_measured d_o, rm_pressure_measured s, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_pressure_thickness_simple` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_pressure_thickness_simple_propagate(const double *values, const double *std_devs, const double *correlation /* 3 x 3 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 3 values */, rm_pressure_detail *detail);

/* `pipe_pressure_from_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_pressure_from_thickness_u(rm_pressure_measured t, rm_pressure_measured d_o, rm_pressure_measured s, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_pressure_from_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_pressure_from_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 3 x 3 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 3 values */, rm_pressure_detail *detail);

/* `pipe_thickness_with_allowances` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_thickness_with_allowances_u(rm_pressure_measured t, rm_pressure_measured c, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_thickness_with_allowances` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_thickness_with_allowances_propagate(const double *values, const double *std_devs, const double *correlation /* 2 x 2 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 2 values */, rm_pressure_detail *detail);

/* `pipe_order_thickness` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_order_thickness_u(rm_pressure_measured t_m, rm_pressure_measured tol, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_order_thickness` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_order_thickness_propagate(const double *values, const double *std_devs, const double *correlation /* 2 x 2 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 2 values */, rm_pressure_detail *detail);

/* `pipe_bending_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_bending_stress_u(rm_pressure_measured m_in, rm_pressure_measured m_out, rm_pressure_measured i_in, rm_pressure_measured i_out, rm_pressure_measured z, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_bending_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_bending_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 5 values */, rm_pressure_detail *detail);

/* `pipe_torsion_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_torsion_stress_u(rm_pressure_measured m_t, rm_pressure_measured z, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_torsion_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_torsion_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 2 x 2 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 2 values */, rm_pressure_detail *detail);

/* `pipe_displacement_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_displacement_stress_u(rm_pressure_measured s_a, rm_pressure_measured s_b, rm_pressure_measured s_t, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_displacement_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_displacement_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 3 x 3 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 3 values */, rm_pressure_detail *detail);

/* `pipe_sustained_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_sustained_stress_u(rm_pressure_measured p, rm_pressure_measured d, rm_pressure_measured t, rm_pressure_measured f_axial, rm_pressure_measured m_in, rm_pressure_measured m_out, rm_pressure_measured m_t, rm_pressure_measured i_in, rm_pressure_measured i_out, rm_pressure_measured area, rm_pressure_measured z, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `pipe_sustained_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_sustained_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 11 x 11 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 11 values */, rm_pressure_detail *detail);

/* `saddle_longitudinal_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_saddle_longitudinal_stress_u(rm_pressure_measured m, rm_pressure_measured r, rm_pressure_measured t, rm_pressure_measured k1, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `saddle_longitudinal_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_saddle_longitudinal_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 4 x 4 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 4 values */, rm_pressure_detail *detail);

/* `saddle_shear_stress` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_saddle_shear_stress_u(rm_pressure_measured v, rm_pressure_measured r, rm_pressure_measured t, rm_pressure_uncertain *out, rm_pressure_detail *detail);

/* `saddle_shear_stress` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_saddle_shear_stress_propagate(const double *values, const double *std_devs, const double *correlation /* 3 x 3 row by row, or NULL */, rm_pressure_uncertain *out, double *gradient /* 3 values */, rm_pressure_detail *detail);

/* `pipe_sustained_check` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_pipe_sustained_check_u(rm_pressure_measured s_l, rm_pressure_measured s_h, rm_pressure_field *outputs /* 2 fields: ratio, margin */, rm_pressure_detail *detail);

/* `pipe_sustained_check` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_pipe_sustained_check_propagate(const double *values, const double *std_devs, const double *correlation /* 2 x 2 row by row, or NULL */, rm_pressure_field *outputs /* 2 fields: ratio, margin */, double *gradient /* 2 rows of 2 values */, rm_pressure_detail *detail);

/* `saddle_bending_moments` with uncertainty: one rm_pressure_measured for each input. */
int32_t rm_pressure_saddle_bending_moments_u(rm_pressure_measured q, rm_pressure_measured l, rm_pressure_measured r, rm_pressure_measured h, rm_pressure_measured a, rm_pressure_field *outputs /* 2 fields: midspan, saddle */, rm_pressure_detail *detail);

/* `saddle_bending_moments` with the gradient: values, standard deviations and an optional correlation matrix. */
int32_t rm_pressure_saddle_bending_moments_propagate(const double *values, const double *std_devs, const double *correlation /* 5 x 5 row by row, or NULL */, rm_pressure_field *outputs /* 2 fields: midspan, saddle */, double *gradient /* 2 rows of 5 values */, rm_pressure_detail *detail);

/* Batch `pipe_pressure_thickness`: inputs in Pa, m, Pa; results in m. */
int32_t rm_pressure_pipe_pressure_thickness_batch(const double *p, const double *d_o, const double *s, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

/* Batch `pipe_pressure_thickness_simple`: inputs in Pa, m, Pa; results in m. */
int32_t rm_pressure_pipe_pressure_thickness_simple_batch(const double *p, const double *d_o, const double *s, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

/* Batch `pipe_bending_stress`: inputs in N m, N m, factors, factors, m^3; results in Pa. */
int32_t rm_pressure_pipe_bending_stress_batch(const double *m_in, const double *m_out, const double *i_in, const double *i_out, const double *z, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

/* Batch `pipe_displacement_stress`: inputs in Pa; results in Pa. */
int32_t rm_pressure_pipe_displacement_stress_batch(const double *s_a, const double *s_b, const double *s_t, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

/* Batch `saddle_shear_stress`: inputs in N, m, m; results in Pa. */
int32_t rm_pressure_saddle_shear_stress_batch(const double *v, const double *r, const double *t, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

/* Batch `saddle_longitudinal_stress`: inputs in N m, m, m, factor; results in Pa. */
int32_t rm_pressure_saddle_longitudinal_stress_batch(const double *m, const double *r, const double *t, const double *k1, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

/* Batch `cylinder_thickness_hoop`: inputs in Pa, m, Pa, joint factor; results in m. */
int32_t rm_pressure_cylinder_thickness_hoop_batch(const double *p, const double *r, const double *s, const double *e, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

/* Batch `cylinder_pressure_hoop`: inputs in m, m, Pa, joint factor; results in Pa. */
int32_t rm_pressure_cylinder_pressure_hoop_batch(const double *t, const double *r, const double *s, const double *e, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

#ifdef __cplusplus
}
#endif

#endif
