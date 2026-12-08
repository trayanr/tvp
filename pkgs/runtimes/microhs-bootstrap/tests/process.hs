module ProcessChecks (processChecks) where

import qualified System.Cmd as Cmd
import qualified System.Process as Process
import System.Exit (ExitCode(..))
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("microhs process: " ++ name)
  if ok then return () else error name

processChecks :: Int -> IO ()
processChecks termSignal = do
  exits [0, 7, 125, 255]
  signalled <- Process.system "kill -TERM $$"
  oldSignalled <- Cmd.system "kill -TERM $$"
  check "signal termination is the negative actual SIGTERM in both modules"
    (termSignal > 0 && signalled == ExitFailure (negate termSignal)
      && oldSignalled == signalled)
  where
    exits [] = return ()
    exits (code : rest) = do
      actual <- Process.system ("exit " ++ show code)
      oldModule <- Cmd.system ("exit " ++ show code)
      let expected = if code == 0 then ExitSuccess else ExitFailure code
      check ("system decodes exit " ++ show code ++ " and System.Cmd agrees")
        (actual == expected && oldModule == expected)
      exits rest
