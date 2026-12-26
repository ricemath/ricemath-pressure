/* The entry points for Excel: xlAutoOpen registers each function, the others are the exports of the list. */
#include <stdio.h>
#include <string.h>

#include "rmx.h"

#ifdef _WIN32
#include <windows.h>

#include "../generated/udf_wrappers.h"

static XLOPER12 rmx_text(const char *s, XCHAR *store)
{
    XLOPER12 x;
    size_t n = strlen(s);
    if (n > 254) {
        n = 254;
    }
    store[0] = (XCHAR)n;
    for (size_t i = 0; i < n; i++) {
        store[i + 1] = (unsigned char)s[i];
    }
    x.xltype = xltypeStr;
    x.val.str = store;
    return x;
}

static int rmx_excel12(int fn, LPXLOPER12 res, int count, LPXLOPER12 *opers)
{
    /* Excel exports its call-back in its own program file. */
    FARPROC p = GetProcAddress(GetModuleHandleW(NULL), "MdCallBack12");
    RMX_EXCEL12V f = NULL;
    memcpy(&f, &p, sizeof f);
    return f == NULL ? -1 : f(fn, res, count, opers);
}

static HMODULE rmx_self(void)
{
    HMODULE h = NULL;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                       (LPCWSTR)&rmx_self, &h);
    return h;
}

RMX_EXPORT int RMX_CALL xlAutoOpen(void)
{
    static XCHAR dll[300];
    wchar_t path[260];
    DWORD n = GetModuleFileNameW(rmx_self(), path, 260);
    for (DWORD i = 0; i < n; i++) {
        dll[i + 1] = (XCHAR)path[i];
    }
    dll[0] = (XCHAR)n;
    for (int id = 0; id < RMX_COUNT; id++) {
        char proc[160], types[RMX_MAX_ARGS + 2];
        snprintf(proc, sizeof proc, "rmx_x_%s", rmx_table[id].c_name);
        rmx_type_text(id, types, sizeof types);
        XCHAR s[7][256];
        XLOPER12 v[7], one = {{0}, 0};
        one.xltype = xltypeNum;
        one.val.num = 1;
        v[0].xltype = xltypeStr;
        v[0].val.str = dll;
        v[1] = rmx_text(proc, s[1]);
        v[2] = rmx_text(types, s[2]);
        v[3] = rmx_text(rmx_table[id].excel_name, s[3]);
        v[4] = rmx_text(rmx_table[id].arg_names, s[4]);
        v[5] = one;
        v[6] = rmx_text("RiceMath Pressure", s[6]);
        LPXLOPER12 p[7] = {&v[0], &v[1], &v[2], &v[3], &v[4], &v[5], &v[6]};
        XLOPER12 res;
        rmx_excel12(xlfRegister, &res, 7, p);
    }
    return 1;
}

RMX_EXPORT int RMX_CALL xlAutoClose(void)
{
    return 1;
}

RMX_EXPORT int RMX_CALL xlAutoFree12(LPXLOPER12 x)
{
    (void)x; /* the results are static: nothing to free */
    return 1;
}
#endif
