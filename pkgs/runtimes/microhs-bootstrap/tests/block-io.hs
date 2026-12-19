module BlockIOChecks (blockIOChecks, blockIOFdChecks, blockIOPipeChecks) where

import Control.Exception (bracket)
import qualified Data.ByteString as B
import Data.Word (Word8)
import Foreign.C.Error (Errno(..), eISDIR, eNOSPC, throwErrno)
import Foreign.C.String (CString, withCAString)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Marshal.Array (peekArray, pokeArray)
import Foreign.Ptr (Ptr, nullPtr, plusPtr)
import System.Directory (removeFile)
import System.IO
import System.IO.Error
  (IOError, IOErrorType(..), ioeGetErrorType, ioeGetHandle,
   ioeGetLocation, ioe_errno, tryIOError)
import System.IO.Internal (BFILE, HandleState(..), mkHandle)
import qualified System.IO.Transducers as Transducers

-- These are existing runtime entries in both native and serialized consumers.
-- The caller obtains the actual open flags from its native header facts.
foreign import ccall "open" c_open :: CString -> Int -> Int -> IO Int
foreign import ccall "add_fd" c_addFd :: Int -> IO (Ptr BFILE)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("microhs block IO: " ++ name)
  if ok then return () else error name

position :: String -> Handle -> Integer -> IO ()
position name h expected = do
  actual <- hTell h
  check name (actual == expected)

eof :: String -> Handle -> Bool -> IO ()
eof name h expected = do
  first <- hIsEOF h
  again <- hIsEOF h
  check (name ++ " repeated EOF probes preserve unread input")
    (first == expected && again == expected)

errorMatches :: String -> IOErrorType -> Handle -> IOError -> Bool
errorMatches operation typ h e =
  ioeGetErrorType e == typ && ioeGetHandle e == Just h
    && (null operation || ioeGetLocation e == operation)

rejected :: String -> String -> IOErrorType -> Handle -> IO a -> IO ()
rejected name operation typ h action = do
  result <- tryIOError action
  check name (case result of
    Left e -> errorMatches operation typ h e
    Right _ -> False)

nativeRejected :: String -> String -> IOErrorType -> Errno -> Handle -> IO a -> IO ()
nativeRejected name operation typ (Errno nativeErrno) h action = do
  result <- tryIOError action
  check name (case result of
    Left e -> errorMatches operation typ h e && ioe_errno e == Just nativeErrno
    Right _ -> False)

withBytes :: [Word8] -> (Ptr Word8 -> IO a) -> IO a
withBytes bytes action = allocaBytes (length bytes) $ \p -> do
  pokeArray p bytes
  action p

putBytes :: Handle -> [Word8] -> IO ()
putBytes h bytes = withBytes bytes $ \p -> hPutBuf h p (length bytes)

-- Both boundaries and every byte beyond the returned count must stay intact.
-- The expectation comes from the fixture, independently of hGetBuf's result.
getBytes :: String -> Handle -> Int -> [Word8] -> IO ()
getBytes name h requested expected = allocaBytes (requested + 2) $ \p -> do
  pokeArray p (replicate (requested + 2) (165 :: Word8))
  actual <- hGetBuf h (p `plusPtr` 1) requested
  memory <- peekArray (requested + 2) p
  check name (actual == length expected && memory ==
    165 : expected ++ replicate (requested - length expected + 1) 165)

openFd :: FilePath -> Int -> HandleState -> IO Handle
openFd name flags mode = do
  fd <- withCAString name $ \path -> c_open path flags 0
  if fd < 0 then throwErrno "block IO fixture open" else do
    raw <- c_addFd fd
    mkHandle name raw mode

buffered :: IO Handle -> IO Handle
buffered open = open >>= Transducers.addBuffer (BlockBuffering (Just 16))

blockIOChecks :: IO ()
blockIOChecks = do
  roundTrip "binary FILE" "block-io.binary" openBinaryFile
  roundTrip "text FILE" "block-io.text" openFile
  roundTrip "buffered FILE" "block-io.buffered" (\name mode ->
    buffered (openBinaryFile name mode))
  textWriteChecks "text FILE" "block-io.mixed-text" openFile
  utf8Checks "text FILE" (\name -> openFile name ReadMode)
  outerBufferChecks
  argumentChecks
  handleStateChecks
  transducerChecks
  directoryChecks "FILE" (openBinaryFile "." ReadMode)
  deferredFullChecks "FILE" (openBinaryFile "/dev/full" WriteMode)

