/* Host test of the Excel add-in core. Usage: replay <repository root> [--registration]
   It replays tests/data/*.tsv through rmx_invoke (the code of the add-in), checks the uncertain forms against
   the reference gradients, calls each function with a bad input, and reads the C header for the coverage. */
#include <ctype.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rmx.h"

static int failures = 0;
static int checks = 0;
static char root[512];

static void fail(const char *fmt, const char *a, const char *b)
{
    failures++;
    fprintf(stderr, "FAIL ");
    fprintf(stderr, fmt, a, b);
    fprintf(stderr, "\n");
}

static char *slurp(const char *rel)
{
    char path[1024];
    snprintf(path, sizeof path, "%s/%s", root, rel);
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "cannot read %s\n", path);
        exit(2);
    }
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *t = malloc((size_t)n + 1);
    if (fread(t, 1, (size_t)n, f) != (size_t)n) {
        exit(2);
    }
    t[n] = 0;
    fclose(f);
    return t;
}

static int find_id(const char *c_name)
{
    for (int i = 0; i < RMX_COUNT; i++) {
        if (strcmp(rmx_table[i].c_name, c_name) == 0) {
            return i;
        }
    }
    return -1;
}

static char *header;

/* The value of an option such as "closed" for the argument `arg`, read from the C header. */
static int option_value(const char *arg, const char *option, int *out)
{
    static const char *groups[][2] = {{"shape", "SHAPE"}, {"ends", "ENDS"}, {"edge", "COVER_EDGE"},
                                      {"criterion", "CRITERION"}};
    for (size_t g = 0; g < 4; g++) {
        if (strcmp(groups[g][0], arg) != 0) {
            continue;
        }
        char want[128], up[64];
        size_t i = 0;
        for (; option[i] && i < 63; i++) {
            up[i] = (char)toupper((unsigned char)option[i]);
        }
        up[i] = 0;
        snprintf(want, sizeof want, "#define RM_PRESSURE_%s_%s ", groups[g][1], up);
        char *p = strstr(header, want);
        if (!p) {
            return 0;
        }
        *out = atoi(p + strlen(want));
        return 1;
    }
    return 0;
}

static int split(char *s, char sep, char **parts, int max)
{
    int n = 0;
    parts[n++] = s;
    for (; *s && n < max; s++) {
        if (*s == sep) {
            *s = 0;
            parts[n++] = s + 1;
        }
    }
    return n;
}

static XLOPER12 cells[RMX_MAX_ARGS];
static LPXLOPER12 ptrs[RMX_MAX_ARGS];

static LPXLOPER12 call(int id, const double *a, int n)
{
    for (int i = 0; i < n; i++) {
        cells[i].xltype = xltypeNum;
        cells[i].val.num = a[i];
        ptrs[i] = &cells[i];
    }
    return rmx_invoke(id, ptrs, n);
}

static int close_to(double got, double want, double rel)
{
    return fabs(got - want) <= rel * fabs(want) + 1e-9 * (fabs(want) < 1e-6 ? 1.0 : 0.0) + 1e-300;
}

static int out_index(int id, const char *name)
{
    char names[256];
    char *parts[RMX_MAX_OUT];
    strncpy(names, rmx_table[id].out_names, sizeof names - 1);
    names[sizeof names - 1] = 0;
    int n = split(names, ',', parts, RMX_MAX_OUT);
    if (n == 1) {
        return 0;
    }
    for (int i = 0; i < n; i++) {
        if (strcmp(parts[i], name) == 0) {
            return i;
        }
    }
    return -1;
}

static double cell_value(LPXLOPER12 r, int index)
{
    return r->xltype == xltypeMulti ? r->val.array.lparray[index].val.num : r->val.num;
}

