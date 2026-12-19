module Abi where
import Data.Word (Word16, Word32)
import Data.Int (Int8, Int16, Int32, Int64)
import Foreign.C.Types (CInt, CUShort, CDouble)
import Foreign.Ptr (Ptr, plusPtr)
import Foreign.Storable (peekByteOff, pokeByteOff)
#include "abi.h"
answer :: Int
answer = #const TVP_ANSWER
signedValue :: Int
signedValue = #const TVP_SIGNED
unsignedValue :: Word32
unsignedValue = #const TVP_UNSIGNED
textValue :: String
textValue = #const_str TVP_TEXT
type Small = #type tvp_small_t
pairSize, firstOffset, secondOffset, thirdOffset :: Int
pairSize = #size struct tvp_pair
firstOffset = #offset struct tvp_pair, first
secondOffset = #offset struct tvp_pair, second
thirdOffset = #offset struct tvp_pair, third
getFirst :: Ptr () -> IO CInt
getFirst = #peek struct tvp_pair, first
getSecond :: Ptr () -> IO CUShort
getSecond = #peek struct tvp_pair, second
getThird :: Ptr () -> IO CDouble
getThird = #peek struct tvp_pair, third
setFirst :: Ptr () -> CInt -> IO ()
setFirst = #poke struct tvp_pair, first
setSecond :: Ptr () -> CUShort -> IO ()
setSecond = #poke struct tvp_pair, second
setThird :: Ptr () -> CDouble -> IO ()
setThird = #poke struct tvp_pair, third
secondPtr :: Ptr () -> Ptr CUShort
secondPtr = #ptr struct tvp_pair, second
#enum Int, id, TVP_RED, blueValue = TVP_BLUE
