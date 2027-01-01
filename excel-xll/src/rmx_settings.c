/* The settings functions of the add-in. They use the parser and the table of the C library: this file has no
   parser of its own. The default settings are one block for the whole add-in (one Excel session). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <inttypes.h>

#include "ricemath_pressure.h"
#include "rmx.h"

#ifdef _WIN32
#define RMX_ENVIRON _environ
#else
extern char **environ;
#define RMX_ENVIRON environ
#endif

#define RMX_TEXT_MAX 32767 /* the longest text of an Excel cell, in characters */
#define RMX_FILE_MAX 1048576

static void *rmx_block;
static size_t rmx_block_size;
static int32_t rmx_err_kind;
static uint32_t rmx_err_line;

static XLOPER12 rmx_out;
static XLOPER12 *rmx_cells_dyn;
static XCHAR **rmx_strings;
static size_t rmx_strings_n;

void rmx_settings_last_error(int32_t *kind, uint32_t *line)
{
    *kind = rmx_err_kind;
    *line = rmx_err_line;
}

static LPXLOPER12 fail_value(void)
{
    rmx_out.xltype = xltypeErr;
    rmx_out.val.err = xlerrValue;
    return &rmx_out;
}

static LPXLOPER12 give_number(double v)
{
    rmx_out.xltype = xltypeNum;
    rmx_out.val.num = v;
    return &rmx_out;
}

static void release(void)
{
    for (size_t i = 0; i < rmx_strings_n; i++) {
        free(rmx_strings[i]);
    }
    free(rmx_strings);
    free(rmx_cells_dyn);
    rmx_strings = NULL;
    rmx_cells_dyn = NULL;
    rmx_strings_n = 0;
}

/* UTF-8 text to a length-prefixed UTF-16 string (a text longer than the cell limit is cut). */
static XCHAR *to_xstr(const char *s)
{
    size_t n = strlen(s);
    XCHAR *x = malloc((n + 2) * sizeof *x);
    size_t k = 0;
    if (x == NULL) {
        return NULL;
    }
    for (size_t i = 0; i < n && k < RMX_TEXT_MAX;) {
        unsigned char c = (unsigned char)s[i];
        uint32_t cp = c;
        int more = c >= 0xf0 ? 3 : c >= 0xe0 ? 2 : c >= 0xc0 ? 1 : 0;
        if (more) {
            cp = c & (0x3f >> more);
        }
        i++;
        for (int j = 0; j < more && i < n; j++, i++) {
            cp = (cp << 6) | ((unsigned char)s[i] & 0x3f);
        }
        if (cp >= 0x10000 && k + 2 <= RMX_TEXT_MAX) {
            cp -= 0x10000;
            x[1 + k++] = (XCHAR)(0xd800 + (cp >> 10));
            x[1 + k++] = (XCHAR)(0xdc00 + (cp & 0x3ff));
        } else if (cp < 0x10000) {
            x[1 + k++] = (XCHAR)cp;
        }
    }
    x[0] = (XCHAR)k;
    return x;
}

/* A text argument to UTF-8 (malloc). NULL when the argument is not text. */
static char *from_xstr(const XLOPER12 *x)
{
    if (x == NULL || (x->xltype & 0xfff) != xltypeStr || x->val.str == NULL) {
        return NULL;
    }
    size_t n = x->val.str[0];
    char *s = malloc(n * 3 + 1);
    size_t k = 0;
    if (s == NULL) {
        return NULL;
    }
    for (size_t i = 0; i < n; i++) {
        uint32_t cp = x->val.str[1 + i];
        if (cp >= 0xd800 && cp < 0xdc00 && i + 1 < n) {
            cp = 0x10000 + ((cp - 0xd800) << 10) + (x->val.str[2 + i] - 0xdc00);
            i++;
        }
        if (cp < 0x80) {
            s[k++] = (char)cp;
        } else if (cp < 0x800) {
            s[k++] = (char)(0xc0 | (cp >> 6));
            s[k++] = (char)(0x80 | (cp & 0x3f));
        } else if (cp < 0x10000) {
            s[k++] = (char)(0xe0 | (cp >> 12));
            s[k++] = (char)(0x80 | ((cp >> 6) & 0x3f));
            s[k++] = (char)(0x80 | (cp & 0x3f));
        } else {
            s[k++] = (char)(0xf0 | (cp >> 18));
            s[k++] = (char)(0x80 | ((cp >> 12) & 0x3f));
            s[k++] = (char)(0x80 | ((cp >> 6) & 0x3f));
            s[k++] = (char)(0x80 | (cp & 0x3f));
        }
    }
    s[k] = 0;
    return s;
}