/* Builds the Excel arguments of the plain form from a data row. Returns the count or -1. */
static int build_args(int id, char *inputs, char *option, double *a, double *dvals, int *nd)
{
    char arg_names[256];
    char *an[RMX_MAX_ARGS], *in[RMX_MAX_ARGS], *op[8];
    strncpy(arg_names, rmx_table[id].arg_names, sizeof arg_names - 1);
    arg_names[sizeof arg_names - 1] = 0;
    int nargs = split(arg_names, ',', an, RMX_MAX_ARGS);
    int nin = split(inputs, ';', in, RMX_MAX_ARGS);
    int nop = strcmp(option, "-") == 0 ? 0 : split(option, ':', op, 8);
    int di = 0, oi = 0;
    for (int i = 0; i < nargs; i++) {
        if (rmx_table[id].kinds[i] == 'i') {
            int v;
            if (oi >= nop || !option_value(an[i], op[oi++], &v)) {
                return -1;
            }
            a[i] = v;
        } else {
            if (di >= nin) {
                return -1;
            }
            a[i] = strtod(in[di], NULL);
            dvals[di++] = a[i];
        }
    }
    *nd = di;
    return nargs;
}

static void replay_file(const char *file)
{
    char rel[128];
    snprintf(rel, sizeof rel, "tests/data/%s.tsv", file);
    char *text = slurp(rel);
    char *save;
    int lineno = 0;
    for (char *line = strtok_r(text, "\n", &save); line; line = strtok_r(NULL, "\n", &save)) {
        if (lineno++ == 0 || !*line) {
            continue;
        }
        char *c[8];
        char copy[8192];
        strncpy(copy, line, sizeof copy - 1);
        copy[sizeof copy - 1] = 0;
        if (split(copy, '\t', c, 7) < 6) {
            continue;
        }
        char id_name[160];
        snprintf(id_name, sizeof id_name, "%s", c[0]);
        int id = find_id(id_name);
        if (id < 0) {
            continue; /* the coverage test lists each function that has no form */
        }
        double a[RMX_MAX_ARGS], dv[RMX_MAX_ARGS];
        int nd = 0;
        char inputs[4096], option[160];
        snprintf(inputs, sizeof inputs, "%s", c[3]);
        snprintf(option, sizeof option, "%s", c[2]);
        int n = build_args(id, inputs, option, a, dv, &nd);
        if (n < 0) {
            fail("%s %s: arguments of the row", c[0], c[1]);
            continue;
        }
        int k = out_index(id, c[4]);
        LPXLOPER12 r = call(id, a, n);
        checks++;
        if (k < 0 || (r->xltype != xltypeNum && r->xltype != xltypeMulti)) {
            fail("%s %s: no result", c[0], c[1]);
            continue;
        }
        double want = strtod(c[5], NULL), got = cell_value(r, k);
        if (!close_to(got, want, 1e-9)) {
            char b[64];
            snprintf(b, sizeof b, "%.17g (want %.17g)", got, want);
            fail("%s: %s", c[0], b);
        }
        /* The uncertain form: standard deviation 0 gives the same value; with the reference gradient it gives
           the root of the sum of squares. */
        char uname[200];
        snprintf(uname, sizeof uname, "%s_u", c[0]);
        int uid = find_id(uname);
        if (uid < 0 || rmx_table[id].nout != 1 || c[6] == NULL || !*c[6]) {
            continue;
        }
        char grad[4096];
        snprintf(grad, sizeof grad, "%s", c[6]);
        char *g[RMX_MAX_ARGS];
        int ng = split(grad, ';', g, RMX_MAX_ARGS);
        double u[RMX_MAX_ARGS];
        double sum = 0;
        int ui = 0, di = 0;
        for (int i = 0; i < n; i++) {
            if (rmx_table[id].kinds[i] == 'i') {
                u[ui++] = a[i];
            } else {
                double sd = 1e-6 * fabs(dv[di]);
                u[ui++] = dv[di];
                u[ui++] = sd;
                if (di < ng) {
                    double gi = strtod(g[di], NULL) * sd;
                    sum += gi * gi;
                }
                di++;
            }
        }
        if (ng != nd) {
            continue;
        }
        r = call(uid, u, ui);
        checks++;
        if (r->xltype != xltypeMulti) {
            fail("%s: uncertain form gave no result", uname, "");
        } else if (!close_to(r->val.array.lparray[0].val.num, want, 1e-9)) {
            fail("%s: uncertain value differs (%s)", uname, c[1]);
        } else if (!close_to(r->val.array.lparray[1].val.num, sqrt(sum), 1e-3)) {
            char b[96];
            snprintf(b, sizeof b, "%.10g, want %.10g, case %s", r->val.array.lparray[1].val.num, sqrt(sum), c[1]);
            fail("%s: std dev %s", uname, b);
        }
    }
    free(text);
}

