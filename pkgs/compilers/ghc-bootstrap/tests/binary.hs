-- Check the construction compiler's upstream-patched interface codec, not a
-- general-purpose GHC SDK. Its file-backed BinIO seeking is outside this stage.
module Main where

import qualified Binary as B
import Control.Monad (replicateM)
import Data.Int (Int8, Int16, Int32)
import FastString (mkFastString, unpackFS, uniqueOfFS)

check label ok = if ok then return () else error label
memory = B.openBinMem 1 (error "unused Binary module field")

main :: IO ()
main = do
    signed <- memory
    start <- B.tellBin signed
    B.put_ signed (-1 :: Int8)
    B.put_ signed (-32768 :: Int16)
    B.put_ signed (-2147483648 :: Int32)
    B.writeBinMem signed "signed-widths.bin"
    B.seekBin signed start
    a <- B.get signed
    b <- B.get signed
    c <- B.get signed
    check "signed-width reads" (a == (-1 :: Int8) && b == (-32768 :: Int16)
                               && c == (-2147483648 :: Int32))

    let word = toInteger (maxBound :: Int) * 2 + 2
        large = word * word + word + 0x1234
        integers = [toInteger (minBound :: Int), -1, 0, 1,
                    toInteger (maxBound :: Int), word, large, -word, -large]
    bh <- memory
    beginning <- B.tellBin bh
    mapM_ (B.put_ bh) integers
    B.writeBinMem bh "integer-sequence.bin"
    B.seekBin bh beginning
    recovered <- replicateM (length integers) (B.get bh)
    check "signed and multiword Integer memory round trip" (recovered == integers)
    fromFile <- B.readBinMem "integer-sequence.bin"
    reread <- replicateM (length integers) (B.get fromFile)
    check "binary file-to-memory round trip" (reread == integers)

    let strings = map mkFastString ["alpha", ['\x80', '\xff'], "alpha", ""]
    B.putBinFileWithDict "faststring-dictionary.bin" (error "unused module field") strings
    dictionary <- B.getBinFileWithDict "faststring-dictionary.bin"
    check "interface dictionaries preserve bytes and interned identities"
        (map unpackFS dictionary == map unpackFS strings
         && map uniqueOfFS dictionary == map uniqueOfFS strings)
    putStrLn "ghc622-binary-consumer-ok"
