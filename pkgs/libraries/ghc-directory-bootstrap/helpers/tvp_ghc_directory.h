/* Private native ABI for the complete GHC 6.2.2 Directory source profile. */
#ifndef TVP_GHC_DIRECTORY_H
#define TVP_GHC_DIRECTORY_H
#include <dirent.h>
#include <stddef.h>
#include <stdint.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>

int tvp_ghc_directory_access(const char *, unsigned int);
int tvp_ghc_directory_chmod(const char *, unsigned int);
int tvp_ghc_directory_chdir(const char *);
int tvp_ghc_directory_closedir(DIR *);
char *tvp_ghc_directory_getcwd(char *, size_t);
int tvp_ghc_directory_mkdir(const char *, int);
DIR *tvp_ghc_directory_opendir(const char *);
int tvp_ghc_directory_rename(const char *, const char *);
int tvp_ghc_directory_rmdir(const char *);
int tvp_ghc_directory_stat(const char *, struct stat *);
int tvp_ghc_directory_lstat(const char *, struct stat *);
int tvp_ghc_directory_unlink(const char *);
int tvp_ghc_directory_readdir(DIR *, struct dirent **);
void tvp_ghc_directory_free_dirent(struct dirent *);
char *tvp_ghc_directory_d_name(struct dirent *);
unsigned int tvp_ghc_directory_st_mode(const struct stat *);
time_t tvp_ghc_directory_st_mtime(const struct stat *);
int tvp_ghc_directory_isdir(unsigned int);
#endif
