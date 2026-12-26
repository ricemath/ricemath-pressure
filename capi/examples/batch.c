/* Complete example: settings block with a .yml text, a batch call, a status. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ricemath_pressure.h"

#define N 5

int main(void)
{
    rm_pressure_detail d;
    size_t size = 0, align = 0, applied = 0, bad = 0;
    uint64_t fp = 0;
    const char *yml = "pressure:\n  constants:\n    speed_of_light: 3e8\n";

    if (rm_pressure_settings_size(&size) != 0 || rm_pressure_settings_align(&align) != 0) {
        return 1;
    }
    void *raw = malloc(size + align);
    if (raw == NULL) {
        return 1;
    }
    void *block = (void *)(((uintptr_t)raw + align - 1) / align * align);
    int32_t st = rm_pressure_settings_default(block, size, &d);
    if (st == 0) {
        st = rm_pressure_settings_apply_yaml(block, yml, strlen(yml), &applied, &d);
    }
    if (st == 0) {
        st = rm_pressure_settings_fingerprint(block, &fp, &d);
    }
    printf("settings status: %d\n", (int)st);
    if (st != 0) {
        printf("error: %s (%s)\n", d.reason, d.argument);
        free(raw);
        return 1;
    }

    /* Arrays of a catalogue: one pointer for each input, one length, a result buffer. */
    double p[N], d_o[N], s[N], t[N], one;
    for (int i = 0; i < N; i++) {
        p[i] = 1.0e6 + 5.0e5 * i; /* Pa */
        d_o[i] = 0.2 + 0.05 * i;  /* m */
        s[i] = 1.4e8;             /* Pa */
    }
    st = rm_pressure_pipe_pressure_thickness_batch(p, d_o, s, N, t, &bad, &d);
    printf("batch status: %d\n", (int)st);
    int same = 1;
    for (int i = 0; i < N; i++) {
        if (rm_pressure_pipe_pressure_thickness(p[i], d_o[i], s[i], &one, &d) != 0 ||
            memcmp(&one, &t[i], sizeof one) != 0) {
            same = 0;
        }
    }
    printf("batch equals single calls: %s\n", same ? "yes" : "no");

    /* One bad element: its result is NaN, the status is its error, bad is its index. */
    d_o[2] = -1.0;
    st = rm_pressure_pipe_pressure_thickness_batch(p, d_o, s, N, t, &bad, &d);
    printf("bad batch status: %d, kind %d, first bad element: %zu, argument: %s\n", (int)st,
           (int)d.kind, bad, d.argument);
    printf("result of the bad element is NaN: %s\n", t[2] != t[2] ? "yes" : "no");

    /* A NULL input with a length above 0 gives a status and leaves the buffer unchanged. */
    st = rm_pressure_pipe_pressure_thickness_batch(p, NULL, s, N, t, NULL, &d);
    printf("NULL input status: %d (null pointer is %d)\n", (int)st, RM_PRESSURE_ERR_NULL_POINTER);
    free(raw);
    return 0;
}