-- Buffer above UTF8 retains its existing nonseekable contract. Exercise its
-- actual character/raw-byte behavior without imposing hTell/hSeek support.
outerBufferChecks :: IO ()
outerBufferChecks = do
  let name = "block-io.outer-buffer"
  bracket (buffered (openFile name WriteMode)) hClose $ \h -> do
    hPutChar h '\x03bb'
    putBytes h [0,255,128,192,128]
    hPutChar h '\x03bb'
  bracket (buffered (openFile name ReadMode)) hClose $ \h -> do
    eof "buffer above UTF8 before Unicode input" h False
    ahead <- hLookAhead h
    check "buffer above UTF8 preserves full Unicode lookahead" (ahead == '\x03bb')
    eof "buffer above UTF8 with decoded lookahead" h False
    getBytes "buffer above UTF8 replays the original first Unicode byte" h 1 [206]
    eof "buffer above UTF8 with split Unicode bytes" h False
    getBytes "buffer above UTF8 retains a split continuation byte" h 1 [187]
    getBytes "buffer above UTF8 preserves raw NUL and invalid UTF8 bytes"
      h 5 [0,255,128,192,128]
    after <- hGetChar h
    check "buffer above UTF8 keeps text decoding after raw input" (after == '\x03bb')
    eof "buffer above UTF8 at end" h True
    getBytes "buffer above UTF8 reports actual raw EOF" h 1 []
  actual <- B.readFile name
  check "buffer above UTF8 emits actual Unicode and raw bytes without narrowing"
    (B.unpack actual == [206,187,0,255,128,192,128,206,187])
  removeFile name

transducerChecks :: IO ()
transducerChecks = mapM_ roundTripCodec
  [ ("LZ77", Transducers.addLZ77), ("RLE", Transducers.addRLE)
  , ("BWT", Transducers.addBWT), ("Base64", Transducers.addBase64)
  , ("LZMA", Transducers.addLZMA), ("CRLF", Transducers.addCRLF)
  ]
  where
    roundTripCodec (label, transform) = do
      let name = "block-io.codec"
          bytes = take 515 (cycle ([0..255] :: [Word8]))
      bracket (openBinaryFile name WriteMode >>= transform) hClose $ \h ->
        putBytes h bytes
      bracket (openBinaryFile name ReadMode >>= transform) hClose $ \h -> do
        eof (label ++ " before transformed input") h False
        ahead <- hLookAhead h
        check (label ++ " decoded lookahead keeps the first logical byte") (ahead == '\0')
        eof (label ++ " with transformed lookahead") h False
        getBytes (label ++ " keeps its logical transformation for raw buffer IO")
          h 521 bytes
        eof (label ++ " at transformed end") h True
        getBytes (label ++ " ends at actual transformed-stream EOF") h 1 []
      removeFile name

blockIOFdChecks :: [Int] -> IO ()
blockIOFdChecks facts = case facts of
  [readOnly, readWrite, writeOnly] -> do
    let openReadWrite name _ = openFd name readWrite HReadWrite
        openBuffered name mode = buffered (openReadWrite name mode)
        openText name mode = openBuffered name mode >>= Transducers.addUTF8
    -- roundTrip creates its fixture before opening an O_RDWR descriptor.
    roundTrip "FD" "block-io.fd" openReadWrite
    roundTrip "buffered FD" "block-io.fd-buffered" openBuffered
    roundTrip "buffered UTF8 FD" "block-io.fd-utf8" openText
    textWriteChecks "buffered UTF8 FD" "block-io.fd-mixed-text" openText
    utf8Checks "buffered UTF8 FD" (\name ->
      buffered (openFd name readOnly HRead) >>= Transducers.addUTF8)
    directoryChecks "FD" (openFd "." readOnly HRead)
    bracket (openFd "/dev/full" writeOnly HWrite) hClose $ \h ->
      withBytes [0,255,128] $ \p -> do
        nativeRejected "unbuffered FD reports a real failed block write"
          "hPutBuf" ResourceExhausted eNOSPC h (hPutBuf h p 3)
        bytes <- peekArray 3 p
        check "failed write leaves the caller's bytes unchanged" (bytes == [0,255,128])
    deferredFullChecks "buffered FD"
      (buffered (openFd "/dev/full" writeOnly HWrite))
  _ -> error "expected actual O_RDONLY, O_RDWR and O_WRONLY header facts"

