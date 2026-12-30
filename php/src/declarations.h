/* DO NOT EDIT: written by tools/gen_php.py from capi/include/ricemath_pressure.h. */

typedef struct rm_pressure_detail {
    int32_t kind;
    char argument[48];
    char reason[64];
    uint32_t line;
    uint32_t start;
    uint32_t end;
} rm_pressure_detail;

typedef struct rm_pressure_measured {
    double value;
    double std_dev;
} rm_pressure_measured;

typedef struct rm_pressure_uncertain {
    double value;
    double std_dev;
    int32_t warning_kind;
    char warning_input[48];
} rm_pressure_uncertain;

typedef struct rm_pressure_budget {
    double value;
    double from_inputs;
    double from_settings;
    double scatter;
    double total;
    int32_t warning_kind;
    char warning_input[48];
} rm_pressure_budget;

int32_t rm_pressure_settings_size(size_t *out);

int32_t rm_pressure_settings_align(size_t *out);

int32_t rm_pressure_settings_default(void *settings, size_t size, rm_pressure_detail *detail);

int32_t rm_pressure_settings_get(const void *settings, const char *key, size_t key_len, rm_pressure_measured *result, rm_pressure_detail *detail);

int32_t rm_pressure_settings_set(void *settings, const char *key, size_t key_len, double value, double std_dev, rm_pressure_detail *detail);

int32_t rm_pressure_settings_set_fraction(void *settings, const char *key, size_t key_len, int64_t num, int64_t den, rm_pressure_detail *detail);

int32_t rm_pressure_settings_set_named(void *settings, const char *key, size_t key_len, const char *set_key, size_t set_key_len, rm_pressure_detail *detail);

int32_t rm_pressure_settings_apply_yaml(void *settings, const char *text, size_t text_len, size_t *applied, rm_pressure_detail *detail);

int32_t rm_pressure_settings_apply_env_text(void *settings, const char *text, size_t text_len, size_t *applied, rm_pressure_detail *detail);

int32_t rm_pressure_settings_apply_env_var(void *settings, const char *name, size_t name_len, const char *value, size_t value_len, int32_t *applied, rm_pressure_detail *detail);

int32_t rm_pressure_settings_yaml(const void *settings, char *buf, size_t cap, size_t *needed, rm_pressure_detail *detail);

int32_t rm_pressure_settings_fingerprint(const void *settings, uint64_t *result, rm_pressure_detail *detail);

int32_t rm_pressure_settings_validate(const void *settings, rm_pressure_detail *detail);

int32_t rm_pressure_settings_info_count(size_t *out);

int32_t rm_pressure_settings_info(size_t index, int32_t field, char *buf, size_t cap, size_t *needed, rm_pressure_detail *detail);

typedef struct rm_pressure_membrane {
    double hoop;
    double axial;
    double radial;
} rm_pressure_membrane;

typedef struct rm_pressure_thick_sphere {
    double radial;
    double hoop;
} rm_pressure_thick_sphere;

typedef struct rm_pressure_bore_check {
    double radial;
    double hoop;
    double axial;
    double von_mises;
    double tresca;
    double safety_factor;
} rm_pressure_bore_check;

typedef struct rm_pressure_compound_stresses {
    double radial;
    double hoop;
} rm_pressure_compound_stresses;

typedef struct rm_pressure_head_stresses {
    double crown;
    double equator_meridian;
    double equator_hoop;
} rm_pressure_head_stresses;

typedef struct rm_pressure_cone_stresses {
    double hoop;
    double meridian;
} rm_pressure_cone_stresses;

typedef struct rm_pressure_opening_balance {
    double removed;
    double shell;
    double nozzle;
    double extra;
    double spare;
    double difference;
} rm_pressure_opening_balance;

typedef struct rm_pressure_bolt_loads {
    double operating;
    double seating;
    double governing;
    double bolt_area;
} rm_pressure_bolt_loads;

int32_t rm_pressure_thin_wall_membrane_stresses(double p, double r, double t, int32_t shape, int32_t ends, rm_pressure_membrane *out, rm_pressure_detail *detail);

