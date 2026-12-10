/* Native host interface of the original base/cbits/rawSystem.c. */
#ifndef TVP_GHC_HOST_FFI_H
#define TVP_GHC_HOST_FFI_H
/* Select the historical compiler's wrapping Int profile after the provider's
 * configuration. mhsffi.h is guarded by pragma once, so subsequent runtime
 * includes cannot restore the checked-arithmetic default. The SDK driver puts
 * its own include directories before caller flags; a later -I cannot select a
 * different config.h reliably. This forced header is shared by both builds. */
#include "mhsffi.h"
#undef WANT_OVERFLOW
#define WANT_OVERFLOW 0
#include <stdint.h>
#include <unistd.h>
intptr_t rawSystem(void *, void *);
#endif
