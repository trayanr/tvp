module Main where
import Generated
import Foreign.C.Types (CInt, CUInt)
import Foreign.Storable (sizeOf)
import System.IO (hPutStrLn, stderr)
main :: IO ()
main = do
  answer <- addValue 34
  twice <- twiceValue 21
  hPutStrLn stderr "hsc2hs generation: CPP/include/define/undef/let, struct/typedef and ordinary/inline C/H/HS execute"
  if internalValue == 9 && selectedValue == 1 && forcedValue == 19
    && cflagValue == 11 && floorValue == 3 && pairValue == (9,19)
    && answer == 42 && twice == 42 && generatedSize == sizeOf (0 :: CInt)
    && sizeOf (42 :: GeneratedWord) == sizeOf (0 :: CUInt)
  then putStrLn "hsc2hs-generation-ok"
  else error "hsc2hs generated interfaces or declared compiler/linker flags changed"
