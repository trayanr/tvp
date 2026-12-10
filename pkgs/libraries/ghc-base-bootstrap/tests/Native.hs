module Main where

import Control.Concurrent
import Control.Exception (evaluate, try)
import Data.Array
import System.CPUTime
import System.Cmd (system)
import System.Directory
import System.Environment (getEnv)
import System.Exit (ExitCode(..))
import System.Mem (performGC)
import System.Posix.Signals
import System.Time
import Text.Regex

check :: String -> Bool -> IO ()
check name ok = if ok then return () else fail name

main :: IO ()
main = do
  let numbers = listArray (1, 4) [3, 5, 7, 11] :: Array Int Int
  check "array" (numbers ! 3 == 7 && sum (elems numbers) == 26)
  check "integer" ((2 ^ (100 :: Int) :: Integer) `div` (2 ^ (70 :: Int)) == 1073741824)
  failure <- try (evaluate (1 `div` 0 :: Int))
  check "exception" (case failure of Left _ -> True; Right _ -> False)

  createDirectory "base-fixture"
  writeFile "base-fixture/input" "haskell-base-622\n"
  contents <- readFile "base-fixture/input"
  check "file contents" (contents == "haskell-base-622\n")
  renameFile "base-fixture/input" "base-fixture/output"
  present <- doesFileExist "base-fixture/output"
  entries <- getDirectoryContents "base-fixture"
  check "directory" (present && "output" `elem` entries)
  check "regex" (matchRegex (mkRegex "^([a-z]+)-([a-z]+)-([0-9]+)$") "haskell-base-622"
                   == Just ["haskell", "base", "622"])

  expectedShell <- getEnv "TVP_EXPECTED_SYSTEM_SHELL"
  readlink <- getEnv "TVP_SYSTEM_READLINK"
  success <- system "PATH=; printf '%s\\n' 'space \"quote\" $dollar;*' > 'base-fixture/system output'"
  check "system success" (success == ExitSuccess)
  output <- readFile "base-fixture/system output"
  check "system quoting and file output" (output == "space \"quote\" $dollar;*\n")
  status <- system ("PATH=; '" ++ readlink ++ "' /proc/$$/exe > base-fixture/system-shell; "
                    ++ "printf '%s\\n' \"$0\" > base-fixture/system-argv0; exit 23")
  check "system nonzero exit status" (status == ExitFailure 23)
  actualShell <- readFile "base-fixture/system-shell"
  check "system declared shell" (actualShell == expectedShell ++ "\n")
  argv0 <- readFile "base-fixture/system-argv0"
  check "system POSIX shell argv0" (argv0 == "sh\n")
  removeFile "base-fixture/system output"
  removeFile "base-fixture/system-shell"
  removeFile "base-fixture/system-argv0"
  removeFile "base-fixture/output"
  removeDirectory "base-fixture"

  cpu <- getCPUTime
  check "CPU time" (cpu >= 0 && cpuTimePrecision > 0)
  let epoch = toUTCTime (TOD 0 0)
  check "UTC calendar" (ctYear epoch == 1970 && ctMonth epoch == January
                        && ctDay epoch == 1 && ctHour epoch == 0 && ctTZ epoch == 0)
  local <- toCalendarTime (TOD 0 0)
  check "explicit timezone" (ctYear local == 1970 && ctHour local == 0 && ctTZ local == 0)

  box <- newEmptyMVar
  forkIO (putMVar box (sum [1 .. 100 :: Int]))
  total <- takeMVar box
  check "concurrency" (total == 5050)
  signal <- newEmptyMVar
  previous <- installHandler sigUSR1 (Catch (putMVar signal True)) Nothing
  unblockSignals (addSignal sigUSR1 emptySignalSet)
  raiseSignal sigUSR1
  received <- takeMVar signal
  installHandler sigUSR1 previous Nothing
  check "POSIX signal" received
  performGC
  putStrLn "ghc-base-native-ok"
