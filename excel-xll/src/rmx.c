/* The core of the add-in. No Excel is needed: the host test calls rmx_invoke with its own values. */
#include <math.h>
#include <stddef.h>
#include <string.h>

#include "ricemath_pressure.h"
#include "rmx.h"

#include "../generated/udf_adapters.h"

typedef int32_t (*rmx_adapter)(const double *a, double *o, rm_pressure_detail *d);

static const rmx_adapter rmx_adapters[RMX_NUM_COUNT] = {
#define RMX_UDF(n, ...) rmx_f_##n,
#include "udf_list.h"
#include "udf_u_list.h"
#undef RMX_UDF
};

const rmx_udf rmx_table[RMX_COUNT] = {
#define RMX_UDF(n, xl, na, kinds, no, an, on) {#n, xl, na, kinds, no, an, on},
#include "udf_list.h"
#include "udf_u_list.h"
#include "udf_s_list.h"
#undef RMX_UDF
};

static XLOPER12 rmx_result;
static XLOPER12 rmx_cells[RMX_MAX_OUT];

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

LPXLOPER12 rmx_invoke(int id, LPXLOPER12 *args, int n)
{
    if (id < 0 || id >= RMX_COUNT) {
        return rmx_error(xlerrValue);
    }
    if (id >= RMX_NUM_COUNT) {
        return rmx_settings_invoke(id, args, n);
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
