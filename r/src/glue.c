/* The .Call entry points of ricemathpressure. Hand-written glue: no formula and no settings parser is here;
 * the C library does both. Nothing here reads a file or the environment. */
#include <R.h>
#include <Rinternals.h>
#include <R_ext/Rdynload.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "glue.h"

static SEXP signal_fn = NULL;

SEXP rm_set_signal(SEXP fn) {
    if (signal_fn == NULL) R_PreserveObject(fn);
    signal_fn = fn;
    return R_NilValue;
}

/* Calls the R function that raises the condition of class ricemath_pressure_error. It does not return. */
static void fail(int code, const rm_pressure_detail *d, const char *argument, int row) {
    SEXP call = PROTECT(Rf_lang6(signal_fn, Rf_ScalarInteger(code),
        Rf_mkString(d && d->argument[0] ? d->argument : argument),
        Rf_mkString(d ? d->reason : ""), Rf_ScalarInteger(d ? (int)d->line : 0), Rf_ScalarInteger(row)));
    Rf_eval(call, R_GlobalEnv);
    UNPROTECT(1);
    Rf_error("ricemathpressure: error not signalled");
}

static const rm_function *find(const char *name) {
    for (int i = 0; i < rm_function_count; i++)
        if (strcmp(rm_functions[i].name, name) == 0) return &rm_functions[i];
    Rf_error("no function %s", name);
    return NULL;
}

static R_xlen_t len_of(SEXP list, int i) { return XLENGTH(VECTOR_ELT(list, i)); }

static const char *warn_name(int kind) {
    return kind == RM_PRESSURE_WARN_NEAR_LIMIT ? "near_limit" : kind == RM_PRESSURE_WARN_OUTSIDE_CALIBRATION ? "outside_calibration" : NULL;
}

/* rm_call(name, nums, ints, sds, correlation): vectors are recycled to the longest one. */
SEXP rm_call(SEXP sname, SEXP nums, SEXP ints, SEXP sds, SEXP corr) {
    const rm_function *f = find(CHAR(STRING_ELT(sname, 0)));
    int nd = f->nd, ni = f->ni, unc = sds != R_NilValue;
    R_xlen_t n = 1;
    int empty = 0;
    for (int i = 0; i < nd; i++) { R_xlen_t l = len_of(nums, i); if (l == 0) empty = 1; else if (l > n) n = l; }
    for (int i = 0; i < ni; i++) { R_xlen_t l = len_of(ints, i); if (l == 0) empty = 1; else if (l > n) n = l; }
    if (empty) n = 0;
    for (int i = 0; i < nd; i++) { R_xlen_t l = len_of(nums, i); if (l != 1 && l != n && n > 0) fail(13, NULL, f->argnames[i], 0); }
    int nout = unc ? f->nunc : f->nfields;
    SEXP out = PROTECT(Rf_allocVector(VECSXP, nout * (unc ? 3 : 1)));
    for (int j = 0; j < nout; j++) {
        if (unc) {
            SET_VECTOR_ELT(out, 3 * j, Rf_allocVector(REALSXP, n));
            SET_VECTOR_ELT(out, 3 * j + 1, Rf_allocVector(REALSXP, n));
            SET_VECTOR_ELT(out, 3 * j + 2, Rf_allocVector(STRSXP, n));
        } else {
            SET_VECTOR_ELT(out, j, Rf_allocVector(f->fields[j].kind == 'd' ? REALSXP : INTSXP, n));
        }
    }
    double *d = (double *)R_alloc(nd + 1, sizeof(double)), *s = (double *)R_alloc(nd + 1, sizeof(double));
    int *k = (int *)R_alloc(ni + 1, sizeof(int));
    char *buf = (char *)R_alloc(f->out_size > sizeof(rm_pressure_field) * (size_t)(f->nunc + 1) ? f->out_size : sizeof(rm_pressure_field) * (size_t)(f->nunc + 1), 1);
    double *grad = (double *)R_alloc((size_t)(nd + 1) * (size_t)(f->nunc + 1), sizeof(double));
    const double *c = corr == R_NilValue ? NULL : REAL(corr);
    if (c && XLENGTH(corr) != (R_xlen_t)nd * nd) fail(11, NULL, "correlation", 0);
    for (R_xlen_t r = 0; r < n; r++) {
        for (int i = 0; i < nd; i++) {
            SEXP v = VECTOR_ELT(nums, i);
            d[i] = REAL(v)[XLENGTH(v) == 1 ? 0 : r];
            if (unc) { SEXP w = VECTOR_ELT(sds, i); s[i] = REAL(w)[XLENGTH(w) == 1 ? 0 : r]; }
        }
        for (int i = 0; i < ni; i++) { SEXP v = VECTOR_ELT(ints, i); k[i] = INTEGER(v)[XLENGTH(v) == 1 ? 0 : r]; }
        rm_pressure_detail e;
        memset(&e, 0, sizeof e);
        memset(buf, 0, f->out_size);
        if (!unc) {
            int code = f->plain(d, k, buf, &e);
            if (code != 0) fail(code, &e, f->name, (int)r + 1);
            for (int j = 0; j < nout; j++) {
                const rm_field *fl = &f->fields[j];
                if (fl->kind == 'd') REAL(VECTOR_ELT(out, j))[r] = *(const double *)(buf + fl->offset);
                else INTEGER(VECTOR_ELT(out, j))[r] = *(const int32_t *)(buf + fl->offset);
            }
        } else {
            if (f->propagate == NULL) fail(12, NULL, f->name, 0);
            int code = f->propagate(d, s, c, k, buf, grad, &e);
            if (code != 0) fail(code, &e, f->name, (int)r + 1);
            for (int j = 0; j < nout; j++) {
                double value, sd;
                int wk;
                if (f->scalar) {
                    const rm_pressure_uncertain *u = (const rm_pressure_uncertain *)buf;
                    value = u->value; sd = u->std_dev; wk = u->warning_kind;
                } else {
                    const rm_pressure_field *u = (const rm_pressure_field *)buf + j;
                    if (u->status != 0) { rm_pressure_detail x; memset(&x, 0, sizeof x); fail(u->status, &x, f->unc[j], (int)r + 1); }
                    value = u->value; sd = u->std_dev; wk = u->warning_kind;
                }
                const char *w = warn_name(wk);
                REAL(VECTOR_ELT(out, 3 * j))[r] = value;
                REAL(VECTOR_ELT(out, 3 * j + 1))[r] = sd;
                SET_STRING_ELT(VECTOR_ELT(out, 3 * j + 2), r, w ? Rf_mkChar(w) : NA_STRING);
            }
        }
    }
    SEXP names = PROTECT(Rf_allocVector(STRSXP, nout * (unc ? 3 : 1)));
    for (int j = 0; j < nout; j++) {
        if (unc) {
            SET_STRING_ELT(names, 3 * j, Rf_mkChar("value"));
            SET_STRING_ELT(names, 3 * j + 1, Rf_mkChar("std_dev"));
            SET_STRING_ELT(names, 3 * j + 2, Rf_mkChar("warning"));
        } else {
            SET_STRING_ELT(names, j, Rf_mkChar(f->fields[j].name));
        }
    }
    Rf_setAttrib(out, R_NamesSymbol, names);
    SEXP info = PROTECT(Rf_allocVector(STRSXP, f->nunc));
    for (int j = 0; j < f->nunc; j++) SET_STRING_ELT(info, j, Rf_mkChar(f->unc[j]));
    Rf_setAttrib(out, Rf_install("outputs"), info);
    Rf_setAttrib(out, Rf_install("scalar"), Rf_ScalarLogical(f->scalar));
    UNPROTECT(3);
    return out;
}

