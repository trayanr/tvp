#include "tvp_ghc_directory.h"
#include <stdio.h>

_Static_assert(sizeof(void *) == 8 && sizeof(intptr_t) == 8 && sizeof(long) == 8,
               "GHC Directory profile requires GNU LP64");
_Static_assert(__builtin_types_compatible_p(time_t, intptr_t),
               "MicroHs CTime must exactly match native time_t");
_Static_assert(__builtin_types_compatible_p(mode_t, unsigned int),
               "private CMode must exactly match native mode_t");

int main(void)
{
    if ((time_t)-1 >= 0 || (mode_t)-1 <= 0) return 1;
    printf("{\"profile\":\"ghc-directory-microhs-signed-lp64\","
           "\"pointerBytes\":%zu,\"intptrBytes\":%zu,\"time_tBytes\":%zu,"
           "\"time_tSigned\":true,\"mode_tBytes\":%zu,\"mode_tUnsigned\":true,"
           "\"statBytes\":%zu,\"statAlignment\":%zu,"
           "\"statMTimeOffset\":%zu,\"statMTimeBytes\":%zu,"
           "\"statModeOffset\":%zu,\"statModeBytes\":%zu,"
           "\"mtimePrecision\":\"seconds\",\"statFollowsSymlinks\":true,"
           "\"renameFileUsesLstat\":true,\"directoryEntries\":\"owned-copy\"}\n",
           sizeof(void *), sizeof(intptr_t), sizeof(time_t), sizeof(mode_t),
           sizeof(struct stat), _Alignof(struct stat),
           offsetof(struct stat, st_mtime), sizeof(((struct stat *)0)->st_mtime),
           offsetof(struct stat, st_mode), sizeof(((struct stat *)0)->st_mode));
    return 0;
}
