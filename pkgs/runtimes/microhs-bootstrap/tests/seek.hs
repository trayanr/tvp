module SeekChecks (seekChecks, seekPipeChecks) where

import Control.Exception (bracket)
import qualified Data.ByteString as B
import Foreign.C.Error (throwErrno)
import Foreign.C.String (CString, withCAString, withCAStringLen)
import Foreign.Ptr (Ptr)
import System.Directory (removeFile)
import System.IO
import System.IO.Error
  (IOErrorType(..), ioeGetErrorType, ioeGetHandle, ioeGetLocation, tryIOError)
import System.IO.Internal (BFILE, HandleState(..), mkHandle)
import qualified System.IO.Transducers as Transducers

-- Existing real runtime interfaces exercise native and serialized execution.
-- The caller supplies read/read-write/append flags from its native header.
foreign import ccall "open" c_open :: CString -> Int -> Int -> IO Int
foreign import ccall "add_fd" c_addFd :: Int -> IO (Ptr BFILE)
foreign import ccall "add_buf" c_addBuf :: Ptr BFILE -> Int -> IO (Ptr BFILE)
foreign import ccall "add_utf8" c_addUtf8 :: Ptr BFILE -> IO (Ptr BFILE)
foreign import ccall "add_crlf" c_addCrlf :: Ptr BFILE -> IO (Ptr BFILE)
foreign import ccall "openb_rd_mem" c_openMem :: CString -> Int -> IO (Ptr BFILE)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("microhs seek: " ++ name)
  if ok then return () else error name

position :: String -> Handle -> Integer -> IO ()
position name h expected = do
  actual <- hTell h
  check name (actual == expected)

rejected :: String -> String -> IOErrorType -> Handle -> IO a -> IO ()
rejected name operation typ h action = do
  result <- tryIOError action
  check name (case result of
    Left e -> ioeGetErrorType e == typ && ioeGetHandle e == Just h
      && (null operation || ioeGetLocation e == operation)
    Right _ -> False)

openFd :: FilePath -> Int -> HandleState
       -> (Ptr BFILE -> IO (Ptr BFILE)) -> IO Handle
openFd name flags mode transform = do
  fd <- withCAString name $ \path -> c_open path flags 0
  if fd < 0 then throwErrno "seek fixture open" else do
    raw <- c_addFd fd
    stream <- transform raw
    mkHandle name stream mode

seekChecks :: [Int] -> IO ()
seekChecks facts = case facts of
  [readOnly, readWrite, appendReadWrite] -> do
    binaryChecks
    sparseChecks
    descriptorChecks readOnly
    bufferedChecks readWrite
    publicBufferChecks readWrite
    appendChecks appendReadWrite
    utf8Checks "FILE UTF8" (\name -> openFile name ReadMode)
    utf8Checks "buffered FD UTF8" (\name ->
      openFd name readOnly HRead return
        >>= Transducers.addBuffer (BlockBuffering (Just 4))
        >>= Transducers.addUTF8)
    nonseekableChecks readOnly
    closedChecks
  _ -> error "expected actual O_RDONLY, O_RDWR and append-open header facts"

