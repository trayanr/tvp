module Checks (check, rejectedErrno, rejectedType) where

import Foreign.C.Error (Errno(..))
import qualified System.IO.Error as IO
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check label ok = do
  hPutStrLn stderr ("ghc-directory: " ++ label)
  if ok then return () else do
    hPutStrLn stderr ("ghc-directory: FAILED " ++ label)
    error label

rejectedErrno :: String -> Errno -> String -> FilePath -> IO a -> IO ()
rejectedErrno label (Errno expected) operation path action = do
  result <- IO.tryIOError (action >> return ())
  check label (case result of
    Left e -> IO.ioe_errno e == Just expected
      && IO.ioeGetLocation e == operation && IO.ioeGetFileName e == Just path
      && IO.ioeGetHandle e == Nothing
    Right _ -> False)

rejectedType :: String -> IO.IOErrorType -> String -> FilePath -> IO a -> IO ()
rejectedType label expected operation path action = do
  result <- IO.tryIOError (action >> return ())
  check label (case result of
    Left e -> IO.ioeGetErrorType e == expected
      && IO.ioeGetLocation e == operation && IO.ioeGetFileName e == Just path
      && IO.ioeGetHandle e == Nothing
    Right _ -> False)
