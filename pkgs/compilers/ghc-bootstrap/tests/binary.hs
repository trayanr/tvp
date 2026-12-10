module Main where

import qualified Binary as B
import Control.Exception (SomeException, bracket, try)
import Control.Monad (forM_, replicateM)
import qualified Data.Array.Byte as A
import Data.Bits (finiteBitSize)
import Data.Int (Int8, Int16, Int32)
import Data.Ratio ((%))
import Data.Word (Word, Word8, Word32)
import FastString
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Ptr (castPtr)
import Foreign.Storable (poke, peekByteOff)
import System.IO

check label ok = if ok then return () else error label

rejects :: String -> IO a -> IO ()
rejects label action = do
    result <- try (action >> return ()) :: IO (Either SomeException ())
    check label (case result of Left _ -> True; Right _ -> False)

-- These primitive/dictionary operations never demand the Module field.
memory size = B.openBinMem size (error "binary fixture: unexpected module demand")

main :: IO ()
main = do
    signed <- memory 1
    signedStart <- B.tellBin signed
    B.put_ signed (-1 :: Int8)
    B.put_ signed (-32768 :: Int16)
    B.put_ signed (-2147483648 :: Int32)
    B.writeBinMem signed "signed-widths.bin"
    B.seekBin signed signedStart
    signed8 <- B.get signed
    signed16 <- B.get signed
    signed32 <- B.get signed
    check "signed-width reads retain the high bit rather than overflowing"
        (signed8 == (-1 :: Int8) && signed16 == (-32768 :: Int16)
         && signed32 == (-2147483648 :: Int32))
    let bits = finiteBitSize (0 :: Word)
        smalls = [toInteger (minBound :: Int), -1, 0, 1, toInteger (maxBound :: Int)]
        positive = 2 ^ (2 * bits) + 2 ^ bits + 0x1234
        integers = smalls ++ [2 ^ bits, positive, negate (2 ^ bits), negate positive]
        bytes = [0 .. 255] :: [Word8]
    bh <- memory 1
    beginning <- B.tellBin bh
    mapM_ (B.put_ bh) integers
    B.writeBinMem bh "integer-sequence.bin"
    B.seekBin bh beginning
    recovered <- replicateM (length integers) (B.get bh)
    check "signed bounds and multiword Integer memory round trip" (recovered == integers)
    fromFile <- B.readBinMem "integer-sequence.bin"
    fileIntegers <- replicateM (length integers) (B.get fromFile)
    check "Integer file-to-memory round trip" (fileIntegers == integers)
    forM_ (zip [0 :: Int ..] integers) $ \(index, integer) ->
        integerWire ("integer-wire-" ++ show index ++ ".bin") bits integer

    raw <- memory 1
    start <- B.tellBin raw
    mapM_ (B.putByte raw) bytes
    B.writeBinMem raw "all-bytes.bin"
    B.seekBin raw start
    B.BA array <- B.getByteArray raw 256
    check "boxed byte arrays retain every byte" (map (A.indexWord8 array) [0 .. 255] == bytes)
    copy <- memory 1
    copyStart <- B.tellBin copy
    B.putByteArray copy array 256
    B.seekBin copy copyStart
    copied <- replicateM 256 (B.getByte copy)
    check "putByteArray copies the requested prefix" (copied == bytes)
    rejects "putByteArray rejects an overrun" (B.putByteArray copy array 257)
    bracket (openBinaryFile "file-bytes.bin" WriteMode) hClose $ \h -> do
        stream <- B.openBinIO_ h
        mapM_ (B.putByte stream) bytes
    bracket (openBinaryFile "file-bytes.bin" ReadMode) hClose $ \h -> do
        stream <- B.openBinIO_ h
        before <- B.isEOFBin stream
        beforeAgain <- B.isEOFBin stream
        position <- hTell h
        check "BinIO EOF probes preserve its first byte and logical position"
            (not before && not beforeAgain && position == 0)
        actual <- replicateM 256 (B.getByte stream)
        check "BinIO preserves NUL and high bytes" (actual == bytes)
        after <- B.isEOFBin stream
        afterAgain <- B.isEOFBin stream
        check "BinIO EOF probes detect actual file end" (after && afterAgain)
        rejects "BinIO reports EOF" (B.getByte stream)
    prefix <- memory 512
    mapM_ (B.putByte prefix) (take 17 bytes)
    prefixEnd <- B.tellBin prefix
    mapM_ (B.putByte prefix) (drop 17 bytes)
    B.seekBin prefix prefixEnd
    B.writeBinMem prefix "written-prefix.bin"

    paddingCase bits
    lazyHandle <- memory 1
    lazyStart <- B.tellBin lazyHandle
    B.lazyPut lazyHandle integers
    markerPosition <- B.tellBin lazyHandle
    B.put_ lazyHandle (0x1234abcd :: Word32)
    B.seekBin lazyHandle lazyStart
    delayed <- B.lazyGet lazyHandle
    afterSkip <- B.tellBin lazyHandle
    marker <- B.get lazyHandle
    check "lazyGet skips to the following value"
        (afterSkip == markerPosition && marker == (0x1234abcd :: Word32))
    check "lazy payload recovers multiword integers" (delayed == integers)
    ratioHandle <- memory 1
    ratioStart <- B.tellBin ratioHandle
    let ratios = [1 % 3, (-17) % 5] :: [Rational]
    B.put_ ratioHandle ratios
    B.seekBin ratioHandle ratioStart
    ratioResult <- B.get ratioHandle
    check "Ratio uses public numerator/denominator representation" (ratioResult == ratios)

    let strings = map mkFastString ["alpha", ['\x80', '\xff'], "alpha", ""]
    B.putBinFileWithDict "faststring-dictionary.bin" (error "unused module field") strings
    dictionary <- B.getBinFileWithDict "faststring-dictionary.bin"
    check "interface dictionaries retain strings and interned identities"
        (map unpackFS dictionary == map unpackFS strings
         && map uniqueOfFS dictionary == map uniqueOfFS strings)
    let unicode = mkFastString ['\0', '\x3bb', '\x1f600']
    check "Unicode FastString remains complete" (unpackFS unicode == ['\0', '\x3bb', '\x1f600'])
    rejects "upstream dictionary explicitly rejects its unsupported Unicode constructor"
        (B.putBinFileWithDict "unicode-rejected.bin" (error "unused module field") [unicode])
    putStrLn "ghc622-binary-consumer-ok"

