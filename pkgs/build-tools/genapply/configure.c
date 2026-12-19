/* Observe the selected native target and the original GHC register mapping.
 * This probe is compiled and executed by ordinary package CI, before cpphs.
 * It does not redefine the real MAX_REAL_* macros supplied by MachRegs.h.
 */
#include <stdio.h>

#if !defined(__x86_64__) || !defined(__linux__) || !defined(__LP64__)
#error "This GenApply construction is qualified for native x86_64 Linux LP64 only"
#endif

#define x86_64_TARGET_ARCH 1
#include "MachRegs.h"

int main(void)
{
    puts("/* Selected C target facts and the actual GHC6.2.2 MachRegs mapping. */");
    printf("#define SIZEOF_DOUBLE %zu\n", sizeof(double));
    printf("#define SIZEOF_VOID_P %zu\n", sizeof(void *));
    puts("#define x86_64_TARGET_ARCH 1");
    puts("#define TVP_PROBE_X86_64_LINUX_LP64 1");
    printf("#define TVP_PROBE_MAX_REAL_VANILLA_REG %d\n", MAX_REAL_VANILLA_REG);
    printf("#define TVP_PROBE_MAX_REAL_FLOAT_REG %d\n", MAX_REAL_FLOAT_REG);
    printf("#define TVP_PROBE_MAX_REAL_DOUBLE_REG %d\n", MAX_REAL_DOUBLE_REG);
    printf("#define TVP_PROBE_MAX_REAL_LONG_REG %d\n", MAX_REAL_LONG_REG);
#ifdef NO_REGS
    puts("#define TVP_PROBE_NO_REGS 1");
#else
    puts("#define TVP_PROBE_NO_REGS 0");
#endif
    return 0;
}
