module Generated where
import Foreign.C.Types (CInt)
import Data.Word (Word32)
-- UTF-8 round trip: ASCII, ±, λ, 日本, 😀; quotes " ', question ?, backslash \.
unicodeAndEscapes :: String
unicodeAndEscapes = "A±1λ2日3本4😀5\"\\?'\a\b\f\n\r\t\v\DELz"
#define TVP_INTERNAL 9
#define TVP_DISCARD 99
#undef TVP_DISCARD
#ifndef TVP_DISCARD
internalValue :: Int
internalValue = #const TVP_INTERNAL
#endif
#if TVP_SWITCH == 1
selectedValue :: Int
selectedValue = #const TVP_SWITCH
#else
#error expected the declared TVP_SWITCH flag
#endif
forcedValue, cflagValue, floorValue :: Int
forcedValue = #const TVP_FORCED
cflagValue = #const TVP_CFLAG
floorValue = #const ((int)floor(tvp_floor_input))
#let pair x,y = "(%ld,%ld)", (long)(x), (long)(y)
pairValue :: (Int, Int)
pairValue = #pair TVP_INTERNAL, TVP_FORCED
#def struct tvp_generated { int value; };
#def typedef unsigned int tvp_generated_word;
type GeneratedWord = #type tvp_generated_word
generatedSize :: Int
generatedSize = #size struct tvp_generated
#def int tvp_add(int x) { return x + TVP_C_ADDITION; }
#def inline int tvp_twice(int x) { return x * 2; }
foreign import ccall "Generated_hsc.h tvp_add" addValue :: CInt -> IO CInt
foreign import ccall "Generated_hsc.h tvp_twice" twiceValue :: CInt -> IO CInt
