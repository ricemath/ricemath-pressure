/* C99 smoke test of the settings calls. The gate compiles and runs it. */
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

    free(s);
    printf("capi smoke: ok (%llu %llu)\n", (unsigned long long)f1, (unsigned long long)f2);
    return 0;
}