binaryChecks :: IO ()
binaryChecks = do
  hPutStrLn stderr "microhs seek: GHC-style binary interface backpatch and all seek modes"
  withBinaryFile "seek.binary" WriteMode $ \h -> do
    yes <- hIsSeekable h
    check "binary output is seekable" yes
    hPutStr h "0000DATA"
    position "buffered FILE writes have their logical position" h 8
    hSeek h AbsoluteSeek 0
    hPutStr h "0008"
    position "backpatching leaves the expected interface offset" h 4
    hSeek h SeekFromEnd 0
    position "end-relative seek retains the full output extent" h 8
    hSeek h RelativeSeek (-4)
    hPutStr h "END!"
    hFlush h
    size <- hFileSize h
    check "real existing hFileSize remains valid" (size == 8)
  bytes <- B.readFile "seek.binary"
  check "reopened interface bytes preserve backpatch and payload"
    (B.unpack bytes == [48,48,48,56,69,78,68,33])
  withBinaryFile "seek.binary" ReadMode $ \h -> do
    position "reopened input starts at zero" h 0
    first <- hGetChar h
    ahead <- hLookAhead h
    position "FILE ungetc lookahead does not advance logical position" h 1
    check "binary lookahead observes the next byte" (first == '0' && ahead == '0')
    hSeek h RelativeSeek 3
    next <- hGetChar h
    check "relative seek starts at the logical lookahead position" (next == 'E')
    pending <- hLookAhead h
    rejected "failed FILE relative seek retains libc ungetc state" "hSeek" InvalidArgument h
      (hSeek h RelativeSeek (-100))
    rejected "failed FILE end-relative seek retains libc ungetc state" "hSeek" InvalidArgument h
      (hSeek h SeekFromEnd (-100))
    position "both failed FILE seeks preserve the actual logical offset" h 5
    preserved <- hGetChar h
    check "failed FILE seeks preserve a distinct pending byte" (pending == 'N' && preserved == 'N')
    hSeek h SeekFromEnd (-1)
    lastByte <- hGetChar h
    check "negative end offset is supported" (lastByte == '!')
    rejected "binary EOF is a typed owning-handle error" "" EOF h (hGetChar h)
    position "EOF retains the end offset" h 8
    yes <- hIsSeekable h
    check "seekability query remains true at EOF" yes
    hSeek h AbsoluteSeek 0
    firstAgain <- hGetChar h
    check "successful seek clears FILE EOF state" (firstAgain == '0')
    rejected "negative absolute offset is rejected" "hSeek" InvalidArgument h
      (hSeek h AbsoluteSeek (-1))
    rejected "positive Integer overflow is rejected before truncation" "hSeek" InvalidArgument h
      (hSeek h AbsoluteSeek 9223372036854775808)
    rejected "negative Integer overflow is rejected before truncation" "hSeek" InvalidArgument h
      (hSeek h RelativeSeek (-9223372036854775809))
    position "invalid offsets leave the current position unchanged" h 1
    hSeek h AbsoluteSeek 32
    position "read-only seek may move beyond EOF" h 32
    hSeek h SeekFromEnd (-1)
    actualEnd <- hGetChar h
    check "end-relative seek uses actual EOF after a position beyond EOF" (actualEnd == '!')
  removeFile "seek.binary"

sparseChecks :: IO ()
sparseChecks = do
  let far = 4294967313 :: Integer
  hPutStrLn stderr "microhs seek: actual sparse file offset beyond 32 bits"
  withBinaryFile "seek.sparse" WriteMode $ \h -> do
    hSeek h AbsoluteSeek far
    position "64-bit seek does not truncate to a machine C int" h far
    hPutChar h 'Z'
    hFlush h
    size <- hFileSize h
    check "single sparse byte sets the actual wide file extent" (size == far + 1)
  withBinaryFile "seek.sparse" ReadMode $ \h -> do
    hSeek h SeekFromEnd (-1)
    lastByte <- hGetChar h
    check "wide offset survives close and reopen" (lastByte == 'Z')
    position "wide hTell survives native and serialized FFI" h (far + 1)
  removeFile "seek.sparse"

descriptorChecks :: Int -> IO ()
descriptorChecks readOnly = do
  B.writeFile "seek.fd" (B.pack [65,66,67,68,69])
  bracket (openFd "seek.fd" readOnly HRead return) hClose $ \h -> do
    yes <- hIsSeekable h
    check "actual file descriptor endpoint is seekable" yes
    ahead <- hLookAhead h
    position "FD unget byte is excluded from hTell" h 0
    check "FD lookahead sees the first byte" (ahead == 'A')
    hSeek h RelativeSeek 2
    third <- hGetChar h
    check "FD relative seek compensates for its pending byte" (third == 'C')
    aheadAgain <- hLookAhead h
    rejected "failed FD seek is a real native EINVAL" "hSeek" InvalidArgument h
      (hSeek h RelativeSeek (-100))
    position "failed FD seek preserves logical offset" h 3
    next <- hGetChar h
    check "failed FD seek preserves its pending byte" (aheadAgain == 'D' && next == 'D')
  removeFile "seek.fd"

