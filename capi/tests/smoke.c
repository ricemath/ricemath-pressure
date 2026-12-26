/* C99 smoke test of the settings calls. The gate compiles and runs it. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "ricemath_pressure.h"

#define CHECK(cond) do { if (!(cond)) { printf("FAIL line %d: %s\n", __LINE__, #cond); return 1; } } while (0)
#define KEY(s) (s), strlen(s)

int main(void) {
    size_t size = 0, align = 0, count = 0, applied = 0, needed = 0;
    rm_pressure_detail d;
    rm_pressure_measured m;
    uint64_t f1, f2;
    char buf[8192];
    int32_t flag = 9;

    CHECK(rm_pressure_settings_size(&size) == 0 && size > 0);
    CHECK(rm_pressure_settings_align(&align) == 0 && align > 0);
    CHECK(rm_pressure_settings_size(NULL) == RM_PRESSURE_ERR_NULL_POINTER);
    void *s = malloc(size + align);
    CHECK(s != NULL);
    void *block = (void *)(((uintptr_t)s + align - 1) / align * align);

    CHECK(rm_pressure_settings_default(NULL, size, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    CHECK(d.kind == RM_PRESSURE_ERR_NULL_POINTER);
    CHECK(rm_pressure_settings_default(block, size, &d) == 0);
    CHECK(rm_pressure_settings_validate(block, NULL) == 0);

    CHECK(rm_pressure_settings_get(block, KEY("constants.speed_of_light"), &m, &d) == 0);
    CHECK(m.value == 299792458.0 && m.std_dev == 0.0);
    CHECK(rm_pressure_settings_get(block, KEY("nope"), &m, &d) == RM_PRESSURE_CFG_UNKNOWN_KEY);
    CHECK(m.value == 299792458.0);

    CHECK(rm_pressure_settings_set(block, KEY("constants.speed_of_light"), 3e8, 0.0, &d) == 0);
    CHECK(rm_pressure_settings_set(block, KEY("constants.speed_of_light"), -1.0, 0.0, &d) == RM_PRESSURE_CFG_OUT_OF_RANGE);
    CHECK(rm_pressure_settings_set(block, KEY("constants.speed_of_light"), 1.0, -1.0, &d) == RM_PRESSURE_ERR_BAD_STD_DEV);
    CHECK(rm_pressure_settings_set_fraction(block, KEY("constants.gravitational_constant"), 1, 4, &d) == 0);
    CHECK(rm_pressure_settings_set_fraction(block, KEY("constants.gravitational_constant"), 1, 0, &d) == RM_PRESSURE_CFG_BAD_NUMBER);
    CHECK(rm_pressure_settings_set_named(block, KEY("constants"), KEY("codata2022"), &d) == 0);
    CHECK(rm_pressure_settings_set_named(block, KEY("constants"), KEY("other"), &d) == RM_PRESSURE_CFG_UNKNOWN_SET);

    CHECK(rm_pressure_settings_apply_yaml(block, KEY("pressure:\n  constants.speed_of_light: 3e8\n"), &applied, &d) == 0 && applied == 1);
    CHECK(rm_pressure_settings_apply_yaml(block, KEY("pressure:\n  constants.gravity: 1\n"), &applied, &d) == RM_PRESSURE_CFG_UNKNOWN_KEY);
    CHECK(d.line == 2 && d.start == 12 && d.end == 29);
    CHECK(rm_pressure_settings_apply_env_text(block, KEY("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=2e8\n"), &applied, &d) == 0 && applied == 1);
    CHECK(rm_pressure_settings_apply_env_var(block, KEY("HOME"), KEY("/root"), &flag, &d) == 0 && flag == 0);
    CHECK(rm_pressure_settings_apply_env_var(block, KEY("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT"), KEY("3e8"), &flag, &d) == 0 && flag == 1);

    CHECK(rm_pressure_settings_yaml(block, NULL, 0, &needed, NULL) == RM_PRESSURE_ERR_BUFFER_TOO_SMALL);
    CHECK(needed > 1 && needed <= sizeof buf);
    CHECK(rm_pressure_settings_yaml(block, buf, sizeof buf, &needed, &d) == 0);
    CHECK(strlen(buf) + 1 == needed);
    CHECK(strncmp(buf, "pressure:\n", 10) == 0);
    CHECK(rm_pressure_settings_fingerprint(block, &f1, NULL) == 0);
    CHECK(rm_pressure_settings_default(block, size, NULL) == 0);
    CHECK(rm_pressure_settings_apply_yaml(block, KEY(buf), &applied, &d) == 0);
    CHECK(rm_pressure_settings_fingerprint(block, &f2, NULL) == 0);

    CHECK(rm_pressure_settings_info_count(&count) == 0 && count >= 1);
    CHECK(rm_pressure_settings_info(0, RM_PRESSURE_INFO_KEY, buf, sizeof buf, &needed, &d) == 0);
    CHECK(strcmp(buf, "constants") == 0);
    CHECK(rm_pressure_settings_info(count, RM_PRESSURE_INFO_KEY, buf, sizeof buf, &needed, &d) == RM_PRESSURE_ERR_OUT_OF_RANGE);


    /* Calls of the modules cylinder and thickness: inputs of the first line of the reference files. */
    {
        rm_pressure_membrane r;
        CHECK(rm_pressure_thin_wall_membrane_stresses(2000000.0, 0.4, 0.008, RM_PRESSURE_SHAPE_CYLINDER, RM_PRESSURE_ENDS_OPEN, &r, &d) == 0);
        CHECK(rm_pressure_thin_wall_membrane_stresses(NAN, 0.4, 0.008, RM_PRESSURE_SHAPE_CYLINDER, RM_PRESSURE_ENDS_OPEN, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_thin_wall_membrane_stresses(2000000.0, 0.4, 0.008, RM_PRESSURE_SHAPE_CYLINDER, RM_PRESSURE_ENDS_OPEN, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_thin_wall_required_thickness(2000000.0, 0.4, 138000000.0, 0.85, RM_PRESSURE_SHAPE_CYLINDER, &r, &d) == 0);
        CHECK(rm_pressure_thin_wall_required_thickness(NAN, 0.4, 138000000.0, 0.85, RM_PRESSURE_SHAPE_CYLINDER, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_thin_wall_required_thickness(2000000.0, 0.4, 138000000.0, 0.85, RM_PRESSURE_SHAPE_CYLINDER, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_lame_radial_stress(50000000.0, 0.0, 0.05, 0.1, 0.05, &r, &d) == 0);
        CHECK(rm_pressure_lame_radial_stress(NAN, 0.0, 0.05, 0.1, 0.05, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_lame_radial_stress(50000000.0, 0.0, 0.05, 0.1, 0.05, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_lame_hoop_stress(50000000.0, 0.0, 0.05, 0.1, 0.05, &r, &d) == 0);
        CHECK(rm_pressure_lame_hoop_stress(NAN, 0.0, 0.05, 0.1, 0.05, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_lame_hoop_stress(50000000.0, 0.0, 0.05, 0.1, 0.05, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_thick_cylinder_axial_stress(50000000.0, 0.0, 0.05, 0.1, 0.3, RM_PRESSURE_ENDS_OPEN, &r, &d) == 0);
        CHECK(rm_pressure_thick_cylinder_axial_stress(NAN, 0.0, 0.05, 0.1, 0.3, RM_PRESSURE_ENDS_OPEN, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_thick_cylinder_axial_stress(50000000.0, 0.0, 0.05, 0.1, 0.3, RM_PRESSURE_ENDS_OPEN, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_lame_radial_displacement(50000000.0, 0.0, 0.05, 0.1, 0.07500000000000001, 200000000000.0, 0.3, RM_PRESSURE_ENDS_OPEN, &r, &d) == 0);
        CHECK(rm_pressure_lame_radial_displacement(NAN, 0.0, 0.05, 0.1, 0.07500000000000001, 200000000000.0, 0.3, RM_PRESSURE_ENDS_OPEN, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_lame_radial_displacement(50000000.0, 0.0, 0.05, 0.1, 0.07500000000000001, 200000000000.0, 0.3, RM_PRESSURE_ENDS_OPEN, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_bore_check r;
        CHECK(rm_pressure_thick_cylinder_bore_check(50000000.0, 0.0, 0.05, 0.1, 0.3, 400000000.0, RM_PRESSURE_ENDS_OPEN, &r, &d) == 0);
        CHECK(rm_pressure_thick_cylinder_bore_check(NAN, 0.0, 0.05, 0.1, 0.3, 400000000.0, RM_PRESSURE_ENDS_OPEN, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_thick_cylinder_bore_check(50000000.0, 0.0, 0.05, 0.1, 0.3, 400000000.0, RM_PRESSURE_ENDS_OPEN, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_thick_sphere r;
        CHECK(rm_pressure_thick_sphere_stresses(50000000.0, 0.0, 0.05, 0.1, 0.05, &r, &d) == 0);
        CHECK(rm_pressure_thick_sphere_stresses(NAN, 0.0, 0.05, 0.1, 0.05, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_thick_sphere_stresses(50000000.0, 0.0, 0.05, 0.1, 0.05, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_compound_cylinder_interface_pressure(5e-05, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3, &r, &d) == 0);
        CHECK(rm_pressure_compound_cylinder_interface_pressure(NAN, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_compound_cylinder_interface_pressure(5e-05, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_compound_stresses r;
        CHECK(rm_pressure_compound_cylinder_stresses(5e-05, 30000000.0, 2000000.0, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3, 0.03, &r, &d) == 0);
        CHECK(rm_pressure_compound_cylinder_stresses(NAN, 30000000.0, 2000000.0, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3, 0.03, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_compound_cylinder_stresses(5e-05, 30000000.0, 2000000.0, 0.02, 0.05, 0.1, 200000000000.0, 0.3, 200000000000.0, 0.3, 0.03, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_cylinder_thickness_hoop(2000000.0, 0.5, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_cylinder_thickness_hoop(NAN, 0.5, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_cylinder_thickness_hoop(2000000.0, 0.5, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_cylinder_pressure_hoop(0.008, 0.5, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_cylinder_pressure_hoop(NAN, 0.5, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_cylinder_pressure_hoop(0.008, 0.5, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_cylinder_thickness_axial(2000000.0, 0.5, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_cylinder_thickness_axial(NAN, 0.5, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_cylinder_thickness_axial(2000000.0, 0.5, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_cylinder_pressure_axial(0.008, 0.5, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_cylinder_pressure_axial(NAN, 0.5, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_cylinder_pressure_axial(0.008, 0.5, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_sphere_thickness(2000000.0, 0.5, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_sphere_thickness(NAN, 0.5, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_sphere_thickness(2000000.0, 0.5, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_sphere_pressure(0.008, 0.5, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_sphere_pressure(NAN, 0.5, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_sphere_pressure(0.008, 0.5, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_head_stresses r;
        CHECK(rm_pressure_ellipsoidal_head_stresses(2000000.0, 0.5, 0.35, 0.01, &r, &d) == 0);
        CHECK(rm_pressure_ellipsoidal_head_stresses(NAN, 0.5, 0.35, 0.01, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_ellipsoidal_head_stresses(2000000.0, 0.5, 0.35, 0.01, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_ellipsoidal_head_thickness(2000000.0, 0.5, 0.35, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_ellipsoidal_head_thickness(NAN, 0.5, 0.35, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_ellipsoidal_head_thickness(2000000.0, 0.5, 0.35, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_ellipsoidal_head_pressure(0.01, 0.5, 0.35, 138000000.0, 0.85, &r, &d) == 0);
        CHECK(rm_pressure_ellipsoidal_head_pressure(NAN, 0.5, 0.35, 138000000.0, 0.85, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_ellipsoidal_head_pressure(0.01, 0.5, 0.35, 138000000.0, 0.85, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_cone_stresses r;
        CHECK(rm_pressure_conical_shell_stresses(2000000.0, 0.5, 0.01, 0.0, &r, &d) == 0);
        CHECK(rm_pressure_conical_shell_stresses(NAN, 0.5, 0.01, 0.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_conical_shell_stresses(2000000.0, 0.5, 0.01, 0.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_conical_shell_thickness(2000000.0, 0.5, 138000000.0, 0.85, 0.0, &r, &d) == 0);
        CHECK(rm_pressure_conical_shell_thickness(NAN, 0.5, 138000000.0, 0.85, 0.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_conical_shell_thickness(2000000.0, 0.5, 138000000.0, 0.85, 0.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_conical_shell_pressure(0.01, 0.5, 138000000.0, 0.85, 0.0, &r, &d) == 0);
        CHECK(rm_pressure_conical_shell_pressure(NAN, 0.5, 138000000.0, 0.85, 0.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_conical_shell_pressure(0.01, 0.5, 138000000.0, 0.85, 0.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_flat_circular_cover_thickness(1000000.0, 0.3, 100000000.0, 0.85, 0.3, RM_PRESSURE_COVER_EDGE_CLAMPED, &r, &d) == 0);
        CHECK(rm_pressure_flat_circular_cover_thickness(NAN, 0.3, 100000000.0, 0.85, 0.3, RM_PRESSURE_COVER_EDGE_CLAMPED, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_flat_circular_cover_thickness(1000000.0, 0.3, 100000000.0, 0.85, 0.3, RM_PRESSURE_COVER_EDGE_CLAMPED, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_flat_circular_cover_pressure(0.03, 0.3, 100000000.0, 0.85, 0.3, RM_PRESSURE_COVER_EDGE_CLAMPED, &r, &d) == 0);
        CHECK(rm_pressure_flat_circular_cover_pressure(NAN, 0.3, 100000000.0, 0.85, 0.3, RM_PRESSURE_COVER_EDGE_CLAMPED, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_flat_circular_cover_pressure(0.03, 0.3, 100000000.0, 0.85, 0.3, RM_PRESSURE_COVER_EDGE_CLAMPED, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_opening_balance r;
        CHECK(rm_pressure_opening_area_balance(0.1, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 0.0001, &r, &d) == 0);
        CHECK(rm_pressure_opening_area_balance(NAN, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 0.0001, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_opening_area_balance(0.1, 0.01, 0.02, 0.2, 0.01, 0.002, 0.03, 0.0001, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_bolt_loads r;
        CHECK(rm_pressure_flange_bolt_loads(0.5, 0.01, 2000000.0, 20000000.0, 5000000.0, 150000000.0, &r, &d) == 0);
        CHECK(rm_pressure_flange_bolt_loads(NAN, 0.01, 2000000.0, 20000000.0, 5000000.0, 150000000.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_flange_bolt_loads(0.5, 0.01, 2000000.0, 20000000.0, 5000000.0, 150000000.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }

    /* external, limit, piping: a valid call, an invalid call, a NULL out. */
    {
        double r;
        CHECK(rm_pressure_external_collapse_long(200e9, 0.3, 0.01, 1.0, &r, &d) == 0);
        CHECK(rm_pressure_external_collapse_long(NAN, 0.3, 0.01, 1.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_external_collapse_long(200e9, 0.3, 0.01, 1.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_external_collapse_finite(200e9, 0.3, 0.01, 1.0, 1.0, &r, &d) == 0);
        CHECK(rm_pressure_external_collapse_finite(NAN, 0.3, 0.01, 1.0, 1.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_external_collapse_finite(200e9, 0.3, 0.01, 1.0, 1.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_external_strain_factor(0.3, 1.0, 0.01, 1000.0, &r, &d) == 0);
        CHECK(rm_pressure_external_strain_factor(NAN, 1.0, 0.01, 1000.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_external_strain_factor(0.3, 1.0, 0.01, 1000.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_autofrettage_pressure(1.0, 2.0, 1.0, 300e6, RM_PRESSURE_CRITERION_TRESCA, &r, &d) == 0);
        CHECK(rm_pressure_autofrettage_pressure(NAN, 2.0, 1.0, 300e6, RM_PRESSURE_CRITERION_TRESCA, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_autofrettage_pressure(1.0, 2.0, 1.0, 300e6, RM_PRESSURE_CRITERION_TRESCA, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_full_yield_pressure(0.1, 0.25, 250e6, RM_PRESSURE_CRITERION_TRESCA, &r, &d) == 0);
        CHECK(rm_pressure_full_yield_pressure(NAN, 0.25, 250e6, RM_PRESSURE_CRITERION_TRESCA, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_full_yield_pressure(0.1, 0.25, 250e6, RM_PRESSURE_CRITERION_TRESCA, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_pressure_thickness(5e6, 0.2191, 138e6, &r, &d) == 0);
        CHECK(rm_pressure_pipe_pressure_thickness(NAN, 0.2191, 138e6, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_pressure_thickness(5e6, 0.2191, 138e6, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_pressure_thickness_simple(5e6, 0.2191, 138e6, &r, &d) == 0);
        CHECK(rm_pressure_pipe_pressure_thickness_simple(NAN, 0.2191, 138e6, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_pressure_thickness_simple(5e6, 0.2191, 138e6, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_pressure_from_thickness(0.0039, 0.2191, 138e6, &r, &d) == 0);
        CHECK(rm_pressure_pipe_pressure_from_thickness(NAN, 0.2191, 138e6, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_pressure_from_thickness(0.0039, 0.2191, 138e6, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_thickness_with_allowances(0.0039, 0.001, &r, &d) == 0);
        CHECK(rm_pressure_pipe_thickness_with_allowances(NAN, 0.001, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_thickness_with_allowances(0.0039, 0.001, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_order_thickness(0.004, 0.125, &r, &d) == 0);
        CHECK(rm_pressure_pipe_order_thickness(NAN, 0.125, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_order_thickness(0.004, 0.125, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_bending_stress(1000.0, 500.0, 1.0, 1.0, 1e-4, &r, &d) == 0);
        CHECK(rm_pressure_pipe_bending_stress(NAN, 500.0, 1.0, 1.0, 1e-4, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_bending_stress(1000.0, 500.0, 1.0, 1.0, 1e-4, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_torsion_stress(1000.0, 1e-4, &r, &d) == 0);
        CHECK(rm_pressure_pipe_torsion_stress(NAN, 1e-4, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_torsion_stress(1000.0, 1e-4, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_displacement_stress(10e6, 20e6, 5e6, &r, &d) == 0);
        CHECK(rm_pressure_pipe_displacement_stress(NAN, 20e6, 5e6, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_displacement_stress(10e6, 20e6, 5e6, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_pipe_sustained_stress(5e6, 0.2191, 0.004, 1000.0, 1000.0, 500.0, 100.0, 1.0, 1.0, 2e-3, 1e-4, &r, &d) == 0);
        CHECK(rm_pressure_pipe_sustained_stress(NAN, 0.2191, 0.004, 1000.0, 1000.0, 500.0, 100.0, 1.0, 1.0, 2e-3, 1e-4, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_sustained_stress(5e6, 0.2191, 0.004, 1000.0, 1000.0, 500.0, 100.0, 1.0, 1.0, 2e-3, 1e-4, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_saddle_longitudinal_stress(1e5, 1.0, 0.01, 0.1, &r, &d) == 0);
        CHECK(rm_pressure_saddle_longitudinal_stress(NAN, 1.0, 0.01, 0.1, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_saddle_longitudinal_stress(1e5, 1.0, 0.01, 0.1, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        double r;
        CHECK(rm_pressure_saddle_shear_stress(1e5, 1.0, 0.01, &r, &d) == 0);
        CHECK(rm_pressure_saddle_shear_stress(NAN, 1.0, 0.01, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_saddle_shear_stress(1e5, 1.0, 0.01, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_collapse_result r;
        CHECK(rm_pressure_external_collapse(200e9, 0.3, 0.01, 1.0, 1.0, &r, &d) == 0);
        CHECK(rm_pressure_external_collapse(NAN, 0.3, 0.01, 1.0, 1.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_external_collapse(200e9, 0.3, 0.01, 1.0, 1.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_length_limit r;
        CHECK(rm_pressure_largest_unsupported_length(1e6, 200e9, 0.3, 0.01, 1.0, 2.0, &r, &d) == 0);
        CHECK(rm_pressure_largest_unsupported_length(NAN, 200e9, 0.3, 0.01, 1.0, 2.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_largest_unsupported_length(1e6, 200e9, 0.3, 0.01, 1.0, 2.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_autofrettage_residual r;
        CHECK(rm_pressure_autofrettage_residual_stresses(1.0, 2.0, 1.5, 300e6, RM_PRESSURE_CRITERION_TRESCA, 1.0, &r, &d) == 0);
        CHECK(rm_pressure_autofrettage_residual_stresses(NAN, 2.0, 1.5, 300e6, RM_PRESSURE_CRITERION_TRESCA, 1.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_autofrettage_residual_stresses(1.0, 2.0, 1.5, 300e6, RM_PRESSURE_CRITERION_TRESCA, 1.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_sustained_check r;
        CHECK(rm_pressure_pipe_sustained_check(90e6, 120e6, &r, &d) == 0);
        CHECK(rm_pressure_pipe_sustained_check(NAN, 120e6, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_pipe_sustained_check(90e6, 120e6, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_saddle_moments r;
        CHECK(rm_pressure_saddle_bending_moments(100e3, 10.0, 1.0, 0.5, 1.0, &r, &d) == 0);
        CHECK(rm_pressure_saddle_bending_moments(NAN, 10.0, 1.0, 0.5, 1.0, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_saddle_bending_moments(100e3, 10.0, 1.0, 0.5, 1.0, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_thermal_stresses r;
        CHECK(rm_pressure_thick_cylinder_thermal_stress(200e9, 1.2e-5, 0.3, 0.1, 0.2, 50.0, 0.1, &r, &d) == 0);
        CHECK(rm_pressure_thick_cylinder_thermal_stress(NAN, 1.2e-5, 0.3, 0.1, 0.2, 50.0, 0.1, &r, &d) != 0 && d.kind != 0);
        CHECK(rm_pressure_thick_cylinder_thermal_stress(200e9, 1.2e-5, 0.3, 0.1, 0.2, 50.0, 0.1, NULL, &d) == RM_PRESSURE_ERR_NULL_POINTER);
    }
    {
        rm_pressure_length_limit r;
        double f;
        CHECK(rm_pressure_largest_unsupported_length(1.0, 200e9, 0.3, 0.01, 1.0, 2.0, &r, &d) == 0 && r.kind == RM_PRESSURE_LENGTH_ANY);
        CHECK(rm_pressure_full_yield_pressure(0.1, 0.25, 250e6, 9, &f, &d) == RM_PRESSURE_ERR_OUT_OF_RANGE);
    }
    {
        rm_pressure_measured p = {5e6, 1e4}, dd = {0.2191, 1e-4}, sg = {138e6, 1e6};
        rm_pressure_uncertain u;
        double v[3] = {5e6, 0.2191, 138e6}, sd[3] = {1e4, 1e-4, 1e6}, g[3];
        CHECK(rm_pressure_pipe_pressure_thickness_u(p, dd, sg, &u, &d) == 0 && u.std_dev > 0.0);
        CHECK(rm_pressure_pipe_pressure_thickness_propagate(v, sd, NULL, &u, g, &d) == 0 && g[0] > 0.0);
        CHECK(rm_pressure_pipe_pressure_thickness_propagate(v, sd, NULL, NULL, g, &d) == RM_PRESSURE_ERR_NULL_POINTER);
        {
            double bv[6] = {0.0, 0.0, 0.05, 0.1, 0.3, 400e6}, bs[6] = {0, 0, 0, 0, 0, 1e6}, bg[36];
            rm_pressure_field f[6];
            CHECK(rm_pressure_thick_cylinder_bore_check_propagate(bv, bs, NULL, RM_PRESSURE_ENDS_CLOSED, f, bg, &d) == 0);
            CHECK(d.kind == RM_PRESSURE_ERR_UNAVAILABLE);
        }
    }

    free(s);
    printf("capi smoke: ok (%llu %llu)\n", (unsigned long long)f1, (unsigned long long)f2);
    return 0;
}
