#define HEADER "feature.h"
#include HEADER
#define TWICE(x) ((x)+(x))
#define GLUE(a,b) a/**/b
#if defined(ENABLED) && TWICE(LEVEL) == 6 && !defined(DISABLED)
result = GLUE(va,lue)
#elif defined(ENABLED)
#error wrong conditional branch
#else
#error command line definition missing
#endif
#undef LEVEL
#ifdef LEVEL
#error undef ignored
#else
undefined = LEVEL
#endif
#define STR(x) #x
#define CAT(a,b) a ## b
string = STR(hello)
paste = CAT(va,lue)