bufferedChecks :: Int -> IO ()
bufferedChecks readWrite = do
  B.writeFile "seek.buffered" B.empty
  bracket (openFd "seek.buffered" readWrite HReadWrite return
      >>= Transducers.addBuffer (BlockBuffering (Just 4))) hClose $ \h -> do
    hPutStr h "abcd"
    yes <- hIsSeekable h
    underlying <- B.readFile "seek.buffered"
    check "seekability query does not force BFILE write-behind" (yes && B.null underlying)
    -- hTell may flush writes to discover the real O_APPEND position; only
    -- the capability query above promises to leave pending output untouched.
    position "BFILE pending writes have their correct logical offset" h 4
    hSeek h AbsoluteSeek 1
    hPutChar h 'Z'
    hSeek h SeekFromEnd 0
    position "seek flushes pending BFILE writes before moving" h 4
    hSeek h RelativeSeek (-2)
    third <- hGetChar h
    check "buffered write-to-read seek preserves actual bytes" (third == 'c')
    ahead <- hLookAhead h
    position "read-ahead and lookahead are excluded from hTell" h 3
    check "buffered lookahead sees the last byte" (ahead == 'd')
    hSeek h RelativeSeek (-2)
    aheadAgain <- hLookAhead h
    rejected "failed buffered seek retains unread data" "hSeek" InvalidArgument h
      (hSeek h RelativeSeek (-100))
    position "failed buffered seek retains its logical position" h 1
    actual <- hGetChar h
    check "failed buffered seek retains the exact cached character"
      (aheadAgain == 'Z' && actual == 'Z')
  bytes <- B.readFile "seek.buffered"
  check "buffered backpatch reaches the real descriptor" (B.unpack bytes == [97,90,99,100])
  removeFile "seek.buffered"

publicBufferChecks :: Int -> IO ()
publicBufferChecks readWrite = do
  B.writeFile "seek.public-buffer" B.empty
  let noBuffer = do
        original <- openFd "seek.public-buffer" readWrite HReadWrite return
        wrapped <- Transducers.addBuffer NoBuffering original
        check "public NoBuffering preserves the original handle" (wrapped == original)
        return wrapped
  bracket noBuffer hClose $ \h -> do
    hPutStr h "ab"
    actual <- B.readFile "seek.public-buffer"
    check "public NoBuffering writes directly" (B.unpack actual == [97,98])
    position "public NoBuffering retains actual file positions" h 2
  B.writeFile "seek.public-buffer" B.empty
  bracket (openFd "seek.public-buffer" readWrite HReadWrite return
      >>= Transducers.addBuffer LineBuffering) hClose $ \h -> do
    hPutStr h "ab"
    pending <- B.readFile "seek.public-buffer"
    check "public LineBuffering retains output before a newline" (B.null pending)
    hPutChar h '\n'
    flushed <- B.readFile "seek.public-buffer"
    check "public LineBuffering flushes a real newline" (B.unpack flushed == [97,98,10])
    position "public LineBuffering tracks the flushed position" h 3
    hSeek h AbsoluteSeek 0
    first <- hGetChar h
    check "public LineBuffering supports a seek followed by input" (first == 'a')
  B.writeFile "seek.public-buffer" B.empty
  bracket (openFd "seek.public-buffer" readWrite HReadWrite return
      >>= Transducers.addBuffer (BlockBuffering Nothing)) hClose $ \h -> do
    hPutStr h "abcd"
    pending <- B.readFile "seek.public-buffer"
    check "public default BlockBuffering retains short output" (B.null pending)
    hSeek h AbsoluteSeek 1
    hPutChar h 'Z'
    hSeek h AbsoluteSeek 0
    first <- hGetChar h
    second <- hGetChar h
    check "public default BlockBuffering preserves seek/backpatch contents"
      (first == 'a' && second == 'Z')
  B.writeFile "seek.public-buffer" B.empty
  bracket (openFd "seek.public-buffer" readWrite HReadWrite return
      >>= Transducers.addBuffer (BlockBuffering (Just 0))) hClose $ \h -> do
    hPutStr h "ab"
    actual <- B.readFile "seek.public-buffer"
    check "documented zero-byte buffer delegates writes exactly once"
      (B.unpack actual == [97,98])
    position "zero-byte buffer preserves direct output position" h 2
    hSeek h AbsoluteSeek 0
    ahead <- hLookAhead h
    position "zero-byte buffer still accounts for its lookahead" h 0
    hSeek h RelativeSeek 1
    second <- hGetChar h
    check "zero-byte buffer supports relative seek and direct input"
      (ahead == 'a' && second == 'b')
  removeFile "seek.public-buffer"

