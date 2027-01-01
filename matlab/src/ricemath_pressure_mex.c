/* The MEX gateway of the MATLAB package: one entry point over the C library of capi/.
 * It holds no formula. The table of calls is matlab/generated/functions_table.h (tools/gen_matlab.py).
 * Calls (the first argument is the name of the call):
 *   [status, out, bad, argument, reason] = mex('call', name, A)          A: nargs x N, out: nout x N
 *   [status, o, warnings, grad, argument, reason] = mex('propagate', name, v, sd, C, e)
 *   [status, block, result, argument, reason, line] = mex('settings', op, block, s1, s2, v1, v2)
 */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "mex.h"
#include "ricemath_pressure.h"
#include "../generated/functions_table.h"

static const entry *find(const char *name) {
    for (const entry *e = TABLE; e->name; e++) {
        if (strcmp(e->name, name) == 0) return e;
    }
    mexErrMsgIdAndTxt("ricemath:pressure:internal", "unknown call: %s", name);
    return 0;
}

static char *text(const mxArray *a) {
    if (!mxIsChar(a) && mxGetNumberOfElements(a) != 0) mexErrMsgIdAndTxt("ricemath:pressure:internal", "text expected");
    return mxArrayToString(a);
}

static mxArray *scalar(double v) { return mxCreateDoubleScalar(v); }

static void put_detail(mxArray **plhs, int ia, int ir, const rm_pressure_detail *d, int32_t status) {
    plhs[ia] = mxCreateString(status ? d->argument : "");
    plhs[ir] = mxCreateString(status ? d->reason : "");
}

static void do_call(int nlhs, mxArray **plhs, const mxArray **prhs) {
    char *name = text(prhs[1]);
    const entry *e = find(name);
    mxFree(name);
    size_t n = mxGetN(prhs[2]);
    if ((int)mxGetM(prhs[2]) != e->nargs) mexErrMsgIdAndTxt("ricemath:pressure:internal", "wrong argument count");
    const double *a = mxGetPr(prhs[2]);
    plhs[1] = mxCreateDoubleMatrix(e->nout, n, mxREAL);
    double *o = mxGetPr(plhs[1]);
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    int32_t status = 0;
    size_t bad = 0;
    for (size_t j = 0; j < n && status == 0; j++) {
        status = e->f(a + (size_t)e->nargs * j, o + (size_t)e->nout * j, &d);
        if (status) bad = j + 1;
    }
    plhs[0] = scalar(status);
    plhs[2] = scalar((double)bad);
    put_detail(plhs, 3, 4, &d, status);
    (void)nlhs;
}

static void do_propagate(int nlhs, mxArray **plhs, const mxArray **prhs) {
    char *name = text(prhs[1]);
    const entry *e = find(name);
    mxFree(name);
    if (!e->g) mexErrMsgIdAndTxt("ricemath:pressure:unavailable", "no uncertain form");
    int nv = e->nvals, nf = e->nfields;
    double *c = 0, *cm = mxGetPr(prhs[4]);
    double *grad = mxCalloc((size_t)nf * nv, sizeof(double));
    double *o = mxCalloc((size_t)nf * 3, sizeof(double));
    char (*w)[48] = mxCalloc((size_t)nf, 48);
    if ((int)mxGetNumberOfElements(prhs[2]) != nv || (int)mxGetNumberOfElements(prhs[3]) != nv)
        mexErrMsgIdAndTxt("ricemath:pressure:bad_std_dev", "std_dev: one value for each float argument");
    if (mxGetNumberOfElements(prhs[4]) > 0) {
        if ((int)mxGetM(prhs[4]) != nv || (int)mxGetN(prhs[4]) != nv)
            mexErrMsgIdAndTxt("ricemath:pressure:bad_correlation", "correlation: a square matrix of the size of the float arguments");
        c = mxCalloc((size_t)nv * nv, sizeof(double));
        for (int i = 0; i < nv; i++)
            for (int j = 0; j < nv; j++) c[i * nv + j] = cm[i + j * nv];
    }
    double ev[8] = {0};
    const double *ep = mxGetPr(prhs[5]);
    for (int i = 0; i < e->nenum && i < 8; i++) ev[i] = ep[i];
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    int32_t status = e->g(mxGetPr(prhs[2]), mxGetPr(prhs[3]), c, ev, o, w, grad, &d);
    plhs[0] = scalar(status);
    plhs[1] = mxCreateDoubleMatrix(nf, 3, mxREAL);
    plhs[2] = mxCreateCellMatrix(nf, 1);
    plhs[3] = mxCreateDoubleMatrix(nf, nv, mxREAL);
    for (int k = 0; k < nf; k++) {
        for (int j = 0; j < 3; j++) mxGetPr(plhs[1])[k + j * nf] = o[3 * k + j];
        for (int j = 0; j < nv; j++) mxGetPr(plhs[3])[k + j * nf] = grad[k * nv + j];
        w[k][47] = 0;
        mxSetCell(plhs[2], k, mxCreateString(w[k]));
    }
    put_detail(plhs, 4, 5, &d, status);
    (void)nlhs;
}