-- The controller writes two bytes, waits while this request remains pending,
-- then supplies the other two and closes the real pipe. This distinguishes a
-- short native read from the documented count-or-EOF result of hGetBuf.
blockIOPipeChecks :: IO ()
blockIOPipeChecks = do
  putStrLn "block-io-pipe-ready"
  hFlush stdout
  eof "nonseekable pipe with raw NUL input" stdin False
  getBytes "partial pipe reads accumulate the full raw request" stdin 4 [0,128,255,1]
  eof "nonseekable pipe after writer close" stdin True
  standardEOF <- isEOF
  check "isEOF checks the same stdin pipe" standardEOF
  getBytes "pipe EOF returns zero after its exact final raw bytes" stdin 3 []
  putStrLn "block-io-pipe-ok"
  hFlush stdout

roundTrip :: String -> FilePath -> (FilePath -> IOMode -> IO Handle) -> IO ()
roundTrip label name open = do
  -- The bulk request crosses both stdio and BFILE buffer boundaries. It includes
  -- raw NUL, high bytes, invalid UTF8 and literal CR/LF on every endpoint.
  let bytes = take 8192 (cycle [0,255,128,192,193,245,206,187,226,130,172,13,10,65])
      patched = [0,90,255] ++ drop 3 bytes
  B.writeFile name B.empty
  bracket (open name ReadWriteMode) hClose $ \h -> do
    putBytes h bytes
    position (label ++ " bulk write counts file bytes") h 8192
    hSeek h AbsoluteSeek 1
    putBytes h [90,255]
    hSeek h AbsoluteSeek 0
    eof (label ++ " before raw input") h False
    position (label ++ " EOF probe leaves the logical byte position unchanged") h 0
    getBytes (label ++ " raw block read preserves all 8192 bytes and its canaries")
      h 8201 patched
    position (label ++ " short EOF return records the actual byte count") h 8192
    eof (label ++ " after exact raw input") h True
    getBytes (label ++ " EOF returns zero without touching memory") h 5 []
    hSeek h AbsoluteSeek 1
    next <- hGetChar h
    position (label ++ " raw-to-character read has the correct offset") h 2
    check (label ++ " text and raw reads interleave") (next == 'Z')
    hSeek h RelativeSeek (-1)
    getBytes (label ++ " seek after mixed input replays the same raw bytes") h 2 [90,255]
    hSeek h SeekFromEnd 0
    hPutChar h '!'
    putBytes h [0,254]
    hFlush h
    position (label ++ " character and raw writes interleave") h 8195
  actual <- B.readFile name
  check (label ++ " reopened output contains the exact raw byte sequence")
    (B.unpack actual == patched ++ [33,0,254])
  removeFile name

textWriteChecks :: String -> FilePath -> (FilePath -> IOMode -> IO Handle) -> IO ()
textWriteChecks label name open = do
  B.writeFile name B.empty
  bracket (open name ReadWriteMode) hClose $ \h -> do
    hPutChar h '\x03bb'
    position (label ++ " text output still encodes Unicode before a raw write") h 2
    putBytes h [0,255,128]
    hPutChar h '\x03bb'
    eof (label ++ " at end after pending output") h True
    position (label ++ " text output still encodes Unicode after a raw write") h 7
    hSeek h AbsoluteSeek 0
    before <- hGetChar h
    getBytes (label ++ " mixed text/raw output retains invalid UTF8 bytes literally")
      h 3 [0,255,128]
    after <- hGetChar h
    check (label ++ " text decoding remains active around a raw read")
      (before == '\x03bb' && after == '\x03bb')
  actual <- B.readFile name
  check (label ++ " mixed Unicode and raw writes preserve the actual file bytes")
    (B.unpack actual == [206,187,0,255,128,206,187])
  removeFile name

