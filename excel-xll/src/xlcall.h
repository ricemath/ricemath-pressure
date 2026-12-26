/* The declarations of the Excel C API that this add-in uses (own text, written for this library). */
#ifndef RMX_XLCALL_H
#define RMX_XLCALL_H

#include <stdint.h>

typedef uint16_t XCHAR;
typedef int32_t RW;
typedef int32_t COL;

typedef struct xloper12 {
    union {
        double num;
        XCHAR *str; /* first XCHAR is the length */
        int32_t xbool;
        int32_t err;
        int32_t w;
        struct {
            struct xloper12 *lparray;
            RW rows;
            COL columns;
        } array;
    } val;
    uint32_t xltype;
} XLOPER12, *LPXLOPER12;

#define xltypeNum 0x0001
#define xltypeStr 0x0002
#define xltypeBool 0x0004
#define xltypeRef 0x0008
#define xltypeErr 0x0010
#define xltypeMulti 0x0040
#define xltypeMissing 0x0080
#define xltypeNil 0x0100
#define xltypeSRef 0x0400
#define xltypeInt 0x0800

#define xlerrNull 0
#define xlerrDiv0 7
#define xlerrValue 15
#define xlerrRef 23
#define xlerrName 29
#define xlerrNum 36
#define xlerrNA 42

#define xlretSuccess 0
#define xlfRegister 149

typedef int (*RMX_EXCEL12V)(int xlfn, LPXLOPER12 result, int count, LPXLOPER12 *opers);

#endif
