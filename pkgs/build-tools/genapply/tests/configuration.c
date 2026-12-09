/* Genuine consumer of the installed configuration and original GHC headers. */
#include <stdio.h>
#include "config.h"
#include "MachRegs.h"
#include "StgFun.h"

#if !defined(__x86_64__) || !defined(__linux__) || !defined(__LP64__)
#error "This GenApply interface is qualified for the selected native LP64 target"
#endif

#ifdef NO_REGS
enum { no_regs = 1 };
#else
enum { no_regs = 0 };
#endif

_Static_assert(SIZEOF_DOUBLE == sizeof(double), "configured double size");
_Static_assert(SIZEOF_VOID_P == sizeof(void *), "configured pointer size");
_Static_assert(TVP_PROBE_NO_REGS == no_regs, "configured register profile");
_Static_assert(TVP_PROBE_MAX_REAL_VANILLA_REG == MAX_REAL_VANILLA_REG, "vanilla mapping");
_Static_assert(TVP_PROBE_MAX_REAL_FLOAT_REG == MAX_REAL_FLOAT_REG, "float mapping");
_Static_assert(TVP_PROBE_MAX_REAL_DOUBLE_REG == MAX_REAL_DOUBLE_REG, "double mapping");
_Static_assert(TVP_PROBE_MAX_REAL_LONG_REG == MAX_REAL_LONG_REG, "long mapping");

int main(void)
{
    printf("{\"sizeofDouble\":%zu,\"sizeofVoidPointer\":%zu,\"noRegs\":%d,",
           sizeof(double), sizeof(void *), no_regs);
    printf("\"registerMaxima\":{\"VANILLA\":%d,\"FLOAT\":%d,\"DOUBLE\":%d,\"LONG\":%d},",
           MAX_REAL_VANILLA_REG, MAX_REAL_FLOAT_REG, MAX_REAL_DOUBLE_REG, MAX_REAL_LONG_REG);
    printf("\"argIndices\":[%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d]}\n",
           ARG_N, ARG_P, ARG_F, ARG_D, ARG_L, ARG_NN, ARG_NP, ARG_PN, ARG_PP,
           ARG_NNN, ARG_NNP, ARG_NPN, ARG_NPP, ARG_PNN, ARG_PNP, ARG_PPN,
           ARG_PPP, ARG_PPPP, ARG_PPPPP, ARG_PPPPPP, ARG_PPPPPPP, ARG_PPPPPPPP);
    return 0;
}
