/* The core of the add-in: it converts Excel values, calls the C library and builds the result. */
#ifndef RMX_H
#define RMX_H

#include "xlcall.h"

#if defined(_WIN32)
#define RMX_EXPORT __declspec(dllexport)
#define RMX_CALL __stdcall
#else
#define RMX_EXPORT
#define RMX_CALL
#endif

enum rmx_id {
#define RMX_UDF(n, ...) RMX_ID_##n,
#include "udf_list.h"
#include "udf_u_list.h"
#include "udf_b_list.h"
#undef RMX_UDF
#define RMX_UDF(n, ...) RMX_ID_##n,
#include "udf_s_list.h"
#undef RMX_UDF
    RMX_COUNT
};

/* The numeric functions come first, then the settings functions. */
#define RMX_NUM_COUNT RMX_ID_settings_default
enum {
    RMX_SCALAR_COUNT = 0
#define RMX_UDF(...) + 1
#include "udf_list.h"
#include "udf_u_list.h"
#undef RMX_UDF
};

#define RMX_MAX_ARGS 32
#define RMX_MAX_OUT 16

typedef struct rmx_udf {
    const char *c_name;
    const char *excel_name;
    int nargs;
    const char *kinds;
    int nout;
    const char *arg_names;
    const char *out_names;
} rmx_udf;

extern const rmx_udf rmx_table[RMX_COUNT];

/* Calls function `id` with `n` Excel values. The result stays valid until the next call. */
LPXLOPER12 rmx_invoke(int id, LPXLOPER12 *args, int n);

/* The settings functions (rmx_settings.c): `id` is from RMX_NUM_COUNT up. */
LPXLOPER12 rmx_settings_invoke(int id, LPXLOPER12 *args, int n);

/* The kind and the line of the last settings error (0 and 0 after a call that worked). */
void rmx_settings_last_error(int32_t *kind, uint32_t *line);

/* Writes the type text of the registration of function `id` (one Q for the result and one for each argument). */
void rmx_type_text(int id, char *buf, size_t cap);

#endif