utf8Checks :: String -> (FilePath -> IO Handle) -> IO ()
utf8Checks label openText = do
  let name = "block-io.pending"
  B.writeFile name (B.pack [0,192,128,206,187,226,130,65,66])
  bracket (openText name) hClose $ \h -> do
    eof (label ++ " before raw NUL") h False
    rawNul <- hLookAhead h
    position (label ++ " raw NUL lookahead retains byte position") h 0
    getBytes (label ++ " block input replays a pending raw NUL exactly") h 1 [0]
    modifiedNul <- hLookAhead h
    position (label ++ " modified NUL lookahead retains its original width") h 1
    getBytes (label ++ " block input preserves modified NUL's two raw bytes") h 2 [192,128]
    lambda <- hLookAhead h
    position (label ++ " decoded lookahead stays logically unread") h 3
    eof (label ++ " with decoded Unicode lookahead") h False
    position (label ++ " EOF probe preserves decoded lookahead position") h 3
    zero <- hGetBuf h nullPtr 0
    position (label ++ " zero read preserves decoded lookahead") h 3
    getBytes (label ++ " partial block input splits a pending Unicode character by bytes")
      h 1 [206]
    position (label ++ " partial raw read advances by one byte") h 4
    eof (label ++ " with a pending continuation byte") h False
    getBytes (label ++ " the remaining original continuation byte is retained") h 1 [187]
    position (label ++ " complete raw replay accounts for both UTF8 bytes") h 5
    check (label ++ " ordinary text decoding remains intact before raw input")
      (rawNul == '\0' && modifiedNul == '\0' && lambda == '\x03bb' && zero == 0)
    eof (label ++ " before malformed UTF8") h False
    position (label ++ " EOF probe does not decode or consume malformed bytes") h 5
    rejected (label ++ " malformed lookahead keeps its typed decoding error")
      "" InvalidArgument h (hLookAhead h)
    position (label ++ " failed decoding consumes only its first malformed byte") h 6
    eof (label ++ " with malformed decoder pending bytes") h False
    position (label ++ " EOF probe preserves malformed decoder pending position") h 6
    getBytes (label ++ " raw input preserves malformed decoder pending bytes and read-ahead")
      h 8 [130,65,66]
    position (label ++ " pending raw bytes end at their actual file offset") h 9
    eof (label ++ " after text and raw input") h True
    getBytes (label ++ " raw EOF remains distinct from malformed input") h 1 []
    hSeek h AbsoluteSeek 3
    lambdaAgain <- hGetChar h
    check (label ++ " seek after raw input resets the text decoder") (lambdaAgain == '\x03bb')
  removeFile name

argumentChecks :: IO ()
argumentChecks = do
  let name = "block-io.arguments"
  B.writeFile name (B.pack [65,66,67])
  -- openBinaryFile ReadWriteMode truncates, so initialize this handle directly.
  bracket (openBinaryFile name ReadWriteMode) hClose $ \h -> do
    putBytes h [65,66,67]
    hSeek h AbsoluteSeek 1
    pending <- hLookAhead h
    allocaBytes 4 $ \p -> do
      pokeArray p (replicate 4 (165 :: Word8))
      zero <- hGetBuf h p 0
      nullZero <- hGetBuf h nullPtr 0
      hPutBuf h p 0
      hPutBuf h nullPtr 0
      rejected "negative read count is typed before accessing memory" "hGetBuf" InvalidArgument h
        (hGetBuf h p (-1))
      rejected "negative write count is typed before accessing memory" "hPutBuf" InvalidArgument h
        (hPutBuf h p (-1))
      rejected "minimum Int read count cannot become an unsigned request" "hGetBuf" InvalidArgument h
        (hGetBuf h p (minBound :: Int))
      rejected "minimum Int write count cannot become an unsigned request" "hPutBuf" InvalidArgument h
        (hPutBuf h p (minBound :: Int))
      memory <- peekArray 4 p
      check "zero and invalid requests leave all caller memory unchanged"
        (zero == 0 && nullZero == 0 && memory == replicate 4 165)
    position "zero and invalid requests preserve the logical file position" h 1
    next <- hGetChar h
    check "zero and invalid requests preserve pending lookahead" (pending == 'B' && next == 'B')
  bytes <- B.readFile name
  check "zero and invalid writes preserve the actual file contents" (B.unpack bytes == [65,66,67])
  removeFile name