/* ---- settings: a block is a raw vector; C works on an aligned copy (R may move or copy the vector) ---- */

static size_t block_size(void) {
    size_t size = 0;
    if (rm_pressure_settings_size(&size) != 0) Rf_error("settings size");
    return size;
}

static void *aligned(SEXP raw) {
    size_t size = block_size(), align = 0;
    rm_pressure_settings_align(&align);
    if ((size_t)XLENGTH(raw) != size) Rf_error("not a settings block");
    char *p = R_alloc(size + align, 1);
    char *a = p + ((align - ((uintptr_t)p % align)) % align);
    memcpy(a, RAW(raw), size);
    return a;
}

static SEXP wrap(const void *a) {
    SEXP r = PROTECT(Rf_allocVector(RAWSXP, (R_xlen_t)block_size()));
    memcpy(RAW(r), a, block_size());
    UNPROTECT(1);
    return r;
}

static void check(int code, const rm_pressure_detail *d, const char *key) {
    if (code != 0) fail(code, d, key, 0);
}

static const char *str(SEXP s) { return CHAR(STRING_ELT(s, 0)); }
static size_t slen(SEXP s) { return strlen(str(s)); }

SEXP rm_settings_new(void) {
    size_t size = block_size(), align = 0;
    rm_pressure_settings_align(&align);
    char *p = R_alloc(size + align, 1);
    char *a = p + ((align - ((uintptr_t)p % align)) % align);
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    check(rm_pressure_settings_default(a, size, &e), &e, "");
    return wrap(a);
}

SEXP rm_settings_get(SEXP raw, SEXP key) {
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    rm_pressure_measured m;
    check(rm_pressure_settings_get(aligned(raw), str(key), slen(key), &m, &e), &e, str(key));
    SEXP r = PROTECT(Rf_allocVector(REALSXP, 2));
    REAL(r)[0] = m.value; REAL(r)[1] = m.std_dev;
    UNPROTECT(1);
    return r;
}

