/* Run the numeric formulas of the guide through the Excel XLL host core. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "rmx.h"

int main(int argc, char **argv)
{
    if (argc < 2 || argc > RMX_MAX_ARGS + 2) return 1;
    int id = -1;
    for (int k = 0; k < RMX_NUM_COUNT; ++k) {
        if (strcmp(argv[1], rmx_table[k].excel_name) == 0) id = k;
    }
    if (id < 0) return 2;
    XLOPER12 cells[RMX_MAX_ARGS];
    LPXLOPER12 args[RMX_MAX_ARGS];
    memset(cells, 0, sizeof cells);
    for (int k = 2; k < argc; ++k) {
        char *end;
        cells[k-2].val.num = strtod(argv[k], &end);
        if (*end) return 3;
        cells[k-2].xltype = xltypeNum;
        args[k-2] = &cells[k-2];
    }
    LPXLOPER12 result = rmx_invoke(id, args, argc-2);
    if (result->xltype == xltypeNum) {
        printf("%.9f\n", result->val.num);
    } else if (result->xltype == xltypeMulti && result->val.array.columns >= 2) {
        LPXLOPER12 values = result->val.array.lparray;
        if (values[0].xltype != xltypeNum || values[1].xltype != xltypeNum) return 4;
        printf("%.9f %.9f\n", values[0].val.num, values[1].val.num);
    } else {
        return 5;
    }
    return 0;
}
