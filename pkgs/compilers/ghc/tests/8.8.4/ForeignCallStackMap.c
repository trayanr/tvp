#include <HsFFI.h>
#include <stdint.h>

HsWord tvp_stack_map_next(HsWord node)
{
    const HsWord *fields = (const HsWord *)(uintptr_t)node;
    return fields[1];
}
