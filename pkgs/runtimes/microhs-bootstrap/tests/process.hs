module ProcessChecks (processChecks) where

import qualified System.Cmd as Cmd
import qualified System.Process as Process
import qualified System.Directory as Directory
import Control.Exception (bracket)
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.Exit (ExitCode(..))
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("microhs process: " ++ name)
  if ok then return () else error name

processChecks :: Int -> IO ()
processChecks termSignal = do
  temporaryDirectoryChecks
  captured <- Process.readProcess "cat" [] "microhs-process-input\n"
  check "readProcess preserves stdin/output through the selected Directory provider"
    (captured == "microhs-process-input\n")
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

temporaryDirectoryChecks :: IO ()
temporaryDirectoryChecks =
  bracket (mapM lookupEnv variables) restore $ \_ -> do
    setEnv "TMPDIR" "/tmp/microhs-first"
    setEnv "TNP" "/tmp/microhs-second"
    setEnv "TEMP" "/tmp/microhs-third"
    selected "/tmp/microhs-first"
    unsetEnv "TMPDIR"
    selected "/tmp/microhs-second"
    unsetEnv "TNP"
    selected "/tmp/microhs-third"
    unsetEnv "TEMP"
    selected "/tmp"
  where
    variables = ["TMPDIR", "TNP", "TEMP"]
    restore values = mapM_ reset (zip variables values)
    reset (name, Nothing) = unsetEnv name
    reset (name, Just value) = setEnv name value
    selected expected = do
      actual <- Directory.getTemporaryDirectory
      check ("temporary-directory precedence selects " ++ expected) (actual == expected)
