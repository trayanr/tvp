#include <ForeignPreprocessJoined.h>
#include <ForeignPreprocessPaired.h>

#if !defined(TVP_JOINED) || TVP_JOINED != 20
#error Joined macro definition was not preserved
#endif
#if !defined(TVP_PAIRED) || TVP_PAIRED != 22
#error Paired macro definition was not preserved
#endif
#if defined(TVP_REMOVED_JOINED) || defined(TVP_REMOVED_PAIRED)
#error Macro undefinition was not preserved
#endif
#if !defined(TVP_ORDER) || TVP_ORDER != 42
#error Macro definition and undefinition order changed
#endif
#if !defined(TVP_JOINED_HEADER) || !defined(TVP_PAIRED_HEADER)
#error Include directory options were not preserved
#endif
#ifndef TVP_FORCED_HEADER
#error Forced header inclusion was not preserved
#endif

int tvp_foreign_preprocess_answer(void)
{
    return TVP_JOINED + TVP_PAIRED;
}