/* Calls that give text twice: the first call asks for the size. */
static mxArray *get_text(int info, const void *settings, size_t index, int32_t field, rm_pressure_detail *d, int32_t *status) {
    size_t needed = 0;
    char *buf;
    for (int pass = 0; pass < 2; pass++) {
        size_t cap = pass ? needed : 0;
        buf = pass ? mxCalloc(needed + 1, 1) : 0;
        *status = info ? rm_pressure_settings_info(index, field, buf, cap, &needed, d)
                       : rm_pressure_settings_yaml(settings, buf, cap, &needed, d);
        if (*status != 0 && *status != RM_PRESSURE_ERR_BUFFER_TOO_SMALL) return mxCreateString("");
        if (pass == 0) *status = 0;
    }
    return mxCreateString(buf);
}

static void do_settings(int nlhs, mxArray **plhs, const mxArray **prhs) {
    char *op = text(prhs[1]);
    char *s1 = text(prhs[3]);
    char *s2 = text(prhs[4]);
    double v1 = mxGetScalar(prhs[5]), v2 = mxGetScalar(prhs[6]);
    size_t size = 0, align = 0;
    rm_pressure_settings_size(&size);
    rm_pressure_settings_align(&align);
    void *block = mxCalloc(size + 64, 1);
    rm_pressure_detail d;
    memset(&d, 0, sizeof d);
    int32_t status = 0;
    mxArray *result = mxCreateDoubleMatrix(0, 0, mxREAL);
    size_t l1 = strlen(s1), l2 = strlen(s2), applied = 0;
    if (strcmp(op, "default") == 0) {
        status = rm_pressure_settings_default(block, size, &d);
    } else {
        if (mxGetNumberOfElements(prhs[2]) != size) mexErrMsgIdAndTxt("ricemath:pressure:internal", "a settings block has a wrong size");
        memcpy(block, mxGetData(prhs[2]), size);
        if (strcmp(op, "get") == 0) {
            rm_pressure_measured m;
            status = rm_pressure_settings_get(block, s1, l1, &m, &d);
            result = mxCreateDoubleMatrix(1, 2, mxREAL);
            mxGetPr(result)[0] = m.value;
            mxGetPr(result)[1] = m.std_dev;
        } else if (strcmp(op, "set") == 0) {
            status = rm_pressure_settings_set(block, s1, l1, v1, v2, &d);
        } else if (strcmp(op, "set_fraction") == 0) {
            if (!mxIsInt64(prhs[5]) || mxGetNumberOfElements(prhs[5]) != 1 ||
                !mxIsInt64(prhs[6]) || mxGetNumberOfElements(prhs[6]) != 1)
                mexErrMsgIdAndTxt("ricemath:pressure:bad_call", "num and den must be scalar int64 values");
            int64_t num = *(const int64_t *)mxGetData(prhs[5]);
            int64_t den = *(const int64_t *)mxGetData(prhs[6]);
            status = rm_pressure_settings_set_fraction(block, s1, l1, num, den, &d);
        } else if (strcmp(op, "set_named") == 0) {
            status = rm_pressure_settings_set_named(block, s1, l1, s2, l2, &d);
        } else if (strcmp(op, "apply_yaml") == 0 || strcmp(op, "apply_env_text") == 0) {
            status = strcmp(op, "apply_yaml") == 0 ? rm_pressure_settings_apply_yaml(block, s1, l1, &applied, &d)
                                                   : rm_pressure_settings_apply_env_text(block, s1, l1, &applied, &d);
            result = scalar((double)applied);
        } else if (strcmp(op, "apply_env_var") == 0) {
            int32_t ap = 0;
            status = rm_pressure_settings_apply_env_var(block, s1, l1, s2, l2, &ap, &d);
            result = scalar(ap);
        } else if (strcmp(op, "yaml") == 0) {
            result = get_text(0, block, 0, 0, &d, &status);
        } else if (strcmp(op, "fingerprint") == 0) {
            uint64_t f = 0;
            char b[32];
            status = rm_pressure_settings_fingerprint(block, &f, &d);
            snprintf(b, sizeof b, "%016llx", (unsigned long long)f);
            result = mxCreateString(b);
        } else if (strcmp(op, "validate") == 0) {
            status = rm_pressure_settings_validate(block, &d);
        } else if (strcmp(op, "info_count") == 0) {
            size_t n = 0;
            status = rm_pressure_settings_info_count(&n);
            result = scalar((double)n);
        } else if (strcmp(op, "info") == 0) {
            result = get_text(1, 0, (size_t)v1, (int32_t)v2, &d, &status);
        } else {
            mexErrMsgIdAndTxt("ricemath:pressure:internal", "unknown settings call: %s", op);
        }
    }
    plhs[0] = scalar(status);
    plhs[1] = mxCreateNumericMatrix(1, size, mxUINT8_CLASS, mxREAL);
    memcpy(mxGetData(plhs[1]), block, size);
    plhs[2] = result;
    put_detail(plhs, 3, 4, &d, status);
    plhs[5] = scalar(d.line);
    mxFree(op);
    mxFree(s1);
    mxFree(s2);
    (void)nlhs;
}

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[]) {
    if (nrhs < 1 || !mxIsChar(prhs[0])) mexErrMsgIdAndTxt("ricemath:pressure:internal", "the name of a call is needed");
    char *kind = mxArrayToString(prhs[0]);
    if (strcmp(kind, "call") == 0 && nrhs == 3) do_call(nlhs, plhs, prhs);
    else if (strcmp(kind, "propagate") == 0 && nrhs == 6) do_propagate(nlhs, plhs, prhs);
    else if (strcmp(kind, "settings") == 0 && nrhs == 7) do_settings(nlhs, plhs, prhs);
    else mexErrMsgIdAndTxt("ricemath:pressure:internal", "unknown call or wrong argument count");
    mxFree(kind);
}
