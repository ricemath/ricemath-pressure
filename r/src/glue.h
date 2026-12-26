/* Types shared by glue.c and the generated functions.c. */
#ifndef RM_GLUE_H
#define RM_GLUE_H
#include <stddef.h>
#include "ricemath_pressure.h"

typedef struct { const char *name; char kind; size_t offset; } rm_field;

typedef struct {
    const char *name;
    int nd;            /* number of double arguments */
    int ni;            /* number of integer (enum) arguments */
    int scalar;        /* 1: the output is one double */
    int nfields;
    const rm_field *fields;
    int nunc;          /* number of outputs of the uncertain form */
    const char *const *unc;
    const char *const *argnames;  /* doubles and integers in the order of the C call */
    size_t out_size;
    int (*plain)(const double *, const int *, void *, rm_pressure_detail *);
    int (*propagate)(const double *, const double *, const double *, const int *, void *, double *, rm_pressure_detail *);
} rm_function;

extern const rm_function rm_functions[];
extern const int rm_function_count;
#endif
