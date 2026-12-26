/* ricemath_pressure.h: written by tools/gen_capi.py from capi/src/lib.rs and capi/src/calls.rs. Do not edit. */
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
typedef struct rm_pressure_ellipsoidal_head_stresses {
    double crown;
    double equator_meridian;
    double equator_hoop;
} rm_pressure_ellipsoidal_head_stresses;

/* Stresses of a cone in Pa. */
typedef struct rm_pressure_conical_shell_stresses {
    double hoop;
    double meridian;
} rm_pressure_conical_shell_stresses;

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
typedef struct rm_pressure_flange_bolt_loads {
    double operating;
    double seating;
    double governing;
    double bolt_area;
} rm_pressure_flange_bolt_loads;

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
int32_t rm_pressure_ellipsoidal_head_stresses(double p, double a, double b, double t, rm_pressure_ellipsoidal_head_stresses *out, rm_pressure_detail *detail);

/* Thickness in m of an ellipsoidal head. */
int32_t rm_pressure_ellipsoidal_head_thickness(double p, double a, double b, double s, double e, double *out, rm_pressure_detail *detail);

/* Pressure in Pa of an ellipsoidal head of wall `t` in m. */
int32_t rm_pressure_ellipsoidal_head_pressure(double t, double a, double b, double s, double e, double *out, rm_pressure_detail *detail);

/* Stresses of a cone; `alpha` in rad. */
int32_t rm_pressure_conical_shell_stresses(double p, double r, double t, double alpha, rm_pressure_conical_shell_stresses *out, rm_pressure_detail *detail);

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
int32_t rm_pressure_flange_bolt_loads(double g, double b, double p, double gasket_stress_operation, double gasket_stress_seating, double bolt_stress, rm_pressure_flange_bolt_loads *out, rm_pressure_detail *detail);

#ifdef __cplusplus
}
#endif

#endif
