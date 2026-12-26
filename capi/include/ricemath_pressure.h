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

#ifdef __cplusplus
}
#endif

#endif
