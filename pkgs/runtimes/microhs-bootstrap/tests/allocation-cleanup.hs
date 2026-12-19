module AllocationCleanupChecks (allocationCleanupChecks) where

import Foreign.C.Types (CInt)
import Foreign.C.Error (eNOENT, errnoToIOError)
import Foreign.C.String (withCAString, withCAStringLen, withCString, withCStringLen)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Ptr (Ptr, castPtr)
import System.IO (hPutStrLn, stderr)
import System.IO.Error (IOException, ioError, ioeGetLocation, ioe_errno,
                        ioeSetErrorString, tryIOError)

foreign import ccall "cleanup-probe.h tvp_cleanup_reset"
  resetProbe :: IO ()
foreign import ccall "cleanup-probe.h tvp_cleanup_watch"
  watchPointer :: Ptr () -> IO ()
foreign import ccall "cleanup-probe.h tvp_cleanup_freed"
  releasedPointer :: IO CInt

-- The test-only linker wrapper observes the free of the exact pointer supplied
-- to the callback. Returning the right exception alone would not detect a leak.
allocationCleanupChecks :: IO ()
allocationCleanupChecks = do
  hPutStrLn stderr "microhs allocation: scoped buffers free on return and preserve callback exceptions"
  checkScope "allocaBytes" (allocaBytes 31)
  checkScope "withCAString" (\action -> withCAString "directory path" (action . castPtr))
  checkScope "withCAStringLen" (\action -> withCAStringLen "directory path" (\(p, _) -> action (castPtr p)))
  checkScope "withCString" (\action -> withCString "directory λ path" (action . castPtr))
  -- Keep the separate existing withCStringLen encoding choice outside this
  -- ownership check: this fixture checks its ASCII allocation lifecycle.
  checkScope "withCStringLen" (\action -> withCStringLen "directory path" (\(p, _) -> action (castPtr p)))

checkScope :: String -> ((Ptr () -> IO Int) -> IO Int) -> IO ()
checkScope name scoped = do
  resetProbe
  value <- scoped (\pointer -> watchPointer pointer >> return 37)
  released <- releasedPointer
  if value == 37 && released == 1 then return ()
  else error (name ++ ": normal callback return did not release its allocation")
  resetProbe
  let original :: IOException
      original = ioeSetErrorString
        (errnoToIOError "allocation-callback" eNOENT Nothing (Just "missing/λ"))
        "preserve this original callback error"
  result <- tryIOError (scoped (\pointer -> watchPointer pointer >> ioError original))
  releasedAfterError <- releasedPointer
  case result of
    Left actual | actual == original
      && ioeGetLocation actual == ioeGetLocation original
      && ioe_errno actual == ioe_errno original
      && releasedAfterError == 1 -> return ()
    _ -> error (name ++ ": callback error changed or its allocation was not released")
