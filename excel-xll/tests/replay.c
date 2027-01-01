/* Host test of the Excel add-in core. Usage: replay <repository root> [--registration]
   It replays the TSV files of tests/data through rmx_invoke (the code of the add-in), checks the uncertain forms against
   the reference gradients, calls each function with a bad input, and reads the C header for the coverage. */
#define _POSIX_C_SOURCE 200809L
#include <ctype.h>
#include <math.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rmx.h"
#include "ricemath_pressure.h"

static int failures = 0;
static void checks_add(void);
static int checks = 0;
static int batch_seen[RMX_COUNT];
static double batch_max_relative_error;
static char root[512];
static void checks_add(void)
{
    checks++;
}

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
        char prefix[96], low[64];
        size_t i = 0;
        for (; option[i] && i < 63; i++) {
            low[i] = (char)tolower((unsigned char)option[i]);
        }
        low[i] = 0;
        snprintf(prefix, sizeof prefix, "#define RM_PRESSURE_%s_", groups[g][1]);
        int found = 0;
        for (char *p = header; (p = strstr(p, prefix)) != NULL; p += strlen(prefix)) {
            char suffix[64];
            char *q = p + strlen(prefix);
            size_t n = strcspn(q, " ");
            if (n >= sizeof suffix) {
                continue;
            }
            for (size_t k = 0; k < n; k++) {
                suffix[k] = (char)tolower((unsigned char)q[k]);
            }
            suffix[n] = 0;
            /* the name of the option is the whole suffix, or its first words */
            size_t ol = strlen(low);
            if (strcmp(suffix, low) == 0 || (strncmp(suffix, low, ol) == 0 && suffix[ol] == '_') ||
                (strstr(suffix, low) != NULL && !found)) {
                *out = atoi(q + n + 1);
                found = 1;
                if (strcmp(suffix, low) == 0) {
                    break;
                }
            }
        }
        if (!found) {
            return 0;
        }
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

static double scale = 1;

