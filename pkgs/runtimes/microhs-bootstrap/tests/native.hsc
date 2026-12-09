#include <limits.h>
#include <sys/socket.h>
#include <signal.h>
#include <fcntl.h>
#include <sys/time.h>
#if TVP_ANSWER != 42
#error declared CPP integration failed
#endif
module Main where
import ByteStringChecks (byteStringChecks, byteStringPipeChecks)
import ProcessChecks (processChecks)
import StorableChecks (storableChecks)
import SeekChecks (seekChecks, seekPipeChecks)
import AllocationCleanupChecks (allocationCleanupChecks)
import SignalChecks (signalMode)
import BlockIOChecks (blockIOChecks, blockIOFdChecks, blockIOPipeChecks)
import System.Environment (getArgs)
import qualified System.Process as Process
import System.Exit (exitWith)
import Foreign.C.Types (CInt, CSize, CLong, CTime, CSUSeconds)
import Foreign.C.String (CString, peekCString)
import Foreign.C.Error (Errno(..), eNOENT, eRANGE, errnoToIOError)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Storable (peekByteOff, pokeByteOff)
import System.IO (hPutStrLn, stderr)
import System.IO.Error (IOException(..), isDoesNotExistError)
foreign import ccall "stdlib.h abs" c_abs :: CInt -> CInt
foreign import ccall "string.h strerror_r"
  c_errorMessage :: CInt -> CString -> CSize -> IO CInt
errnoValue :: Errno -> CInt
errnoValue (Errno value) = value
storableFacts :: [Int]
storableFacts =
  [ (#const CHAR_MIN), (#const CHAR_MAX), (#const SCHAR_MIN), (#const SCHAR_MAX)
  , (#const UCHAR_MAX), (#const SHRT_MIN), (#const SHRT_MAX), (#const USHRT_MAX)
  , (#const sizeof(char)), (#const sizeof(short))
  , (#const sizeof(suseconds_t)), (#const __alignof__(suseconds_t))
  ]
seekFacts :: [Int]
seekFacts = [(#const O_RDONLY), (#const O_RDWR), (#const (O_RDWR | O_APPEND))]
blockIOFacts :: [Int]
blockIOFacts = [(#const O_RDONLY), (#const O_RDWR), (#const O_WRONLY)]
main = do
  args <- getArgs
  handled <- signalMode args
  if handled then return () else case args of
    ["bytestring-pipe"] -> byteStringPipeChecks
    ["process-forward"] -> Process.system "exit 7" >>= exitWith
    ["process-signal"] -> print (#const SIGTERM)
    ["storable-facts"] -> print storableFacts
    ["seek-facts"] -> print seekFacts
    ["block-io-facts"] -> print blockIOFacts
    ["block-io-pipe"] -> blockIOPipeChecks
    ["seek-pipe"] -> seekPipeChecks
    _ -> nativeChecks

nativeChecks = do
  byteStringChecks
  processChecks (#const SIGTERM)
  storableChecks storableFacts
  timevalStorableChecks
  allocationCleanupChecks
  seekChecks seekFacts
  blockIOChecks
  blockIOFdChecks blockIOFacts
  (status, message) <- allocaBytes 512 $ \buffer -> do
    status <- c_errorMessage (errnoValue eNOENT) buffer 512
    message <- if status == 0 then peekCString buffer else return ""
    return (status, message)
  shortStatus <- allocaBytes 1 $ \buffer ->
    c_errorMessage (errnoValue eNOENT) buffer 1
  let ioErrorValue = errnoToIOError "fixture" eNOENT Nothing (Just "missing")
  if (#const CHAR_BIT) == (8 :: Int) && (#const sizeof(struct ucred)) > (0 :: Int)
    && status == 0 && not (null message) && shortStatus == errnoValue eRANGE
    && isDoesNotExistError ioErrorValue && ioe_description ioErrorValue == message
  then print (c_abs (-TVP_ANSWER))
  else error "installed native preprocessing/FFI/errno integration failed"

timevalStorableChecks :: IO ()
timevalStorableChecks = do
  hPutStrLn stderr "microhs storable: actual timeval field offsets and independent C-long storage"
  if (#const sizeof(suseconds_t)) == (#const sizeof(long))
    && (#const __alignof__(suseconds_t)) == (#const __alignof__(long))
    && (#const ((suseconds_t)-1 < 0)) == (1 :: Int)
  then allocaBytes (#const sizeof(struct timeval)) $ \buffer -> do
    (#poke struct timeval,tv_sec) buffer (17 :: CTime)
    (#poke struct timeval,tv_usec) buffer (fromInteger (-4294967297) :: CSUSeconds)
    raw <- peekByteOff buffer (#offset struct timeval,tv_usec) :: IO CLong
    pokeByteOff buffer (#offset struct timeval,tv_usec) (fromInteger 4294967297 :: CLong)
    usec <- (#peek struct timeval,tv_usec) buffer :: IO CSUSeconds
    sec <- (#peek struct timeval,tv_sec) buffer :: IO CTime
    if raw == fromInteger (-4294967297) && usec == fromInteger 4294967297 && sec == 17
    then return ()
    else error "CSUSeconds does not preserve the actual timeval field and adjacent time_t"
  else error "timeval CSUSeconds check requires the qualified GNU signed-long layout"
