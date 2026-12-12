module ByteStringChecks (byteStringChecks, byteStringPipeChecks) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Lazy as L
import Data.Word (Word8)
import System.IO
  (Handle, IOMode(ReadMode), hClose, hIsClosed, hPutStrLn,
   openBinaryFile, stderr, stdin, withBinaryFile)
import System.IO.Error
  (IOErrorType(InvalidArgument), ioeGetErrorType, ioeGetHandle, tryIOError)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("microhs ByteString: " ++ name)
  if ok then return () else error name

-- Accept any nonempty chunk up to the requested bound, not a particular
-- implementation's chunk size. Reconstruct in linear space at EOF.
readChunks :: Handle -> IO [Word8]
readChunks h = loop []
  where
    loop chunks = do
      c <- B.hGetSome h 257
      if B.length c > 257 then error "hGetSome exceeded its requested bound"
        else if B.null c then return (concat (reverse chunks))
        else loop (B.unpack c : chunks)

byteStringChecks :: IO ()
byteStringChecks = do
  let bytes = B.pack (take 33001 (cycle [0, 10, 13, 127, 128, 195, 255] :: [Word8]))
  B.writeFile "bytestring.input" bytes
  h <- openBinaryFile "bytestring.input" ReadMode
  zero <- B.hGetSome h 0
  check "zero count returns empty without consuming input" (B.null zero)
  bad <- tryIOError (B.hGetSome h (-1))
  check "negative count is an InvalidArgument error for the owning handle"
    (case bad of
       Left e -> ioeGetErrorType e == InvalidArgument && ioeGetHandle e == Just h
       Right _ -> False)
  actual <- readChunks h
  check "bounded reads retain every binary byte" (actual == B.unpack bytes)
  end <- B.hGetSome h 257
  closed <- hIsClosed h
  check "EOF returns empty without closing the caller's handle" (B.null end && not closed)
  hClose h
  B.writeFile "bytestring.empty" B.empty
  withBinaryFile "bytestring.empty" ReadMode $ \emptyHandle -> do
    c <- B.hGetSome emptyHandle 10
    check "empty file returns EOF" (B.null c)
  lazyBytes <- L.readFile "bytestring.input"
  check "lazy file IO preserves bytes across the default chunk boundary"
    (L.unpack lazyBytes == B.unpack bytes)
  lazyEmpty <- L.readFile "bytestring.empty"
  check "lazy empty file terminates" (L.null lazyEmpty)

-- The producer keeps its writer open until this acknowledgement. A read that
-- tries to fill 64 bytes rather than returning available input will time out.
byteStringPipeChecks :: IO ()
byteStringPipeChecks = do
  first <- B.hGetSome stdin 64
  check "partial pipe input returns before the writer closes"
    (first == B.pack [120])
  writeFile "bytestring.ack" "ok\n"
  end <- B.hGetSome stdin 64
  check "pipe EOF returns empty" (B.null end)