integerWire :: FilePath -> Int -> Integer -> IO ()
integerWire filename bits integer = do
    bh <- memory 1
    start <- B.tellBin bh
    B.put_ bh integer
    B.writeBinMem bh filename
    B.seekBin bh start
    tag <- B.getByte bh
    if integer >= toInteger (minBound :: Int) && integer <= toInteger (maxBound :: Int) then do
        value <- B.get bh
        check "Integer tag zero has signed host Int payload" (tag == 0 && toInteger (value :: Int) == integer)
    else do
        count <- B.get bh
        size <- B.get bh
        B.BA array <- B.getByteArray bh size
        let wordBytes = bits `quot` 8
            needed = limbCount (2 ^ bits) (abs integer)
        check "Integer tag one has signed GMP limb count and byte-array size"
            (tag == 1 && count == (if integer < 0 then negate needed else needed)
             && size == needed * wordBytes && A.sizeOfByteArray array == size)
    B.seekBin bh start
    reread <- B.get bh
    check "wire inspection leaves a readable Integer" (reread == integer)

limbCount :: Integer -> Integer -> Int
limbCount base n = if n == 0 then 0 else 1 + limbCount base (n `quot` base)

paddingCase :: Int -> IO ()
paddingCase bits = do
    let wordBytes = bits `quot` 8
    little <- allocaBytes wordBytes $ \p -> do
        poke (castPtr p) (1 :: Word)
        first <- peekByteOff p 0 :: IO Word8
        return (first == 1)
    let limb = if little then 123 : replicate (wordBytes - 1) 0
                         else replicate (wordBytes - 1) 0 ++ [123]
    bh <- memory 1
    start <- B.tellBin bh
    B.putByte bh 1
    B.put_ bh (1 :: Int)
    B.put_ bh (2 * wordBytes)
    mapM_ (B.putByte bh) (limb ++ replicate wordBytes 255)
    B.putByte bh 42
    B.writeBinMem bh "integer-with-padding.bin"
    B.seekBin bh start
    integer <- B.get bh
    trailer <- B.getByte bh
    check "Integer decodes significant limbs and consumes allocation padding"
        (integer == (123 :: Integer) && trailer == 42)