static int is_error(LPXLOPER12 r, int code)
{
    return r->xltype == xltypeErr && r->val.err == code;
}

static void bad_inputs(void)
{
    for (int id = 0; id < RMX_COUNT; id++) {
        double a[RMX_MAX_ARGS];
        int n = rmx_table[id].nargs;
        for (int i = 0; i < n; i++) {
            a[i] = rmx_table[id].kinds[i] == 'i' ? 0 : 1;
        }
        a[0] = NAN;
        checks++;
        if (!is_error(call(id, a, n), xlerrNum)) {
            fail("%s: NaN input is not #NUM!", rmx_table[id].c_name, "");
        }
        /* a text argument is #VALUE! */
        for (int i = 0; i < n; i++) {
            a[i] = 1;
        }
        call(id, a, n);
        static XCHAR text[3] = {1, 'x', 0};
        cells[0].xltype = xltypeStr;
        cells[0].val.str = text;
        checks++;
        if (!is_error(rmx_invoke(id, ptrs, n), xlerrValue)) {
            fail("%s: text input is not #VALUE!", rmx_table[id].c_name, "");
        }
        checks++;
        if (!is_error(rmx_invoke(id, ptrs, n + 1), xlerrValue)) {
            fail("%s: a wrong argument count is not #VALUE!", rmx_table[id].c_name, "");
        }
    }
}

/* Coverage: each function of the header that has a plain or `_u` form for numbers is in the list. */
static void coverage(void)
{
    int seen = 0;
    for (char *p = header; (p = strstr(p, "\nint32_t rm_pressure_")) != NULL; p++) {
        char name[160];
        p += strlen("\nint32_t rm_pressure_");
        size_t n = strcspn(p, "(");
        if (n >= sizeof name) {
            continue;
        }
        memcpy(name, p, n);
        name[n] = 0;
        size_t eol = strcspn(p, "\n");
        char sig[2048];
        snprintf(sig, sizeof sig, "%.*s", (int)(eol < sizeof sig - 1 ? eol : sizeof sig - 1), p);
        if (strncmp(name, "settings_", 9) == 0 || (n > 6 && strcmp(name + n - 6, "_batch") == 0) ||
            (n > 10 && strcmp(name + n - 10, "_propagate") == 0)) {
            continue; /* named as open in the README: settings, batch and propagate forms */
        }
        int ok = strstr(sig, "double *out") || strstr(sig, "rm_pressure_uncertain *out") ||
                 (strstr(sig, " *out,") && !strstr(sig, "rm_pressure_budget"));
        if (!ok) {
            continue;
        }
        seen++;
        checks++;
        if (find_id(name) < 0) {
            fail("coverage: the header function %s is not in the add-in", name, "");
        }
    }
    checks++;
    if (seen == 0) {
        fail("coverage: no function found in the header%s%s", "", "");
    }
    printf("coverage: %d header functions, %d add-in functions\n", seen, (int)RMX_COUNT);
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        fprintf(stderr, "usage: replay <repository root> [--registration]\n");
        return 2;
    }
    snprintf(root, sizeof root, "%s", argv[1]);
    if (argc > 2 && strcmp(argv[2], "--registration") == 0) {
        for (int id = 0; id < RMX_COUNT; id++) {
            char types[RMX_MAX_ARGS + 2];
            rmx_type_text(id, types, sizeof types);
            printf("rmx_x_%s\t%s\t%s\t%s\n", rmx_table[id].c_name, types, rmx_table[id].excel_name,
                   rmx_table[id].arg_names);
        }
        return 0;
    }
    header = slurp("capi/include/ricemath_pressure.h");
    static const char *files[] = {"cylinder", "thickness", "external", "piping"};
    for (size_t i = 0; i < 4; i++) {
        replay_file(files[i]);
    }
    bad_inputs();
    coverage();
    printf("excel-xll host test: %d checks, %d failures\n", checks, failures);
    return failures ? 1 : 0;
}
