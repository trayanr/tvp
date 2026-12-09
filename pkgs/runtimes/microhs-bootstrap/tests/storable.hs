module StorableChecks (storableChecks) where

import Foreign.C.Types (CChar, CSChar, CUChar, CShort, CUShort, CSUSeconds)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Ptr (castPtr)
import Foreign.Storable (Storable(..))
import System.IO (hPutStrLn, stderr)

-- The native .hsc caller supplies limits.h values and actual C sizes, and
-- passes the same facts to the serialized caller. Plain char signedness is
-- therefore checked against the selected C toolchain rather than assumed.
storableChecks :: [Int] -> IO ()
storableChecks facts = do
  hPutStrLn stderr "microhs storable: C char/short limits and element/byte offsets"
  case facts of
    [charMin, charMax, scharMin, scharMax, ucharMax,
     shortMin, shortMax, ushortMax, charSize, shortSize,
     susecondsSize, susecondsAlignment] -> do
      checkScalar "CChar" charSize (fromIntegral charMin :: CChar) (fromIntegral charMax)
      checkScalar "CSChar" charSize (fromIntegral scharMin :: CSChar) (fromIntegral scharMax)
      checkScalar "CUChar" charSize (0 :: CUChar) (fromIntegral ucharMax)
      checkScalar "CShort" shortSize (fromIntegral shortMin :: CShort) (fromIntegral shortMax)
      checkScalar "CUShort" shortSize (0 :: CUShort) (fromIntegral ushortMax)
      hPutStrLn stderr "microhs storable: signed suseconds_t word layout and wide values"
      if susecondsSize > 4 && susecondsSize == sizeOf (0 :: Int)
        && susecondsAlignment == alignment (0 :: Int)
        && sizeOf (0 :: CSUSeconds) == susecondsSize
        && alignment (0 :: CSUSeconds) == susecondsAlignment
      then checkScalar "CSUSeconds" susecondsSize
        (fromInteger (-4294967297) :: CSUSeconds) (fromInteger 4294967297)
      else error "CSUSeconds requires the qualified native signed-word suseconds_t layout"
    _ -> error "expected C scalar limits, sizes and suseconds_t alignment from the native header check"

checkScalar :: (Eq a, Storable a) => String -> Int -> a -> a -> IO ()
checkScalar name width low high =
  if width > 0 && sizeOf low == width then
    allocaBytes (3 * width) $ \buffer -> do
      let pointer = castPtr buffer
      poke pointer high
      direct <- peek pointer
      pokeElemOff pointer 0 low
      pokeElemOff pointer 1 high
      pokeElemOff pointer 2 low
      first <- peek pointer
      middle <- peekElemOff pointer 1
      lastValue <- peekByteOff pointer (2 * width)
      pokeByteOff pointer width low
      changed <- peekByteOff pointer width
      firstAfter <- peekElemOff pointer 0
      lastAfter <- peekElemOff pointer 2
      if direct == high && first == low && middle == high && lastValue == low
        && changed == low && firstAfter == low && lastAfter == low
      then return ()
      else error ("C scalar Storable boundary/offset mismatch: " ++ name)
  else error ("C scalar Storable size mismatch: " ++ name)