static int close_to(double got, double want, double rel)
{
    return fabs(got - want) <= rel * fabs(want) + 1e-12 * scale;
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

/* Given oracle inputs, each batch repeats the scalar bits and the oracle value in both orientations. */
static void replay_batch(const char *name, const double *a, int n, double want, double scalar)
{
    char batch[200];
    snprintf(batch, sizeof batch, "%s_batch", name);
    int id = find_id(batch);
    if (id < 0) {
        return; /* Only the eight batch functions in the C header have a batch entry. */
    }
    batch_seen[id] = 1;
    XLOPER12 ranges[RMX_MAX_ARGS], values[RMX_MAX_ARGS][4];
    LPXLOPER12 args[RMX_MAX_ARGS];
    for (int i = 0; i < n; i++) {
        ranges[i].xltype = xltypeMulti;
        ranges[i].val.array.lparray = values[i];
        args[i] = &ranges[i];
        for (int j = 0; j < 4; j++) {
            values[i][j].xltype = xltypeNum;
            values[i][j].val.num = a[i];
        }
    }
    for (int shape = 0; shape < 3; shape++) {
        for (int i = 0; i < n; i++) {
            ranges[i].val.array.rows = shape == 0 ? 1 : shape == 1 ? 4 : 2;
            ranges[i].val.array.columns = shape == 0 ? 4 : shape == 1 ? 1 : 2;
        }
        LPXLOPER12 r = rmx_invoke(id, args, n);
        checks++;
        if (r->xltype != xltypeMulti || r->val.array.rows != ranges[0].val.array.rows ||
            r->val.array.columns != ranges[0].val.array.columns) {
            fail("%s: batch shape differs%s", batch, "");
            continue;
        }
        for (int j = 0; j < 4; j++) {
            double got = r->val.array.lparray[j].val.num;
            if (want != 0) {
                batch_max_relative_error = fmax(batch_max_relative_error, fabs((got - want) / want));
            }
            checks++;
            if (memcmp(&got, &scalar, sizeof got) != 0 || !close_to(got, want, 1e-9)) {
                fail("%s: batch differs from scalar or oracle%s", batch, "");
            }
        }
    }
    /* Different inputs in each cell detect transposed or interleaved adapter storage. */
    double expected[4], varied[RMX_MAX_ARGS];
    memcpy(varied, a, (size_t)n * sizeof *a);
    for (int j = 0; j < 4; j++) {
        varied[0] = a[0] * (double)(j + 1) / 4;
        values[0][j].val.num = varied[0];
        expected[j] = call(find_id(name), varied, n)->val.num;
    }
    LPXLOPER12 mixed = rmx_invoke(id, args, n);
    checks++;
    if (mixed->xltype != xltypeMulti) {
        fail("%s: mixed batch rejected%s", batch, "");
    } else {
        for (int j = 0; j < 4; j++) {
            checks++;
            if (memcmp(&mixed->val.array.lparray[j].val.num, &expected[j], sizeof(double)) != 0) {
                fail("%s: mixed batch cell differs%s", batch, "");
            }
        }
    }
    for (int j = 0; j < 4; j++) {
        values[0][j].val.num = a[0];
    }
    /* An error in a later cell rejects the whole batch, without a partial array. */
    values[0][3].xltype = xltypeErr;
    values[0][3].val.err = xlerrNA;
    LPXLOPER12 r = rmx_invoke(id, args, n);
    checks++;
    if (r->xltype != xltypeErr || r->val.err != xlerrNA) {
        fail("%s: cell error not preserved%s", batch, "");
    }
    values[0][3].xltype = xltypeNum;
    values[0][3].val.num = NAN;
    r = rmx_invoke(id, args, n);
    checks++;
    if (r->xltype != xltypeErr || r->val.err != xlerrNum) {
        fail("%s: NaN not rejected%s", batch, "");
    }
    values[0][3].val.num = a[0];
    for (int bad = 0; bad < 3; bad++) {
        ranges[1].val.array.rows = bad == 0 ? 1 : bad == 1 ? 0 : 2;
        ranges[1].val.array.columns = bad == 0 ? 4 : 2;
        ranges[1].val.array.lparray = bad == 2 ? NULL : values[1];
        r = rmx_invoke(id, args, n);
        checks++;
        if (r->xltype != xltypeErr || r->val.err != xlerrValue) {
            fail("%s: malformed range not rejected%s", batch, "");
        }
    }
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
        scale = 1;
        for (int i = 0; i < nd; i++) {
            scale = fmax(scale, fabs(dv[i]));
        }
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
        replay_batch(c[0], a, n, want, got);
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

static XCHAR *xs(const char *s)
{
    size_t n = strlen(s);
    XCHAR *x = malloc((n + 1) * sizeof *x);
    x[0] = (XCHAR)n;
    for (size_t i = 0; i < n; i++) {
        x[i + 1] = (unsigned char)s[i];
    }
    return x;
}

static LPXLOPER12 call_text(const char *fn, const char *text)
{
    static XLOPER12 arg;
    arg.xltype = xltypeStr;
    arg.val.str = xs(text);
    LPXLOPER12 a[1] = {&arg};
    LPXLOPER12 r = rmx_invoke(find_id(fn), a, text ? 1 : 0);
    return r;
}

static LPXLOPER12 call_none(const char *fn)
{
    return rmx_invoke(find_id(fn), ptrs, 0);
}

static void unescape(char *s)
{
    char *w = s;
    for (; *s; s++) {
        if (*s == '\\' && (s[1] == 'n' || s[1] == 'r' || s[1] == 't')) {
            *w++ = s[1] == 'n' ? '\n' : s[1] == 'r' ? '\r' : '\t';
            s++;
        } else {
            *w++ = *s;
        }
    }
    *w = 0;
}

static int is_error(LPXLOPER12 r, int code)
{
    return r->xltype == xltypeErr && r->val.err == code;
}

static void bad_inputs(void)
{
    for (int id = 0; id < RMX_NUM_COUNT; id++) {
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

/* Replays spec/config_cases.tsv through the settings functions of the add-in. */
static void settings_cases(void)
{
    static const struct {
        const char *name;
        int32_t kind;
    } kinds[] = {{"UnknownKey", 20}, {"UnknownSet", 21}, {"BadNumber", 22}, {"OutOfRange", 23},
                 {"NegativeStdDev", 24}, {"BadSyntax", 25}, {"TooDeep", 26}, {"DuplicateKey", 27},
                 {"DuplicateSection", 28}, {"NotSupported", 29}};
    char *text = slurp("spec/config_cases.tsv");
    char *save;
    int cases = 0;
    for (char *line = strtok_r(text, "\n", &save); line; line = strtok_r(NULL, "\n", &save)) {
        if (!*line || *line == '#') {
            continue;
        }
        char *c[6];
        int nc = split(line, '\t', c, 5);
        if (nc < 4) {
            continue;
        }
        char *checks = nc > 4 ? c[4] : (char *)"";
        unescape(c[2]);
        call_none("settings_default");
        LPXLOPER12 r = call_text(strcmp(c[1], "yaml") == 0 ? "settings_apply_yaml" : "settings_apply_env_text", c[2]);
        char *w[3];
        char expect[160];
        snprintf(expect, sizeof expect, "%s", c[3]);
        int nw = split(expect, ' ', w, 3);
        int32_t kind;
        uint32_t ln;
        rmx_settings_last_error(&kind, &ln);
        checks_add();
        if (strcmp(w[0], "ok") == 0) {
            if (r->xltype != xltypeNum || r->val.num != atof(w[1])) {
                fail("config case %s: expected %s", c[0], c[3]);
            }
        } else {
            int32_t want = -1;
            for (size_t k = 0; k < sizeof kinds / sizeof *kinds; k++) {
                if (nw > 1 && strcmp(kinds[k].name, w[1]) == 0) {
                    want = kinds[k].kind;
                }
            }
            if (r->xltype != xltypeErr || r->val.err != xlerrValue || kind != want || nw < 3 ||
                (int)ln != atoi(w[2])) {
                fail("config case %s: expected %s", c[0], c[3]);
            }
        }
        char chk[1024];
        snprintf(chk, sizeof chk, "%s", checks);
        char *cs;
        for (char *one = strtok_r(chk, ";", &cs); one; one = strtok_r(NULL, ";", &cs)) {
            char *eq = strchr(one, '=');
            char *sp = eq ? strchr(eq, ' ') : NULL;
            if (!eq || !sp) {
                continue;
            }
            *eq = 0;
            *sp = 0;
            LPXLOPER12 g = call_text("settings_get", one);
            checks_add();
            if (g->xltype != xltypeMulti || g->val.array.lparray[0].val.num != atof(eq + 1) ||
                g->val.array.lparray[1].val.num != atof(sp + 1)) {
                fail("config case %s: value of %s", c[0], one);
            }
        }
        cases++;
    }
    free(text);
    checks_add();
    if (cases < 41) {
        fail("config cases: only %s found%s", "few", "");
    }
    printf("settings: %d config cases\n", cases);
}

/* The calls of the settings page: set, get, yaml text, environment variables, a file, describe. */
static void settings_calls(void)
{
    call_none("settings_default");
    XLOPER12 k, v, sd;
    k.xltype = xltypeStr;
    k.val.str = xs("constants.speed_of_light");
    v.xltype = xltypeNum;
    v.val.num = 3e8;
    sd.xltype = xltypeMissing;
    LPXLOPER12 a[3] = {&k, &v, &sd};
    checks_add();
    if (rmx_invoke(find_id("settings_set"), a, 3)->xltype != xltypeNum) {
        fail("settings_set%s%s", "", "");
    }
    LPXLOPER12 g = call_text("settings_get", "constants.speed_of_light");
    checks_add();
    if (g->xltype != xltypeMulti || g->val.array.lparray[0].val.num != 3e8) {
        fail("settings_get after set%s%s", "", "");
    }
    LPXLOPER12 y = call_none("settings_yaml");
    checks_add();
    if (y->xltype != xltypeStr || y->val.str[0] < 10) {
        fail("settings_yaml gives no text%s%s", "", "");
    }
    char path[] = "/tmp/rmx_settings_test.yml";
    FILE *f = fopen(path, "wb");
    if (f) {
        fputs("pressure:\n  constants.speed_of_light: 2.9e8\n", f);
        fclose(f);
        LPXLOPER12 r = call_text("settings_from_file", path);
        checks_add();
        if (r->xltype != xltypeNum || r->val.num != 1 ||
            call_text("settings_get", "constants.speed_of_light")->val.array.lparray[0].val.num != 2.9e8) {
            fail("settings_from_file%s%s", "", "");
        }
        remove(path);
    }
    checks_add();
    if (!is_error(call_text("settings_from_file", "/nonexistent/none.yml"), xlerrValue)) {
        fail("a missing file is not #VALUE!%s%s", "", "");
    }
    setenv("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "2.8e8", 1);
    LPXLOPER12 e = call_none("settings_from_env");
    checks_add();
    if (e->xltype != xltypeNum || e->val.num < 1) {
        fail("settings_from_env%s%s", "", "");
    }
    LPXLOPER12 d = call_none("settings_describe");
    checks_add();
    if (d->xltype != xltypeMulti || d->val.array.rows < 1 || d->val.array.columns != 7) {
        fail("settings_describe%s%s", "", "");
    }
    checks_add();
    if (!is_error(call_text("settings_get", "no.such.key"), xlerrValue) ||
        !is_error(rmx_invoke(find_id("settings_get"), ptrs, 1), xlerrValue)) {
        fail("an invalid settings call is not #VALUE!%s%s", "", "");
    }
}

/* Coverage: each function of the header that has a plain or `_u` form for numbers is in the list. */
static void settings_new_calls(void)
{
    size_t size = 0;
    rm_pressure_settings_size(&size);
    void *block = malloc(size);
    if (block == NULL) {
        fail("settings replay: allocation%s%s", "", "");
        return;
    }
    char *text = slurp("tests/fixtures/exact_numbers.tsv");
    char *save;
    int replayed = 0;
    for (char *line = strtok_r(text, "\n", &save); line; line = strtok_r(NULL, "\n", &save)) {
        char *c[4];
        if (split(line, '\t', c, 4) != 4 || !isdigit((unsigned char)c[1][0])) {
            continue;
        }
        rm_pressure_settings_default(block, size, NULL);
        call_none("settings_default");
        XLOPER12 key = {.xltype = xltypeStr}, num = {.xltype = xltypeNum}, den = {.xltype = xltypeNum};
        key.val.str = xs("constants.speed_of_light");
        num.val.num = strtod(c[1], NULL);
        den.val.num = strtod(c[2], NULL);
        LPXLOPER12 args[] = {&key, &num, &den};
        int32_t st = rm_pressure_settings_set_fraction(block, "constants.speed_of_light",
                         strlen("constants.speed_of_light"), (int64_t)num.val.num, (int64_t)den.val.num, NULL);
        LPXLOPER12 r = rmx_invoke(find_id("settings_set_fraction"), args, 3);
        checks++;
        if (st != 0 || r->xltype != xltypeNum) {
            fail("fraction replay: %s failed%s", c[0], "");
        } else {
            r = call_text("settings_get", "constants.speed_of_light");
            uint64_t bits = 0;
            if (r->xltype == xltypeMulti) {
                memcpy(&bits, &r->val.array.lparray[0].val.num, sizeof bits);
            }
            checks++;
            if (r->xltype != xltypeMulti || bits != strtoull(c[3], NULL, 16) || r->val.array.lparray[1].val.num != 0) {
                fail("fraction replay: %s bits differ%s", c[0], "");
            }
        }
        /* Compare the complete 64-bit fingerprint with the core, avoiding Excel number rounding. */
        uint64_t fingerprint = 0;
        rm_pressure_settings_fingerprint(block, &fingerprint, NULL);
        char hex[17];
        snprintf(hex, sizeof hex, "%016" PRIx64, fingerprint);
        r = call_none("settings_fingerprint");
        checks++;
        if (r->xltype != xltypeStr || r->val.str[0] != 16) {
            fail("fingerprint replay: %s is not text%s", c[0], "");
        } else {
            for (int i = 0; i < 16; i++) {
                if (r->val.str[i + 1] != (unsigned char)hex[i]) {
                    fail("fingerprint replay: %s differs%s", c[0], "");
                    break;
                }
            }
        }
        r = call_none("settings_validate");
        checks++;
        if (r->xltype != xltypeNum || r->val.num != 1) {
            fail("validate replay: %s failed%s", c[0], "");
        }
        /* Rejected fractions must preserve the fingerprint. */
        double bad[] = {0, -den.val.num, NAN, INFINITY, nextafter(0x1p53, INFINITY), den.val.num / 2};
        for (size_t i = 0; i < sizeof bad / sizeof *bad; i++) {
            if (i == 5 && floor(bad[i]) == bad[i]) {
                continue;
            }
            den.val.num = bad[i];
            r = rmx_invoke(find_id("settings_set_fraction"), args, 3);
            checks++;
            if (!is_error(r, xlerrValue)) {
                fail("fraction replay: bad denominator accepted %s%s", c[0], "");
            }
        }
        r = call_none("settings_fingerprint");
        checks++;
        if (r->xltype != xltypeStr || r->val.str[0] != 16) {
            fail("fraction replay: fingerprint missing after rejection %s%s", c[0], "");
        } else {
            for (int i = 0; i < 16; i++) {
                if (r->val.str[i + 1] != (unsigned char)hex[i]) {
                    fail("fraction replay: rejection changed settings %s%s", c[0], "");
                    break;
                }
            }
        }
        free(key.val.str);
        replayed++;
    }
    free(text);
    free(block);
    checks++;
    if (replayed == 0) {
        fail("settings replay: no oracle fractions%s%s", "", "");
    }
    /* A named set resets coefficients; both unknown names and non-text names fail. */
    XLOPER12 key = {.xltype = xltypeStr}, set = {.xltype = xltypeStr};
    key.val.str = xs("constants");
    set.val.str = xs("codata2022");
    LPXLOPER12 args[] = {&key, &set};
    LPXLOPER12 r = rmx_invoke(find_id("settings_set_named"), args, 2);
    checks++;
    if (r->xltype != xltypeNum || r->val.num != 1) {
        fail("named set replay: known set rejected%s%s", "", "");
    }
    free(set.val.str);
    set.val.str = xs("no.such.set");
    checks++;
    if (!is_error(rmx_invoke(find_id("settings_set_named"), args, 2), xlerrValue)) {
        fail("named set replay: unknown set accepted%s%s", "", "");
    }
    free(set.val.str);
    set.xltype = xltypeMissing;
    checks++;
    if (!is_error(rmx_invoke(find_id("settings_set_named"), args, 2), xlerrValue)) {
        fail("named set replay: missing name accepted%s%s", "", "");
    }
    free(key.val.str);
    XCHAR default_hex[17];
    call_none("settings_default");
    r = call_none("settings_fingerprint");
    memcpy(default_hex, r->val.str, sizeof default_hex);
    r = call_text("settings_get", "constants.speed_of_light");
    XLOPER12 changed = {.xltype = xltypeNum}, sd = {.xltype = xltypeNum};
    changed.val.num = r->val.array.lparray[0].val.num / 2;
    sd.val.num = 0;
    key.xltype = xltypeStr;
    key.val.str = xs("constants.speed_of_light");
    LPXLOPER12 change_args[] = {&key, &changed, &sd};
    rmx_invoke(find_id("settings_set"), change_args, 3);
    free(key.val.str);
    key.xltype = xltypeStr;
    key.val.str = xs("constants");
    set.xltype = xltypeStr;
    set.val.str = xs("codata2022");
    rmx_invoke(find_id("settings_set_named"), args, 2);
    r = call_none("settings_fingerprint");
    checks++;
    if (r->xltype != xltypeStr || memcmp(default_hex, r->val.str, sizeof default_hex) != 0) {
        fail("named set replay: coefficients not reset%s%s", "", "");
    }
    free(key.val.str);
    free(set.val.str);
}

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
        if (strncmp(name, "settings_", 9) == 0 ||
            (n > 10 && strcmp(name + n - 10, "_propagate") == 0)) {
            continue; /* Settings have separate tests; propagate forms are outside this add-in. */
        }
        int ok = strstr(sig, "rm_pressure_field *outputs") || strstr(sig, "double *out") || strstr(sig, "rm_pressure_uncertain *out") ||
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
    if (argc > 2 && strcmp(argv[2], "--example") == 0) {
        /* The two examples of excel-xll/README.md; the gate compares this text with the page. */
        double a[5] = {50000000.0, 0.0, 0.05, 0.1, 0.05};
        printf("%.3f\n", call(find_id("lame_hoop_stress"), a, 5)->val.num);
        double u[10] = {50000000.0, 1000000.0, 0.0, 0.0, 0.05, 0.0, 0.1, 0.0, 0.05, 0.0};
        LPXLOPER12 r = call(find_id("lame_hoop_stress_u"), u, 10);
        printf("%.3f %.3f\n", r->val.array.lparray[0].val.num, r->val.array.lparray[1].val.num);
        return 0;
    }
    header = slurp("capi/include/ricemath_pressure.h");
    static const char *files[] = {"cylinder", "thickness", "external", "piping"};
    for (size_t i = 0; i < 4; i++) {
        replay_file(files[i]);
    }
    bad_inputs();
    settings_cases();
    settings_calls();
    settings_new_calls();
    coverage();
    int batches = 0;
    for (int id = RMX_SCALAR_COUNT; id < RMX_NUM_COUNT; id++) {
        checks++;
        if (!batch_seen[id]) {
            fail("%s: no oracle batch replay%s", rmx_table[id].c_name, "");
        }
        batches += batch_seen[id];
    }
    printf("batch replay: %d functions, maximum relative oracle error %.6g, scalar bits equal\n",
           batches, batch_max_relative_error);
    printf("excel-xll host test: %d checks, %d failures\n", checks, failures);
    return failures ? 1 : 0;
}
