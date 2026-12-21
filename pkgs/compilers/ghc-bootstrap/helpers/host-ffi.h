/* MicroHs host configuration for Andrea Bedini's construction compiler.
 * stubs.h is consumed unchanged from the pinned ghc-bootstrap source archive.
 * Include the runtime configuration first, then select the historical GHC
 * wrapping-Int semantics for this executable and its installed source SDK. */
#ifndef TVP_GHC_HOST_FFI_H
#define TVP_GHC_HOST_FFI_H
#include "mhsffi.h"
#undef WANT_OVERFLOW
#define WANT_OVERFLOW 0
#include "stubs.h"
#endif
