/* Native host interface of the original base/cbits/rawSystem.c. */
#ifndef TVP_GHC_HOST_FFI_H
#define TVP_GHC_HOST_FFI_H
#include <stdint.h>
#include <unistd.h>
intptr_t rawSystem(void *, void *);
#endif
