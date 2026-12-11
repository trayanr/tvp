module Constants where

#include <limits.h>
#include <stddef.h>

intBits :: Int
intBits = #const (sizeof(int) * CHAR_BIT)

sizeTBytes :: Int
sizeTBytes = #size size_t
