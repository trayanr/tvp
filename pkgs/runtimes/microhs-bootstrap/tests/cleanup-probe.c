#include "cleanup-probe.h"
#include <stdlib.h>

/* A native-test-only observer. All actual deallocation still uses libc free. */
static void *watched_pointer;
static int observed_release;

void __real_free(void *pointer);

void __wrap_free(void *pointer)
{
    if (watched_pointer != NULL && pointer == watched_pointer) {
        observed_release = 1;
        watched_pointer = NULL;
    }
    __real_free(pointer);
}

void tvp_cleanup_reset(void)
{
    watched_pointer = NULL;
    observed_release = 0;
}

void tvp_cleanup_watch(void *pointer)
{
    watched_pointer = pointer;
    observed_release = 0;
}

int tvp_cleanup_freed(void)
{
    return observed_release;
}
