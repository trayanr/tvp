module Main (main) where

import Control.Monad (unless)
import Data.Text.Internal.Validate.Simd (c_is_valid_utf8_ptr_unsafe)
import Data.Word (Word8)
import Foreign.Marshal.Array (withArrayLen)

validUtf8 :: [Word8] -> IO Bool
validUtf8 bytes =
  withArrayLen bytes $ \size ptr ->
    (/= 0) <$> c_is_valid_utf8_ptr_unsafe ptr (fromIntegral size)

main :: IO ()
main = do
  valid <- validUtf8 (concat (replicate 32 [0x24, 0xE2, 0x82, 0xAC]))
  invalid <- validUtf8 (replicate 127 0x24 ++ [0xC0, 0xAF])
  unless (valid && not invalid) $
    fail "The installed text SIMDUTF validator accepted invalid bytes or rejected valid UTF-8"
