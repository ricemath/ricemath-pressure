/* The core of the add-in. No Excel is needed: the host test calls rmx_invoke with its own values. */
#include <math.h>
#include <stddef.h>
#include <string.h>
#include <stdlib.h>

#include "ricemath_pressure.h"
#include "rmx.h"

#include "../generated/udf_adapters.h"
#include "../generated/udf_batch_adapters.h"

typedef int32_t (*rmx_adapter)(const double *a, double *o, rm_pressure_detail *d);

static const rmx_adapter rmx_adapters[RMX_SCALAR_COUNT] = {
#define RMX_UDF(n, ...) rmx_f_##n,
#include "udf_list.h"
#include "udf_u_list.h"
#undef RMX_UDF
};

typedef int32_t (*rmx_batch_adapter)(const double *, size_t, double *, rm_pressure_detail *);
static const rmx_batch_adapter rmx_batch_adapters[] = {
#define RMX_UDF(n, ...) rmx_b_##n,
#include "udf_b_list.h"
#undef RMX_UDF
};

const rmx_udf rmx_table[RMX_COUNT] = {
#define RMX_UDF(n, xl, na, kinds, no, an, on) {#n, xl, na, kinds, no, an, on},
#include "udf_list.h"
#include "udf_u_list.h"
#include "udf_b_list.h"
#include "udf_s_list.h"
#undef RMX_UDF
};

static XLOPER12 rmx_result;
static XLOPER12 rmx_cells[RMX_MAX_OUT];
static XLOPER12 *rmx_batch_cells;

static LPXLOPER12 rmx_error(int code)
{
    rmx_result.xltype = xltypeErr;
    rmx_result.val.err = code;
    return &rmx_result;
}

/* A number argument: a number or an integer. Anything else is #VALUE! (an Excel error is given back as it is). */
static int rmx_number(const XLOPER12 *x, double *out, int *err)
{
    if (x == NULL) {
        *err = xlerrValue;
        return 0;
    }
    switch (x->xltype & 0xfff) {
    case xltypeNum:
        *out = x->val.num;
        return 1;
    case xltypeInt:
        *out = (double)x->val.w;
        return 1;
    case xltypeErr:
        *err = x->val.err;
        return 0;
    default:
        *err = xlerrValue;
        return 0;
    }
}

/* Every input is a scalar or an array of the same shape; scalars are one-cell arrays. */
static LPXLOPER12 rmx_batch(int id, LPXLOPER12 *args, int n)
{
    if (n != rmx_table[id].nargs || n < 1 || args == NULL || args[0] == NULL) {
        return rmx_error(xlerrValue);
    }
    RW rows = 1;
    COL columns = 1;
    if ((args[0]->xltype & 0xfff) == xltypeMulti) {
        rows = args[0]->val.array.rows;
        columns = args[0]->val.array.columns;
    }
    if (rows < 1 || columns < 1 || (size_t)rows > SIZE_MAX / (size_t)columns) {
        return rmx_error(xlerrValue);
    }
    size_t count = (size_t)rows * (size_t)columns;
    if (count > SIZE_MAX / sizeof(XLOPER12) || count > SIZE_MAX / sizeof(double) / (size_t)(n + 1)) {
        return rmx_error(xlerrValue);
    }
    double *values = malloc(count * (size_t)(n + 1) * sizeof *values);
    if (values == NULL) {
        return rmx_error(xlerrValue);
    }
    int err = xlerrValue;
    for (int i = 0; i < n; i++) {
        const XLOPER12 *x = args[i];
        int multi = x && (x->xltype & 0xfff) == xltypeMulti;
        if (x == NULL || (multi && (x->val.array.rows != rows || x->val.array.columns != columns ||
                                   x->val.array.lparray == NULL)) || (!multi && count != 1)) {
            free(values);
            return rmx_error(xlerrValue);
        }
        for (size_t j = 0; j < count; j++) {
            if (!rmx_number(multi ? &x->val.array.lparray[j] : x, &values[(size_t)i * count + j], &err)) {
                free(values);
                return rmx_error(err);
            }
        }
    }
    double *out = values + (size_t)n * count;
    rm_pressure_detail detail;
    memset(&detail, 0, sizeof detail);
    int32_t status = rmx_batch_adapters[id - RMX_SCALAR_COUNT](values, count, out, &detail);
    if (status != RM_PRESSURE_OK) {
        free(values);
        return rmx_error(status == RM_PRESSURE_ERR_OUT_OF_RANGE || status == RM_PRESSURE_ERR_NOT_FINITE
                             ? xlerrNum : xlerrValue);
    }
    rmx_batch_cells = calloc(count, sizeof *rmx_batch_cells);
    if (rmx_batch_cells == NULL) {
        free(values);
        return rmx_error(xlerrValue);
    }
    for (size_t j = 0; j < count; j++) {
        rmx_batch_cells[j].xltype = xltypeNum;
        rmx_batch_cells[j].val.num = out[j];
    }
    free(values);
    rmx_result.xltype = xltypeMulti;
    rmx_result.val.array.lparray = rmx_batch_cells;
    rmx_result.val.array.rows = rows;
    rmx_result.val.array.columns = columns;
    return &rmx_result;
}

