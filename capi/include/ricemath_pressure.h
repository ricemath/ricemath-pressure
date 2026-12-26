/* ricemath_pressure.h: written by tools/gen_capi.py from capi/src/lib.rs. Do not edit. */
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

#ifdef __cplusplus
}
#endif

#endif
