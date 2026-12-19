module Main where
import Abi
import Foreign.C.Types (CInt, CUShort(..))
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Ptr (Ptr, castPtr, plusPtr)
import Foreign.Storable (sizeOf)
import System.IO (hPutStrLn, stderr)
foreign import ccall "abi.h tvp_check_pair" checkPair :: Ptr () -> IO CInt
check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("hsc2hs ABI: " ++ name)
  if ok then return () else error name
main :: IO ()
main = do
  check "signed/unsigned constants, escaped binary string and enum names"
    (answer == 42 && signedValue == -17 && unsignedValue == 4000000000
      && textValue == "line\n\t\"\\\255\&9" && tvpRed == 3 && blueValue == 7)
  check "C unsigned-short maps to a real sized Haskell type"
    (sizeOf (65530 :: Small) == sizeOf (0 :: CUShort))
  allocaBytes pairSize $ \pointer -> do
    setFirst pointer (-42)
    setSecond pointer 65530
    setThird pointer 3.5
    first <- getFirst pointer
    second <- getSecond pointer
    third <- getThird pointer
    native <- checkPair pointer
    check "generated size/offset/peek/poke/ptr agree with the actual C struct ABI"
      (first == -42 && second == 65530 && third == 3.5 && native == 1
        && firstOffset == 0 && secondOffset < thirdOffset && thirdOffset < pairSize
        && castPtr (secondPtr pointer) == pointer `plusPtr` secondOffset)
  putStrLn "hsc2hs-abi-ok"
