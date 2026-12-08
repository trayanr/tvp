#ifndef TVP_HSC2HS_ABI_H
#define TVP_HSC2HS_ABI_H
#define TVP_ANSWER 42
#define TVP_SIGNED (-17)
#define TVP_UNSIGNED 4000000000U
#define TVP_TEXT "line\n\t\"\\\3779"
typedef unsigned short tvp_small_t;
enum { TVP_RED = 3, TVP_BLUE = 7 };
struct tvp_pair { int first; unsigned short second; double third; };
static int tvp_check_pair(const struct tvp_pair *p) {
  return p->first == -42 && p->second == 65530 && p->third == 3.5;
}
#endif