appendChecks :: Int -> IO ()
appendChecks appendReadWrite = do
  B.writeFile "seek.append" (B.pack [97,98,99])
  bracket (openFd "seek.append" appendReadWrite HWrite (\raw -> c_addBuf raw 4)) hClose $ \h -> do
    hPutStr h "XY"
    yes <- hIsSeekable h
    underlying <- B.readFile "seek.append"
    check "append seekability query leaves buffered output pending"
      (yes && B.unpack underlying == [97,98,99])
    position "buffered append hTell observes the actual appended position" h 5
    hSeek h AbsoluteSeek 0
    hPutChar h 'Z'
    position "append output follows the native append contract after a seek" h 6
  bytes <- B.readFile "seek.append"
  check "buffered append never overwrites existing file bytes"
    (B.unpack bytes == [97,98,99,88,89,90])
  removeFile "seek.append"

utf8Checks :: String -> (FilePath -> IO Handle) -> IO ()
utf8Checks label openText = do
  hPutStrLn stderr ("microhs seek: " ++ label ++ " actual byte positions and decoder state")
  B.writeFile "seek.utf8" (B.pack [65,0,192,128,206,187,240,157,132,158,90])
  bracket (openText "seek.utf8") hClose $ \h -> do
    first <- hGetChar h
    rawNull <- hLookAhead h
    rawNullAgain <- hLookAhead h
    position (label ++ " raw NUL lookahead has one-byte width") h 1
    check (label ++ " repeated lookahead is stable")
      (first == 'A' && rawNull == '\0' && rawNullAgain == '\0')
    _ <- hGetChar h
    modifiedNull <- hLookAhead h
    position (label ++ " modified NUL retains its actual two-byte width") h 2
    hSeek h RelativeSeek 0
    modifiedAgain <- hGetChar h
    position (label ++ " relative zero replays the modified NUL bytes") h 4
    check (label ++ " both NUL representations decode unchanged")
      (modifiedNull == '\0' && modifiedAgain == '\0')
    lambda <- hLookAhead h
    position (label ++ " multibyte lookahead is measured in file bytes") h 4
    hSeek h RelativeSeek 0
    lambdaAgain <- hGetChar h
    position (label ++ " two-byte Unicode advances by two") h 6
    music <- hLookAhead h
    rejected (label ++ " native failed seek preserves decoded lookahead")
      "hSeek" InvalidArgument h (hSeek h RelativeSeek (-100))
    position (label ++ " failed seek leaves the four-byte character pending") h 6
    musicAgain <- hGetChar h
    position (label ++ " four-byte Unicode advances by four") h 10
    check (label ++ " actual Unicode scalars survive seek and lookahead")
      (lambda == '\x03bb' && lambdaAgain == lambda
        && music == '\x1d11e' && musicAgain == music)
    hSeek h SeekFromEnd (-1)
    lastByte <- hGetChar h
    check (label ++ " end offset selects the actual final byte") (lastByte == 'Z')
  removeFile "seek.utf8"
  B.writeFile "seek.malformed" (B.pack [226,130,65,66])
  bracket (openText "seek.malformed") hClose $ \h -> do
    rejected (label ++ " malformed UTF8 preserves original typed read failure")
      "" InvalidArgument h (hGetChar h)
    position (label ++ " prefetched raw bytes remain logically unread") h 1
    rejected (label ++ " failed seek preserves malformed raw pending bytes")
      "hSeek" InvalidArgument h (hSeek h RelativeSeek (-100))
    position (label ++ " raw pending offset survives failure") h 1
    rejected (label ++ " next malformed byte was not lost")
      "" InvalidArgument h (hGetChar h)
    position (label ++ " each malformed raw byte advances by one") h 2
    ascii <- hGetChar h
    check (label ++ " prefetched ASCII remains in its original order") (ascii == 'A')
    hSeek h AbsoluteSeek 0
    rejected (label ++ " reset returns to the first malformed byte")
      "" InvalidArgument h (hGetChar h)
    hSeek h RelativeSeek 1
    asciiAgain <- hGetChar h
    check (label ++ " successful seek clears the decoder's raw pending stack")
      (asciiAgain == 'A')
  removeFile "seek.malformed"