static int number_arg(const XLOPER12 *x, double *out)
{
    if (x == NULL || (x->xltype & 0xfff) == xltypeMissing || (x->xltype & 0xfff) == xltypeNil) {
        *out = 0; /* an omitted standard deviation is 0 */
        return 1;
    }
    if ((x->xltype & 0xfff) == xltypeNum) {
        *out = x->val.num;
        return 1;
    }
    if ((x->xltype & 0xfff) == xltypeInt) {
        *out = (double)x->val.w;
        return 1;
    }
    return 0;
}

static int ensure_block(void)
{
    if (rmx_block == NULL) {
        if (rm_pressure_settings_size(&rmx_block_size) != 0) {
            return 0;
        }
        rmx_block = malloc(rmx_block_size); /* malloc memory is aligned for each type */
        if (rmx_block == NULL) {
            return 0;
        }
        if (rm_pressure_settings_default(rmx_block, rmx_block_size, NULL) != 0) {
            free(rmx_block);
            rmx_block = NULL;
            return 0;
        }
    }
    return 1;
}

static int32_t note(int32_t st, const rm_pressure_detail *d)
{
    rmx_err_kind = st == 0 ? 0 : st;
    rmx_err_line = st == 0 ? 0 : d->line;
    return st;
}

static LPXLOPER12 give_text(const char *s)
{
    XCHAR *x = to_xstr(s);
    if (x == NULL) {
        return fail_value();
    }
    rmx_strings = malloc(sizeof *rmx_strings);
    if (rmx_strings == NULL) {
        free(x);
        return fail_value();
    }
    rmx_strings[0] = x;
    rmx_strings_n = 1;
    rmx_out.xltype = xltypeStr;
    rmx_out.val.str = x;
    return &rmx_out;
}

/* Reads a text with the two-call pattern of the C library (the size first). */
static char *text_of(int32_t (*fn)(const void *, char *, size_t, size_t *, rm_pressure_detail *))
{
    size_t need = 0;
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    int32_t sized = fn(rmx_block, NULL, 0, &need, &d); /* the size query answers "buffer too small" */
    if ((sized != 0 && sized != RM_PRESSURE_ERR_BUFFER_TOO_SMALL) || need == 0) {
        return NULL;
    }
    char *buf = malloc(need);
    if (buf != NULL && fn(rmx_block, buf, need, &need, &d) != 0) {
        free(buf);
        buf = NULL;
    }
    return buf;
}

static int32_t info_text(size_t index, int32_t field, char **out)
{
    size_t need = 0;
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    int32_t st = rm_pressure_settings_info(index, field, NULL, 0, &need, &d);
    if (st != 0 && st != RM_PRESSURE_ERR_BUFFER_TOO_SMALL) {
        return st;
    }
    *out = malloc(need + 1);
    if (*out == NULL) {
        return RM_PRESSURE_ERR_INTERNAL;
    }
    st = rm_pressure_settings_info(index, field, *out, need + 1, &need, &d);
    return st;
}