int32_t rm_pressure_thin_wall_required_thickness(double p, double r, double sigma_allow, double joint_efficiency, int32_t shape, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_lame_radial_stress(double p_i, double p_o, double r_i, double r_o, double r, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_lame_hoop_stress(double p_i, double p_o, double r_i, double r_o, double r, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_axial_stress(double p_i, double p_o, double r_i, double r_o, double nu, int32_t ends, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_lame_radial_displacement(double p_i, double p_o, double r_i, double r_o, double r, double e_modulus, double nu, int32_t ends, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_bore_check(double p_i, double p_o, double r_i, double r_o, double nu, double sy, int32_t ends, rm_pressure_bore_check *out, rm_pressure_detail *detail);

int32_t rm_pressure_thick_sphere_stresses(double p_i, double p_o, double r_i, double r_o, double r, rm_pressure_thick_sphere *out, rm_pressure_detail *detail);

int32_t rm_pressure_compound_cylinder_interface_pressure(double delta, double r_i, double r_c, double r_o, double e_inner, double nu_inner, double e_outer, double nu_outer, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_compound_cylinder_stresses(double delta, double p_i, double p_o, double r_i, double r_c, double r_o, double e_inner, double nu_inner, double e_outer, double nu_outer, double r, rm_pressure_compound_stresses *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_thickness_hoop(double p, double r, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_pressure_hoop(double t, double r, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_thickness_axial(double p, double r, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_pressure_axial(double t, double r, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_sphere_thickness(double p, double r, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_sphere_pressure(double t, double r, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_stresses(double p, double a, double b, double t, rm_pressure_head_stresses *out, rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_thickness(double p, double a, double b, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_pressure(double t, double a, double b, double s, double e, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_stresses(double p, double r, double t, double alpha, rm_pressure_cone_stresses *out, rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_thickness(double p, double r, double s, double e, double alpha, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_pressure(double t, double r, double s, double e, double alpha, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_flat_circular_cover_thickness(double p, double a, double s, double e, double nu, int32_t edge, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_flat_circular_cover_pressure(double t, double a, double s, double e, double nu, int32_t edge, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_opening_area_balance(double d, double t_r, double t, double width, double t_n, double t_rn, double height, double extra, rm_pressure_opening_balance *out, rm_pressure_detail *detail);

int32_t rm_pressure_flange_bolt_loads(double g, double b, double p, double gasket_stress_operation, double gasket_stress_seating, double bolt_stress, rm_pressure_bolt_loads *out, rm_pressure_detail *detail);

typedef struct rm_pressure_collapse_result {
    double pressure;
    int32_t governing;
} rm_pressure_collapse_result;

typedef struct rm_pressure_length_limit {
    int32_t kind;
    double length;
} rm_pressure_length_limit;

typedef struct rm_pressure_autofrettage_residual {
    double radial;
    double hoop;
    int32_t bore_reyields;
} rm_pressure_autofrettage_residual;

typedef struct rm_pressure_thermal_stresses {
    double radial;
    double hoop;
    double axial;
} rm_pressure_thermal_stresses;

typedef struct rm_pressure_sustained_check {
    double ratio;
    double margin;
} rm_pressure_sustained_check;

typedef struct rm_pressure_saddle_moments {
    double midspan;
    double saddle;
} rm_pressure_saddle_moments;

int32_t rm_pressure_external_collapse_long(double e, double nu, double t, double d, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_external_collapse_finite(double e, double nu, double t, double d, double length, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_external_collapse(double e, double nu, double t, double d, double length, rm_pressure_collapse_result *out, rm_pressure_detail *detail);

int32_t rm_pressure_external_strain_factor(double nu, double d, double t, double length, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_largest_unsupported_length(double p, double e, double nu, double t, double d, double design_factor, rm_pressure_length_limit *out, rm_pressure_detail *detail);

int32_t rm_pressure_autofrettage_pressure(double r_i, double r_o, double c, double sy, int32_t criterion, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_autofrettage_residual_stresses(double r_i, double r_o, double c, double sy, int32_t criterion, double r, rm_pressure_autofrettage_residual *out, rm_pressure_detail *detail);

int32_t rm_pressure_full_yield_pressure(double r_i, double r_o, double sy, int32_t criterion, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_thermal_stress(double e, double alpha, double nu, double r_i, double r_o, double dt, double r, rm_pressure_thermal_stresses *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness(double p, double d_o, double s, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness_simple(double p, double d_o, double s, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_from_thickness(double t, double d_o, double s, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_thickness_with_allowances(double t, double c, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_order_thickness(double t_m, double tol, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_bending_stress(double m_in, double m_out, double i_in, double i_out, double z, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_torsion_stress(double m_t, double z, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_displacement_stress(double s_a, double s_b, double s_t, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_sustained_stress(double p, double d, double t, double f_axial, double m_in, double m_out, double m_t, double i_in, double i_out, double area, double z, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_sustained_check(double s_l, double s_h, rm_pressure_sustained_check *out, rm_pressure_detail *detail);

int32_t rm_pressure_saddle_bending_moments(double q, double l, double r, double h, double a, rm_pressure_saddle_moments *out, rm_pressure_detail *detail);

int32_t rm_pressure_saddle_longitudinal_stress(double m, double r, double t, double k1, double *out, rm_pressure_detail *detail);

int32_t rm_pressure_saddle_shear_stress(double v, double r, double t, double *out, rm_pressure_detail *detail);

typedef struct rm_pressure_field {
    int32_t status;
    double value;
    double std_dev;
    int32_t warning_kind;
    char warning_input[48];
} rm_pressure_field;

int32_t rm_pressure_lame_radial_stress_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_lame_radial_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_lame_hoop_stress_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_lame_hoop_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_axial_stress_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured nu, int32_t ends, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_axial_stress_propagate(const double *values, const double *std_devs, const double *correlation , int32_t ends, rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_lame_radial_displacement_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_measured e_modulus, rm_pressure_measured nu, int32_t ends, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_lame_radial_displacement_propagate(const double *values, const double *std_devs, const double *correlation , int32_t ends, rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_thin_wall_required_thickness_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured sigma_allow, rm_pressure_measured joint_efficiency, int32_t shape, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_thin_wall_required_thickness_propagate(const double *values, const double *std_devs, const double *correlation , int32_t shape, rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_compound_cylinder_interface_pressure_u(rm_pressure_measured delta, rm_pressure_measured r_i, rm_pressure_measured r_c, rm_pressure_measured r_o, rm_pressure_measured e_inner, rm_pressure_measured nu_inner, rm_pressure_measured e_outer, rm_pressure_measured nu_outer, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_compound_cylinder_interface_pressure_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_thin_wall_membrane_stresses_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured t, int32_t shape, int32_t ends, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_thin_wall_membrane_stresses_propagate(const double *values, const double *std_devs, const double *correlation , int32_t shape, int32_t ends, rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_thick_sphere_stresses_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured r, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_thick_sphere_stresses_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_bore_check_u(rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured nu, rm_pressure_measured sy, int32_t ends, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_bore_check_propagate(const double *values, const double *std_devs, const double *correlation , int32_t ends, rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_compound_cylinder_stresses_u(rm_pressure_measured delta, rm_pressure_measured p_i, rm_pressure_measured p_o, rm_pressure_measured r_i, rm_pressure_measured r_c, rm_pressure_measured r_o, rm_pressure_measured e_inner, rm_pressure_measured nu_inner, rm_pressure_measured e_outer, rm_pressure_measured nu_outer, rm_pressure_measured r, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_compound_cylinder_stresses_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_thickness_hoop_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_thickness_hoop_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_thickness_axial_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_thickness_axial_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_sphere_thickness_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_sphere_thickness_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_pressure_hoop_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_pressure_hoop_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_pressure_axial_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_pressure_axial_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_sphere_pressure_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_sphere_pressure_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_thickness_u(rm_pressure_measured p, rm_pressure_measured a, rm_pressure_measured b, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_thickness_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_pressure_u(rm_pressure_measured t, rm_pressure_measured a, rm_pressure_measured b, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_pressure_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_thickness_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured alpha, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_thickness_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_pressure_u(rm_pressure_measured t, rm_pressure_measured r, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured alpha, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_pressure_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_flat_circular_cover_thickness_u(rm_pressure_measured p, rm_pressure_measured a, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured nu, int32_t edge, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_flat_circular_cover_thickness_propagate(const double *values, const double *std_devs, const double *correlation , int32_t edge, rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_flat_circular_cover_pressure_u(rm_pressure_measured t, rm_pressure_measured a, rm_pressure_measured s, rm_pressure_measured e, rm_pressure_measured nu, int32_t edge, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_flat_circular_cover_pressure_propagate(const double *values, const double *std_devs, const double *correlation , int32_t edge, rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_stresses_u(rm_pressure_measured p, rm_pressure_measured a, rm_pressure_measured b, rm_pressure_measured t, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_ellipsoidal_head_stresses_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_stresses_u(rm_pressure_measured p, rm_pressure_measured r, rm_pressure_measured t, rm_pressure_measured alpha, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_conical_shell_stresses_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_opening_area_balance_u(rm_pressure_measured d, rm_pressure_measured t_r, rm_pressure_measured t, rm_pressure_measured width, rm_pressure_measured t_n, rm_pressure_measured t_rn, rm_pressure_measured height, rm_pressure_measured extra, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_opening_area_balance_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_flange_bolt_loads_u(rm_pressure_measured g, rm_pressure_measured b, rm_pressure_measured p, rm_pressure_measured gasket_stress_operation, rm_pressure_measured gasket_stress_seating, rm_pressure_measured bolt_stress, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_flange_bolt_loads_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_external_collapse_long_u(rm_pressure_measured e, rm_pressure_measured nu, rm_pressure_measured t, rm_pressure_measured d, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_external_collapse_long_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_external_collapse_finite_u(rm_pressure_measured e, rm_pressure_measured nu, rm_pressure_measured t, rm_pressure_measured d, rm_pressure_measured length, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_external_collapse_finite_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_external_strain_factor_u(rm_pressure_measured nu, rm_pressure_measured d, rm_pressure_measured t, rm_pressure_measured length, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_external_strain_factor_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_autofrettage_pressure_u(rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured c, rm_pressure_measured sy, int32_t criterion, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_autofrettage_pressure_propagate(const double *values, const double *std_devs, const double *correlation , int32_t criterion, rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_full_yield_pressure_u(rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured sy, int32_t criterion, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_full_yield_pressure_propagate(const double *values, const double *std_devs, const double *correlation , int32_t criterion, rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_autofrettage_residual_stresses_u(rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured c, rm_pressure_measured sy, int32_t criterion, rm_pressure_measured r, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_autofrettage_residual_stresses_propagate(const double *values, const double *std_devs, const double *correlation , int32_t criterion, rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_thermal_stress_u(rm_pressure_measured e, rm_pressure_measured alpha, rm_pressure_measured nu, rm_pressure_measured r_i, rm_pressure_measured r_o, rm_pressure_measured dt, rm_pressure_measured r, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_thick_cylinder_thermal_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness_u(rm_pressure_measured p, rm_pressure_measured d_o, rm_pressure_measured s, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness_simple_u(rm_pressure_measured p, rm_pressure_measured d_o, rm_pressure_measured s, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness_simple_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_from_thickness_u(rm_pressure_measured t, rm_pressure_measured d_o, rm_pressure_measured s, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_from_thickness_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_thickness_with_allowances_u(rm_pressure_measured t, rm_pressure_measured c, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_thickness_with_allowances_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_order_thickness_u(rm_pressure_measured t_m, rm_pressure_measured tol, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_order_thickness_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_bending_stress_u(rm_pressure_measured m_in, rm_pressure_measured m_out, rm_pressure_measured i_in, rm_pressure_measured i_out, rm_pressure_measured z, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_bending_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_torsion_stress_u(rm_pressure_measured m_t, rm_pressure_measured z, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_torsion_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_displacement_stress_u(rm_pressure_measured s_a, rm_pressure_measured s_b, rm_pressure_measured s_t, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_displacement_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_sustained_stress_u(rm_pressure_measured p, rm_pressure_measured d, rm_pressure_measured t, rm_pressure_measured f_axial, rm_pressure_measured m_in, rm_pressure_measured m_out, rm_pressure_measured m_t, rm_pressure_measured i_in, rm_pressure_measured i_out, rm_pressure_measured area, rm_pressure_measured z, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_sustained_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_saddle_longitudinal_stress_u(rm_pressure_measured m, rm_pressure_measured r, rm_pressure_measured t, rm_pressure_measured k1, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_saddle_longitudinal_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_saddle_shear_stress_u(rm_pressure_measured v, rm_pressure_measured r, rm_pressure_measured t, rm_pressure_uncertain *out, rm_pressure_detail *detail);

int32_t rm_pressure_saddle_shear_stress_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_uncertain *out, double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_sustained_check_u(rm_pressure_measured s_l, rm_pressure_measured s_h, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_sustained_check_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_saddle_bending_moments_u(rm_pressure_measured q, rm_pressure_measured l, rm_pressure_measured r, rm_pressure_measured h, rm_pressure_measured a, rm_pressure_field *outputs , rm_pressure_detail *detail);

int32_t rm_pressure_saddle_bending_moments_propagate(const double *values, const double *std_devs, const double *correlation , rm_pressure_field *outputs , double *gradient , rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness_batch(const double *p, const double *d_o, const double *s, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_pressure_thickness_simple_batch(const double *p, const double *d_o, const double *s, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_bending_stress_batch(const double *m_in, const double *m_out, const double *i_in, const double *i_out, const double *z, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

int32_t rm_pressure_pipe_displacement_stress_batch(const double *s_a, const double *s_b, const double *s_t, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

int32_t rm_pressure_saddle_shear_stress_batch(const double *v, const double *r, const double *t, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

int32_t rm_pressure_saddle_longitudinal_stress_batch(const double *m, const double *r, const double *t, const double *k1, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_thickness_hoop_batch(const double *p, const double *r, const double *s, const double *e, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);

int32_t rm_pressure_cylinder_pressure_hoop_batch(const double *t, const double *r, const double *s, const double *e, size_t n, double *out, size_t *bad_index, rm_pressure_detail *detail);