nonseekableChecks :: Int -> IO ()
nonseekableChecks readOnly = do
  B.writeFile "seek.crlf" (B.pack [13,10,120])
  bracket (openFd "seek.crlf" readOnly HRead c_addCrlf) hClose $ \h -> do
    yes <- hIsSeekable h
    check "stateful CRLF transform explicitly reports nonseekable" (not yes)
    rejected "unsupported transformed tell is typed" "hTell" UnsupportedOperation h (hTell h)
    rejected "unsupported transformed seek is typed" "hSeek" UnsupportedOperation h
      (hSeek h AbsoluteSeek 0)
    first <- hGetChar h
    second <- hGetChar h
    check "rejected transformed positioning does not consume input" (first == '\n' && second == 'x')
  removeFile "seek.crlf"
  B.writeFile "seek.layer-order" (B.pack [206,187,120])
  bracket (openFd "seek.layer-order" readOnly HRead (\raw -> do
      utf8 <- c_addUtf8 raw
      c_addBuf utf8 4)) hClose $ \h -> do
    yes <- hIsSeekable h
    check "byte buffer outside a Unicode decoder reports nonseekable" (not yes)
    rejected "invalid byte/Unicode layer order cannot claim a byte offset"
      "hTell" UnsupportedOperation h (hTell h)
    rejected "invalid byte/Unicode layer order cannot claim a seek"
      "hSeek" UnsupportedOperation h (hSeek h AbsoluteSeek 0)
  removeFile "seek.layer-order"
  withCAStringLen "abc" $ \(bytes, count) -> do
    raw <- c_openMem bytes count
    bracket (mkHandle "memory seek fixture" raw HRead) hClose $ \h -> do
      yes <- hIsSeekable h
      check "internal memory stream explicitly reports nonseekable" (not yes)
      rejected "unsupported memory tell is typed" "hTell" UnsupportedOperation h (hTell h)
      rejected "unsupported memory seek is typed" "hSeek" UnsupportedOperation h
        (hSeek h AbsoluteSeek 0)
      first <- hGetChar h
      check "rejected memory positioning preserves the stream" (first == 'a')

closedChecks :: IO ()
closedChecks = do
  B.writeFile "seek.closed" B.empty
  h <- openBinaryFile "seek.closed" ReadMode
  hClose h
  rejected "closed seek is rejected before touching released C memory" "hSeek" IllegalOperation h
    (hSeek h AbsoluteSeek 0)
  rejected "closed tell is rejected before touching released C memory" "hTell" IllegalOperation h (hTell h)
  rejected "closed seekability query is typed" "hIsSeekable" IllegalOperation h (hIsSeekable h)
  semi <- openBinaryFile "seek.closed" ReadMode
  contents <- hGetContents semi
  check "empty lazy read enters the original semi-closed state" (null contents)
  rejected "semi-closed seek is rejected before touching released C memory" "hSeek" IllegalOperation semi
    (hSeek semi AbsoluteSeek 0)
  rejected "semi-closed tell is typed" "hTell" IllegalOperation semi (hTell semi)
  rejected "semi-closed seekability query is typed" "hIsSeekable" IllegalOperation semi (hIsSeekable semi)
  removeFile "seek.closed"

seekPipeChecks :: IO ()
seekPipeChecks = do
  first <- hLookAhead stdin
  yes <- hIsSeekable stdin
  check "actual pipe reports nonseekable without losing lookahead" (first == 'x' && not yes)
  rejected "actual pipe tell preserves ESPIPE as a typed IO error" "hTell" UnsupportedOperation stdin
    (hTell stdin)
  rejected "actual pipe seek preserves ESPIPE and cached input" "hSeek" UnsupportedOperation stdin
    (hSeek stdin RelativeSeek 0)
  actual <- hGetChar stdin
  check "failed pipe positioning does not consume the pending byte" (actual == 'x')
  rejected "pipe data terminates at the original EOF" "" EOF stdin (hGetChar stdin)