static LPXLOPER12 describe(void)
{
    size_t count = 0;
    if (rm_pressure_settings_info_count(&count) != 0 || count == 0) {
        return fail_value();
    }
    release();
    rmx_cells_dyn = calloc(count * 7, sizeof *rmx_cells_dyn);
    rmx_strings = calloc(count * 5, sizeof *rmx_strings);
    if (rmx_cells_dyn == NULL || rmx_strings == NULL) {
        release();
        return fail_value();
    }
    /* Columns: key, value, std_dev, unit, citation, locator, text. Fields of the C library: 0 key, 1 unit,
       2 citation, 3 locator, 4 text. */
    static const int field_of[7] = {0, -1, -1, 1, 2, 3, 4};
    for (size_t row = 0; row < count; row++) {
        char *key = NULL;
        rm_pressure_measured m = {0, 0};
        for (int col = 0; col < 7; col++) {
            XLOPER12 *cell = &rmx_cells_dyn[row * 7 + (size_t)col];
            if (field_of[col] >= 0) {
                char *t = NULL;
                if (info_text(row, field_of[col], &t) != 0) {
                    free(t);
                    release();
                    return fail_value();
                }
                if (col == 0) {
                    key = t;
                }
                cell->xltype = xltypeStr;
                cell->val.str = to_xstr(t);
                if (cell->val.str == NULL) {
                    free(t);
                    release();
                    return fail_value();
                }
                rmx_strings[rmx_strings_n++] = cell->val.str;
                if (col != 0) {
                    free(t);
                }
            } else {
                if (col == 1) {
                    rm_pressure_settings_get(rmx_block, key, strlen(key), &m, NULL);
                }
                cell->xltype = xltypeNum;
                cell->val.num = col == 1 ? m.value : m.std_dev;
            }
        }
        free(key);
    }
    rmx_out.xltype = xltypeMulti;
    rmx_out.val.array.lparray = rmx_cells_dyn;
    rmx_out.val.array.rows = (RW)count;
    rmx_out.val.array.columns = 7;
    return &rmx_out;
}

static LPXLOPER12 from_env(void)
{
    double applied_total = 0;
    rm_pressure_detail d;
    for (char **e = RMX_ENVIRON; e != NULL && *e != NULL; e++) {
        const char *eq = strchr(*e, '=');
        if (eq == NULL || strncmp(*e, "RICEMATH_PRESSURE_", 18) != 0) {
            continue;
        }
        int32_t applied = 0;
        memset(&d, 0, sizeof d);
        if (note(rm_pressure_settings_apply_env_var(rmx_block, *e, (size_t)(eq - *e), eq + 1, strlen(eq + 1),
                                                    &applied, &d), &d) != 0) {
            return fail_value();
        }
        applied_total += applied;
    }
    return give_number(applied_total);
}

static LPXLOPER12 from_file(const char *path)
{
    FILE *f = fopen(path, "rb");
    if (f == NULL) {
        return fail_value();
    }
    char *text = malloc(RMX_FILE_MAX + 1);
    size_t n = text ? fread(text, 1, RMX_FILE_MAX + 1, f) : 0;
    fclose(f);
    if (text == NULL || n > RMX_FILE_MAX) {
        free(text);
        return fail_value();
    }
    size_t pl = strlen(path);
    int env = pl >= 4 && strcmp(path + pl - 4, ".env") == 0;
    size_t applied = 0;
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    int32_t st = env ? rm_pressure_settings_apply_env_text(rmx_block, text, n, &applied, &d)
                     : rm_pressure_settings_apply_yaml(rmx_block, text, n, &applied, &d);
    free(text);
    return note(st, &d) != 0 ? fail_value() : give_number((double)applied);
}

