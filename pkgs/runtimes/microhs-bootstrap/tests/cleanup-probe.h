#ifndef TVP_ALLOCATION_CLEANUP_PROBE_H
#define TVP_ALLOCATION_CLEANUP_PROBE_H
void tvp_cleanup_reset(void);
void tvp_cleanup_watch(void *pointer);
int tvp_cleanup_freed(void);
#endif