SEXP rm_settings_set(SEXP raw, SEXP key, SEXP value, SEXP sd) {
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    void *a = aligned(raw);
    check(rm_pressure_settings_set(a, str(key), slen(key), Rf_asReal(value), Rf_asReal(sd), &e), &e, str(key));
    return wrap(a);
}

SEXP rm_settings_set_fraction(SEXP raw, SEXP key, SEXP num, SEXP den) {
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    void *a = aligned(raw);
    check(rm_pressure_settings_set_fraction(a, str(key), slen(key), (int64_t)Rf_asReal(num), (int64_t)Rf_asReal(den), &e), &e, str(key));
    return wrap(a);
}

SEXP rm_settings_set_named(SEXP raw, SEXP key, SEXP set) {
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    void *a = aligned(raw);
    check(rm_pressure_settings_set_named(a, str(key), slen(key), str(set), slen(set), &e), &e, str(key));
    return wrap(a);
}

/* kind 0: the text of a .yml file; kind 1: the text of a .env file. Gives list(block, applied). */
SEXP rm_settings_apply(SEXP raw, SEXP kind, SEXP text) {
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    void *a = aligned(raw);
    size_t applied = 0;
    int code = Rf_asInteger(kind) == 0
        ? rm_pressure_settings_apply_yaml(a, str(text), slen(text), &applied, &e)
        : rm_pressure_settings_apply_env_text(a, str(text), slen(text), &applied, &e);
    check(code, &e, "");
    SEXP r = PROTECT(Rf_allocVector(VECSXP, 2));
    SET_VECTOR_ELT(r, 0, wrap(a));
    SET_VECTOR_ELT(r, 1, Rf_ScalarInteger((int)applied));
    UNPROTECT(1);
    return r;
}

SEXP rm_settings_apply_env_var(SEXP raw, SEXP name, SEXP value) {
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    void *a = aligned(raw);
    int32_t applied = 0;
    check(rm_pressure_settings_apply_env_var(a, str(name), slen(name), str(value), slen(value), &applied, &e), &e, str(name));
    SEXP r = PROTECT(Rf_allocVector(VECSXP, 2));
    SET_VECTOR_ELT(r, 0, wrap(a));
    SET_VECTOR_ELT(r, 1, Rf_ScalarInteger(applied));
    UNPROTECT(1);
    return r;
}

SEXP rm_settings_yaml(SEXP raw) {
    void *a = aligned(raw);
    size_t cap = 8192, needed = 0;
    for (;;) {
        char *buf = R_alloc(cap, 1);
        rm_pressure_detail e; memset(&e, 0, sizeof e);
        int code = rm_pressure_settings_yaml(a, buf, cap, &needed, &e);
        if (code == 0) return Rf_ScalarString(Rf_mkCharCE(buf, CE_UTF8));
        if (code != RM_PRESSURE_ERR_BUFFER_TOO_SMALL) fail(code, &e, "", 0);
        cap = needed + 1 > cap * 2 ? needed + 1 : cap * 2;
    }
}

SEXP rm_settings_fingerprint(SEXP raw) {
    rm_pressure_detail e; memset(&e, 0, sizeof e);
    uint64_t v = 0;
    check(rm_pressure_settings_fingerprint(aligned(raw), &v, &e), &e, "");
    char text[32];
    snprintf(text, sizeof text, "%016llx", (unsigned long long)v);
    return Rf_mkString(text);
}

static const R_CallMethodDef calls[] = {
    {"rm_set_signal", (DL_FUNC)&rm_set_signal, 1},
    {"rm_call", (DL_FUNC)&rm_call, 5},
    {"rm_settings_new", (DL_FUNC)&rm_settings_new, 0},
    {"rm_settings_get", (DL_FUNC)&rm_settings_get, 2},
    {"rm_settings_set", (DL_FUNC)&rm_settings_set, 4},
    {"rm_settings_set_fraction", (DL_FUNC)&rm_settings_set_fraction, 4},
    {"rm_settings_set_named", (DL_FUNC)&rm_settings_set_named, 3},
    {"rm_settings_apply", (DL_FUNC)&rm_settings_apply, 3},
    {"rm_settings_apply_env_var", (DL_FUNC)&rm_settings_apply_env_var, 3},
    {"rm_settings_yaml", (DL_FUNC)&rm_settings_yaml, 1},
    {"rm_settings_fingerprint", (DL_FUNC)&rm_settings_fingerprint, 1},
    {NULL, NULL, 0}
};

void R_init_ricemathpressure(DllInfo *dll) {
    R_registerRoutines(dll, NULL, calls, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
}
