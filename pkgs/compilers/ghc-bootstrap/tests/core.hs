module Main where

import Control.Exception (SomeException, bracket, evaluate, try)
import Data.Array.Byte (newByteArray)
import FastMutInt
import FastString
import qualified IO as LegacyIO
import Foreign.C.String (withCAString)
import Foreign.Marshal.Alloc (allocaBytes)
import PrimPacked
import StringBuffer
import System.Environment (getArgs)
import System.IO (IOMode(..), hClose, hGetBuf, openBinaryFile)

check :: String -> Bool -> IO ()
check label ok = if ok then return () else error label

throws :: String -> IO a -> IO ()
throws label action = do
    result <- try (action >> return ()) :: IO (Either SomeException ())
    check label (case result of Left _ -> True; Right _ -> False)

main :: IO ()
main = do
    args <- getArgs
    case args of
      [path] -> run path
      _ -> error "usage: core-consumer TEMPORARY-FILE"

run :: FilePath -> IO ()
run path = do
    cleanup <- newFastMutInt
    LegacyIO.bracket_ (return 7) (writeFastMutInt cleanup) (return ())
    cleaned <- readFastMutInt cleanup
    check "historical bracket_ passes its acquired value to cleanup" (cleaned == 7)
    throws "historical bracket_ propagates failure after cleanup"
      (LegacyIO.bracket_ (return 11) (writeFastMutInt cleanup)
        (ioError (userError "cleanup fixture")))
    cleanedFailure <- readFastMutInt cleanup
    check "historical bracket_ performs real cleanup on failure" (cleanedFailure == 11)
    let narrow = ['\0', '\1', '\x7f', '\x80', '\xff']
        (n, ba) = packString narrow
        BA bytes = ba
    check "PrimPacked full byte range" (n == 5 && unpackNBytesBA ba n == narrow)
    check "PrimPacked slices and equality"
      (unpackNBytesBA (copySubStrBA ba 2 3) 3 == drop 2 narrow
       && eqStrPrefixBA (newByteArray [127,128,255]) bytes 2 3)
    throws "PrimPacked negative slice" (evaluate (copySubStrBA ba (-1) 1))
    throws "PrimPacked past-end slice" (evaluate (copySubStrBA ba 4 2))
    withCAString "pointer-bytes" $ \p -> do
      check "real C-string constructor"
        (unpackFS (mkFastString# p) == "pointer-bytes"
         && unpackFS (mkFastSubString p 8 5) == "bytes"
         && strLength (Ptr p) == 13
         && unpackLitString (mkLitString# p) == "pointer-bytes")
      check "real pointer offset"
        (unpackNBytesBA (copyPrefixStr (plusAddr# p 8) 5) 5 == "bytes")
      allocaBytes 4 $ \q -> do
        writeCharOffPtr (Ptr q) 0 '\xff'
        writeCharOffPtr (Ptr q) 1 '\0'
        writeCharOffPtr (Ptr q) 2 '\x80'
        writeCharOffPtr (Ptr q) 3 '\1'
        check "byte writes include NUL and high bytes"
          (unpackNBytesBA (copyPrefixStr q 4) 4 == ['\xff','\0','\x80','\1']
           && eqCharStrPrefix q q 4
           && eqStrPrefix q (newByteArray [255,0,128,1]) 4
           && eqCharStrPrefixBA q (newByteArray [9,255,0,128,1]) 1 4)
    let ascii = mkFastString "abc"
        fromBytes = mkFastSubStringBA# (newByteArray [120,97,98,99,121]) 1 3
        unicode = ['\0', '\x3bb', '\x1f600']
        wide = mkFastString unicode
        collisionA = mkFastString "ab"
        collisionB = mkFastString "ad"
    check "interned constructors share stable uniques"
      (uniqueOfFS ascii == uniqueOfFS fromBytes
       && uniqueOfFS wide == uniqueOfFS (mkFastStringInt (map fromEnum unicode))
       && unpackFS wide == unicode && lengthFS wide == 3
       && collisionA /= collisionB && uniqueOfFS collisionA /= uniqueOfFS collisionB
       && uniqueOfFS collisionA == uniqueOfFS (mkFastString "ab"))
    check "FastString operations retain bytes and Unicode"
      (unpackFS (tailFS wide) == tail unicode
       && indexFS wide 2 == '\x1f600'
       && headIntFS wide == 0
       && unpackFS (appendFS ascii wide) == "abc" ++ unicode
       && unpackFS (concatFS [ascii, wide]) == "abc" ++ unicode
       && unpackFS (consFS '\x3bb' ascii) == '\x3bb' : "abc"
       && mkFastString "\xff" < mkFastString "\x100"
       && nullFastString nilFS
       && unpackLitString (mkLitString "literal") == "literal")
    throws "FastString negative index" (evaluate (indexFS ascii (-1)))
    throws "FastString past-end index" (evaluate (indexFS wide 3))
    throws "FastString empty tail" (evaluate (tailFS nilFS))
    ref <- newFastMutInt
    writeFastMutInt ref 11
    old <- incFastMutInt ref
    oldBy <- incFastMutIntBy ref 7
    result <- readFastMutInt ref
    check "mutable increments return old value" (old == 11 && oldBy == 12 && result == 19)
    writeFastMutInt ref maxBound
    dynamicBound <- readFastMutInt ref
    check "host Int arithmetic wraps as the historical compiler requires"
      (dynamicBound + 1 == minBound)
    beforeWrap <- incFastMutInt ref
    wrapped <- readFastMutInt ref
    check "mutable increment preserves native Int# wraparound"
      (beforeWrap == maxBound && wrapped == minBound)
    buffer <- stringToStringBuffer narrow
    check "StringBuffer byte cursors"
      (currentChar buffer == '\0' && prevChar buffer 'x' == 'x'
       && lookAhead buffer 4 == '\xff'
       && prevChar (stepOn buffer) 'x' == '\0'
       && difference buffer (stepOnBy 3 buffer) == 3
       && lexemeToString (stepOn buffer) 4 == tail narrow
       && unpackFS (lexemeToFastString buffer 5) == narrow
       && atEnd (stepOnBy 5 buffer))
    throws "StringBuffer before-start lookahead" (evaluate (lookAhead buffer (-1)))
    throws "StringBuffer end lookahead" (evaluate (currentChar (stepOnBy 5 buffer)))
    throws "StringBuffer past-end movement" (evaluate (stepOnBy 6 buffer))
    throws "StringBuffer past-end lexeme" (evaluate (lexemeToString buffer 6))
    bracket (openBinaryFile path WriteMode) hClose $ \h -> hPutFS h (mkFastStringNarrow narrow)
    fileBuffer <- hGetStringBuffer path
    check "StringBuffer reads exact binary bytes" (lexemeToString fileBuffer 5 == narrow)
    bracket (openBinaryFile path ReadMode) hClose $ \h -> allocaBytes 5 $ \p -> do
        count <- hGetBuf h p 5
        check "hPutFS writes exact binary bytes" (count == 5 && eqStrPrefix p bytes 5)
    bracket (openBinaryFile path WriteMode) hClose $ \h -> hPutLitString h (mkLitString "literal") 7
    literalBuffer <- hGetStringBuffer path
    check "literal output uses real bytes" (lexemeToString literalBuffer 7 == "literal")
    bracket (openBinaryFile path WriteMode) hClose $ \h -> hPutFS h wide
    diagnostic <- hGetStringBuffer path
    let expected = "(UnicodeStr " ++ show (map fromEnum unicode) ++ ")"
    check "upstream Unicode diagnostic output" (lexemeToString diagnostic (length expected) == expected)
    bracket (openBinaryFile path WriteMode) hClose $ \_ -> return ()
    empty <- hGetStringBuffer path
    check "empty file is an empty buffer" (atEnd empty && lexemeToString empty 0 == "")
    putStrLn "ghc622-core-consumer-ok"
