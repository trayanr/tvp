#define VALUE 7
#if VALUE == 7
answer = VALUE
#else
#error conditional should expand VALUE even with --nomacro
#endif
