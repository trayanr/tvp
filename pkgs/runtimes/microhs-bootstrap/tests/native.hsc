#include <limits.h>
#include <sys/socket.h>
#if TVP_ANSWER != 42
#error declared CPP integration failed
#endif
module Main where
import Foreign.C.Types (CInt)
foreign import ccall "stdlib.h abs" c_abs :: CInt -> CInt
main =
  if (#const CHAR_BIT) == (8 :: Int) && (#const sizeof(struct ucred)) > (0 :: Int)
  then print (c_abs (-TVP_ANSWER))
  else error "installed hsc2hs machine constant failed"
