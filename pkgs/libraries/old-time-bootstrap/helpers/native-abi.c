/* Qualification facts for MicroHs's native Int-backed C time types. */
#include "HsTime.h"
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#if !HAVE_GETTIMEOFDAY || !HAVE_LOCALTIME_R || !HAVE_GMTIME_R || !HAVE_TM_ZONE
#error "This native GNU/Linux profile requires its detected reentrant time APIs"
#endif
_Static_assert(sizeof(void *) == 8 && sizeof(intptr_t) == 8 && sizeof(long) == 8,
               "old-time MicroHs profile requires LP64");
_Static_assert(sizeof(int) == 4, "old-time CInt representation requires 32 bits");
_Static_assert(__builtin_types_compatible_p(time_t, intptr_t),
               "MicroHs CTime must exactly match native signed time_t");
_Static_assert(__builtin_types_compatible_p(suseconds_t, intptr_t),
               "MicroHs CSUSeconds must exactly match native suseconds_t");
_Static_assert(sizeof(((struct timeval *)0)->tv_sec) == sizeof(time_t),
               "timeval seconds must match the selected time_t representation");
_Static_assert(sizeof(((struct timeval *)0)->tv_usec) == sizeof(suseconds_t),
               "timeval microseconds must match the selected native representation");

int main(void)
{
    if ((time_t)-1 >= 0 || (suseconds_t)-1 >= 0) return 1;
    printf("{\"nativeTimeRepresentation\":\"signed-lp64\","
           "\"pointerBytes\":%zu,\"intptrBytes\":%zu,\"longBytes\":%zu,"
           "\"intBytes\":%zu,\"time_tBytes\":%zu,\"susecondsBytes\":%zu,"
           "\"timevalBytes\":%zu,\"timevalSecondsOffset\":%zu,"
           "\"timevalMicrosecondsOffset\":%zu,\"tmBytes\":%zu,"
           "\"tmZoneOffset\":%zu,\"tmGmtOffsetOffset\":%zu,"
           "\"gettimeofday\":true,\"gmtime_r\":true,\"localtime_r\":true,"
           "\"tmZone\":true}\n",
           sizeof(void *), sizeof(intptr_t), sizeof(long), sizeof(int),
           sizeof(time_t), sizeof(suseconds_t), sizeof(struct timeval),
           offsetof(struct timeval, tv_sec), offsetof(struct timeval, tv_usec),
           sizeof(struct tm), offsetof(struct tm, tm_zone),
           offsetof(struct tm, tm_gmtoff));
    return 0;
}