LPXLOPER12 rmx_invoke(int id, LPXLOPER12 *args, int n)
{
    free(rmx_batch_cells);
    rmx_batch_cells = NULL;
    if (id < 0 || id >= RMX_COUNT) {
        return rmx_error(xlerrValue);
    }
    if (id >= RMX_NUM_COUNT) {
        return rmx_settings_invoke(id, args, n);
    }
    if (id >= RMX_SCALAR_COUNT) {
        return rmx_batch(id, args, n);
    }
    const rmx_udf *u = &rmx_table[id];
    double a[RMX_MAX_ARGS];
    double o[RMX_MAX_OUT];
    int err = xlerrValue;
    if (n != u->nargs || n > RMX_MAX_ARGS || u->nout > RMX_MAX_OUT) {
        return rmx_error(xlerrValue);
    }
    for (int i = 0; i < n; i++) {
        if (!rmx_number(args[i], &a[i], &err)) {
            return rmx_error(err);
        }
        if (u->kinds[i] == 'i' && (!isfinite(a[i]) || a[i] != floor(a[i]) || fabs(a[i]) > 1e9)) {
            return rmx_error(isfinite(a[i]) ? xlerrValue : xlerrNum);
        }
    }
    memset(o, 0, sizeof o);
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    int32_t st = rmx_adapters[id](a, o, &d);
    if (st != RM_PRESSURE_OK) {
        /* A value out of its range or not finite is #NUM!. Each other status is a bad input: #VALUE!. */
        return rmx_error(st == RM_PRESSURE_ERR_OUT_OF_RANGE || st == RM_PRESSURE_ERR_NOT_FINITE ? xlerrNum
                                                                                                  : xlerrValue);
    }
    if (u->nout == 1) {
        rmx_result.xltype = xltypeNum;
        rmx_result.val.num = o[0];
        return &rmx_result;
    }
    for (int i = 0; i < u->nout; i++) {
        rmx_cells[i].xltype = xltypeNum;
        rmx_cells[i].val.num = o[i];
    }
    rmx_result.xltype = xltypeMulti;
    rmx_result.val.array.lparray = rmx_cells;
    rmx_result.val.array.rows = 1;
    rmx_result.val.array.columns = u->nout;
    return &rmx_result;
}

void rmx_type_text(int id, char *buf, size_t cap)
{
    size_t k = 0;
    if (cap == 0) {
        return;
    }
    for (int i = 0; i <= rmx_table[id].nargs && k + 1 < cap; i++) {
        buf[k++] = 'Q';
    }
    buf[k] = '\0';
}
