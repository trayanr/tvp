module Main where
import Generated
import Data.Char (ord)
import Foreign.C.Types (CInt, CUInt)
import Foreign.Storable (sizeOf)
import System.IO (hPutStrLn, stderr)
main :: IO ()
main = do
  answer <- addValue 34
  twice <- twiceValue 21
  hPutStrLn stderr "hsc2hs generation: CPP/include/define/undef/let, struct/typedef and ordinary/inline C/H/HS execute"
  hPutStrLn stderr "hsc2hs generation: exact UTF-8 and Haskell escapes survive generated C bytes and cpphs"
  if internalValue == 9 && selectedValue == 1 && forcedValue == 19
    && cflagValue == 11 && floorValue == 3 && pairValue == (9,19)
    && answer == 42 && twice == 42 && generatedSize == sizeOf (0 :: CInt)
    && sizeOf (42 :: GeneratedWord) == sizeOf (0 :: CUInt)
    && map ord unicodeAndEscapes ==
      [65,177,49,955,50,26085,51,26412,52,128512,53,34,92,63,39,7,8,12,10,13,9,11,127,122]
  then putStrLn "hsc2hs-generation-ok"
  else error "hsc2hs generated interfaces or declared compiler/linker flags changed"
