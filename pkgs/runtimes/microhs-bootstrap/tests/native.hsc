#include <limits.h>
#include <sys/socket.h>
#include <signal.h>
#include <fcntl.h>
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
import Foreign.C.Types (CInt, CSize)
import Foreign.C.String (CString, peekCString)
import Foreign.C.Error (Errno(..), eNOENT, eRANGE, errnoToIOError)
import Foreign.Marshal.Alloc (allocaBytes)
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