LPXLOPER12 rmx_settings_invoke(int id, LPXLOPER12 *args, int n)
{
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    release();
    if (id < RMX_NUM_COUNT || id >= RMX_COUNT || n != rmx_table[id].nargs || !ensure_block()) {
        return fail_value();
    }
    char *text = NULL;
    LPXLOPER12 result;
    if (rmx_table[id].kinds[0] == 's') {
        text = from_xstr(args[0]);
        if (text == NULL) {
            return fail_value();
        }
    }
    size_t applied = 0;
    rm_pressure_measured m;
    double v = 0, sd = 0;
    switch (id) {
    case RMX_ID_settings_fingerprint: {
        uint64_t fingerprint = 0;
        char hex[17];
        if (note(rm_pressure_settings_fingerprint(rmx_block, &fingerprint, &d), &d)) {
            result = fail_value();
        } else {
            snprintf(hex, sizeof hex, "%016" PRIx64, fingerprint);
            result = give_text(hex);
        }
        break;
    }
    case RMX_ID_settings_validate:
        result = note(rm_pressure_settings_validate(rmx_block, &d), &d) ? fail_value() : give_number(1);
        break;
    case RMX_ID_settings_set_fraction:
        /* Integers through 2^53 convert exactly; the core checks denominator and key ranges. */
        if (args[1] == NULL || args[2] == NULL ||
            ((args[1]->xltype & 0xfff) != xltypeNum && (args[1]->xltype & 0xfff) != xltypeInt) ||
            ((args[2]->xltype & 0xfff) != xltypeNum && (args[2]->xltype & 0xfff) != xltypeInt) ||
            !number_arg(args[1], &v) || !number_arg(args[2], &sd) || !isfinite(v) || !isfinite(sd) ||
            floor(v) != v || floor(sd) != sd || fabs(v) > 0x1p53 || fabs(sd) > 0x1p53) {
            result = fail_value();
        } else {
            result = note(rm_pressure_settings_set_fraction(rmx_block, text, strlen(text), (int64_t)v,
                                                          (int64_t)sd, &d), &d) ? fail_value() : give_number(1);
        }
        break;
    case RMX_ID_settings_set_named: {
        char *set_key = from_xstr(args[1]);
        result = set_key == NULL ? fail_value()
                 : note(rm_pressure_settings_set_named(rmx_block, text, strlen(text), set_key, strlen(set_key), &d), &d)
                       ? fail_value() : give_number(1);
        free(set_key);
        break;
    }
    case RMX_ID_settings_default:
        result = note(rm_pressure_settings_default(rmx_block, rmx_block_size, &d), &d) ? fail_value()
                                                                                         : give_number(0);
        break;
    case RMX_ID_settings_set:
        if (!number_arg(args[1], &v) || !number_arg(args[2], &sd)) {
            result = fail_value();
        } else {
            /* the second number is the standard deviation of the key; for a key `name_sd` the value is it */
            result = note(rm_pressure_settings_set(rmx_block, text, strlen(text), v, sd, &d), &d) ? fail_value()
                                                                                                   : give_number(1);
        }
        break;
    case RMX_ID_settings_get:
        if (note(rm_pressure_settings_get(rmx_block, text, strlen(text), &m, &d), &d) != 0) {
            result = fail_value();
            break;
        }
        rmx_cells_dyn = calloc(2, sizeof *rmx_cells_dyn);
        if (rmx_cells_dyn == NULL) {
            result = fail_value();
            break;
        }
        rmx_cells_dyn[0].xltype = xltypeNum;
        rmx_cells_dyn[0].val.num = m.value;
        rmx_cells_dyn[1].xltype = xltypeNum;
        rmx_cells_dyn[1].val.num = m.std_dev;
        rmx_out.xltype = xltypeMulti;
        rmx_out.val.array.lparray = rmx_cells_dyn;
        rmx_out.val.array.rows = 1;
        rmx_out.val.array.columns = 2;
        result = &rmx_out;
        break;
    case RMX_ID_settings_apply_yaml:
        result = note(rm_pressure_settings_apply_yaml(rmx_block, text, strlen(text), &applied, &d), &d)
                     ? fail_value()
                     : give_number((double)applied);
        break;
    case RMX_ID_settings_apply_env_text:
        result = note(rm_pressure_settings_apply_env_text(rmx_block, text, strlen(text), &applied, &d), &d)
                     ? fail_value()
                     : give_number((double)applied);
        break;
    case RMX_ID_settings_from_file:
        result = from_file(text);
        break;
    case RMX_ID_settings_from_env:
        result = from_env();
        break;
    case RMX_ID_settings_yaml: {
        char *y = text_of(rm_pressure_settings_yaml);
        result = y ? give_text(y) : fail_value();
        free(y);
        break;
    }
    default:
        result = describe();
        break;
    }
    free(text);
    return result;
}