handleStateChecks :: IO ()
handleStateChecks = do
  let name = "block-io.handles"
  B.writeFile name B.empty
  withBytes [165] $ \p -> do
    bracket (openBinaryFile name WriteMode) hClose $ \h -> do
      rejected "EOF probe on an output handle is typed" "hIsEOF" IllegalOperation h (hIsEOF h)
      rejected "read on an output handle is typed" "hGetBuf" IllegalOperation h (hGetBuf h p 1)
      zero <- hGetBuf h nullPtr 0
      check "zero read does not inspect an output handle" (zero == 0)
    bracket (openBinaryFile name ReadMode) hClose $ \h -> do
      eof "empty readable file" h True
      rejected "write on an input handle is typed" "hPutBuf" IllegalOperation h (hPutBuf h p 1)
      hPutBuf h nullPtr 0
    closed <- openBinaryFile name ReadMode
    hClose closed
    rejected "closed EOF probe is typed before touching released stream memory"
      "hIsEOF" IllegalOperation closed (hIsEOF closed)
    rejected "closed read is typed before touching released stream memory"
      "hGetBuf" IllegalOperation closed (hGetBuf closed p 1)
    rejected "closed write is typed before touching released stream memory"
      "hPutBuf" IllegalOperation closed (hPutBuf closed p 1)
    zero <- hGetBuf closed nullPtr 0
    hPutBuf closed nullPtr 0
    check "zero operations do not inspect a closed handle" (zero == 0)
    semi <- openBinaryFile name ReadMode
    contents <- hGetContents semi
    check "empty lazy input reaches the existing semi-closed state" (null contents)
    rejected "semi-closed EOF probe is typed" "hIsEOF" IllegalOperation semi (hIsEOF semi)
    rejected "semi-closed read is typed" "hGetBuf" IllegalOperation semi (hGetBuf semi p 1)
    rejected "semi-closed write is typed" "hPutBuf" IllegalOperation semi (hPutBuf semi p 1)
    hClose semi
    semiClosed <- hIsClosed semi
    check "explicit close completes the semi-closed handle transition" semiClosed
    hClose semi
    memory <- peekArray 1 p
    check "wrong-mode and closed reads preserve the caller's memory" (memory == [165])
  removeFile name

directoryChecks :: String -> IO Handle -> IO ()
directoryChecks label openDirectory = bracket openDirectory hClose $ \h ->
  withBytes [165] $ \p -> do
    nativeRejected (label ++ " EOF probe reports EISDIR instead of EOF")
      "hIsEOF" InappropriateType eISDIR h (hIsEOF h)
    nativeRejected (label ++ " repeated EOF probe preserves the actual read error")
      "hIsEOF" InappropriateType eISDIR h (hIsEOF h)
    nativeRejected (label ++ " directory read reports EISDIR instead of EOF")
      "hGetBuf" InappropriateType eISDIR h (hGetBuf h p 1)
    nativeRejected (label ++ " a repeated native read failure stays distinct from EOF")
      "hGetBuf" InappropriateType eISDIR h (hGetBuf h p 1)
    memory <- peekArray 1 p
    check (label ++ " native read errors leave the buffer unchanged") (memory == [165])

closeAfterFailure :: Handle -> IO ()
closeAfterFailure h = do
  -- A failed flush can leave output pending. Cleanup may encounter the same
  -- native error again; the separately fresh close check below asserts it.
  _ <- tryIOError (hClose h)
  return ()

deferredFullChecks :: String -> IO Handle -> IO ()
deferredFullChecks label openFull = do
  bracket openFull closeAfterFailure $ \h -> do
    -- Prime the existing character buffer explicitly: hPutBuf may legally
    -- transfer directly rather than retaining a small write in that buffer.
    hPutStr h "deferred"
    nativeRejected (label ++ " deferred output failure reaches hFlush")
      "hFlush" ResourceExhausted eNOSPC h (hFlush h)
  bracket openFull closeAfterFailure $ \h -> do
    hPutStr h "deferred"
    nativeRejected (label ++ " deferred output failure reaches hClose")
      "hClose" ResourceExhausted eNOSPC h (hClose h)
    closed <- hIsClosed h
    check (label ++ " failed close still closes and detaches the handle") closed
    hClose h
