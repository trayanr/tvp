/* The public algorithms remain in the authored GHC System.Directory module.
 * This private boundary supplies actual libc operations and explicit ownership.
 */
#include "tvp_ghc_directory.h"
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

_Static_assert(sizeof(void *) == 8 && sizeof(intptr_t) == 8,
               "GHC Directory MicroHs profile requires a 64-bit word");
_Static_assert(__builtin_types_compatible_p(time_t, intptr_t),
               "MicroHs CTime must match native signed time_t");
_Static_assert(__builtin_types_compatible_p(mode_t, unsigned int),
               "private CMode must match native mode_t");

int tvp_ghc_directory_access(const char *p, unsigned int m) { return access(p, (int)m); }
int tvp_ghc_directory_chmod(const char *p, unsigned int m) { return chmod(p, (mode_t)m); }
int tvp_ghc_directory_chdir(const char *p) { return chdir(p); }
int tvp_ghc_directory_closedir(DIR *p) { return closedir(p); }
char *tvp_ghc_directory_getcwd(char *p, size_t n)
{
    if (p == NULL || n == 0) { errno = EINVAL; return NULL; }
    return getcwd(p, n);
}
int tvp_ghc_directory_mkdir(const char *p, int m) { return mkdir(p, (mode_t)m); }
DIR *tvp_ghc_directory_opendir(const char *p) { return opendir(p); }
int tvp_ghc_directory_rename(const char *p, const char *q) { return rename(p, q); }
int tvp_ghc_directory_rmdir(const char *p) { return rmdir(p); }
int tvp_ghc_directory_stat(const char *p, struct stat *s) { return stat(p, s); }
int tvp_ghc_directory_lstat(const char *p, struct stat *s) { return lstat(p, s); }
int tvp_ghc_directory_unlink(const char *p) { return unlink(p); }

/* readdir returns borrowed storage. Copy an entry before handing it to the
 * authored Haskell traversal, whose freeDirEnt action releases that copy.
 * A clean EOF is success with a NULL result; failures preserve errno.
 */
int tvp_ghc_directory_readdir(DIR *dir, struct dirent **out)
{
    struct dirent *entry, *copy;
    size_t name_bytes, bytes;
    if (out == NULL) { errno = EINVAL; return -1; }
    *out = NULL;
    errno = 0;
    entry = readdir(dir);
    if (entry == NULL) return errno == 0 ? 0 : -1;
    name_bytes = strlen(entry->d_name) + 1;
    if (name_bytes > SIZE_MAX - offsetof(struct dirent, d_name)) {
        errno = EOVERFLOW; return -1;
    }
    bytes = offsetof(struct dirent, d_name) + name_bytes;
    if (bytes < sizeof(struct dirent)) bytes = sizeof(struct dirent);
    copy = malloc(bytes);
    if (copy == NULL) { if (errno == 0) errno = ENOMEM; return -1; }
    memcpy(copy, entry, offsetof(struct dirent, d_name));
    memcpy(copy->d_name, entry->d_name, name_bytes);
    *out = copy;
    return 0;
}
void tvp_ghc_directory_free_dirent(struct dirent *p) { free(p); }
char *tvp_ghc_directory_d_name(struct dirent *p) { return p->d_name; }
unsigned int tvp_ghc_directory_st_mode(const struct stat *p) { return p->st_mode; }
time_t tvp_ghc_directory_st_mtime(const struct stat *p) { return p->st_mtime; }
int tvp_ghc_directory_isdir(unsigned int m) { return S_ISDIR((mode_t)m); }
