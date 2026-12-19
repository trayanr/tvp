/* Adapted from GHC's T19237 safe-FFI argument corruption regression:
 * https://github.com/ghc/ghc/commit/f192e623f579e09b7b5442cc707a40482b76e81e
 */
#include <HsFFI.h>
#include <stdio.h>
#include <stdlib.h>

void expect_999(HsInt value)
{
    if (value != 999) {
        fprintf(stderr, "Safe FFI argument corrupted: received %lld\n",
                (long long)value);
        exit(EXIT_FAILURE);
    }
}
