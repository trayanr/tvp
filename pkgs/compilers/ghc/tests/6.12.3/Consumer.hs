module Main where

import Control.Concurrent (forkIO, newEmptyMVar, putMVar, takeMVar)
import qualified Control.Exception as Exception
import qualified Control.Exception.Extensible as CompatException
import Control.Monad (unless)
import qualified Control.Monad.State as State
import Data.Array
import qualified Data.ByteString.Char8 as Bytes
import qualified Data.Foldable as Foldable
import qualified Data.Generics as Generic
import Data.List (isInfixOf)
import qualified Data.Map as Map
import qualified Data.Sequence as Sequence
import Data.Time.Calendar (fromGregorian, toGregorian, addDays)
import qualified Distribution.Text as CabalText
import qualified Distribution.Version as Cabal
import GHC.Conc (forkOnIO, numCapabilities)
import System.Directory (doesFileExist, removeFile)
import System.Environment (getEnv)
import System.Exit (ExitCode(..))
import System.FilePath ((</>), takeFileName)
import System.IO (hPutStrLn, stderr)
import System.Locale (defaultTimeLocale)
import System.Mem (performGC)
import System.Posix.Process (getProcessID, forkProcess, executeFile, getProcessStatus, ProcessStatus(..))
import System.Process (readProcessWithExitCode, system)
import System.Random (mkStdGen, randomR)
import System.Time (ClockTime(..), toUTCTime, formatCalendarTime)
import Text.PrettyPrint (render, text, (<+>))

check label value = unless value (error label)

main = do
  check "array" (sum (elems (listArray (0, 2) [12, 14, 16] :: Array Int Int)) == 42)
  check "map" (Map.lookup 6 (Map.fromList [(6 :: Int, 42 :: Int)]) == Just 42)
  check "sequence" (Foldable.toList (Sequence.fromList [20 :: Int, 22]) == [20, 22])
  check "bytestring" (Bytes.unpack (Bytes.reverse (Bytes.pack "evitan")) == "native")
  check "floating exponent" ((read "4.2e1" :: Double) == 42)
  let huge = 2 ^ (150 :: Int) :: Integer
  check "Integer ABI arithmetic" (read (show huge) == huge && quotRem (-huge - 1) huge == (-1, -1))
  -- Read the mantissas at runtime so optimization cannot replace the Integer
  -- conversions. integer-simple imports both word encoders from the shared RTS.
  writeFile "integer-mantissa" "1267650600228229401496703205376"
  mantissaText <- readFile "integer-mantissa"
  let mantissa = read mantissaText :: Integer
  check "Integer mantissa to Double" ((encodeFloat mantissa (-90) :: Double) == 1024)
  check "negative Integer mantissa to Double" ((encodeFloat (-mantissa) (-90) :: Double) == -1024)
  check "Integer mantissa to Float" ((encodeFloat mantissa (-90) :: Float) == 1024)
  check "negative Integer mantissa to Float" ((encodeFloat (-mantissa) (-90) :: Float) == -1024)
  removeFile "integer-mantissa"
  check "generic constructor" (Generic.showConstr (Generic.toConstr (Just (42 :: Int))) == "Just")
  check "mtl state" (State.evalState (State.modify (+ 1) >> State.get) (41 :: Int) == 42)
  check "Cabal Text version" (CabalText.display (Cabal.Version [6, 12, 3] []) == "6.12.3")
  check "random fixed range" (fst (randomR (42 :: Int, 42) (mkStdGen 12345)) == 42)
  check "Gregorian leap date" (toGregorian (addDays 1 (fromGregorian 2000 2 28)) == (2000, 2, 29))
  check "old-time explicit UTC/locale" (formatCalendarTime defaultTimeLocale "%Y-%m-%d" (toUTCTime (TOD 946684800 0)) == "2000-01-01")
  check "pretty printer" (render (text "native" <+> text "42") == "native 42")
  check "filepath" (takeFileName ("native" </> "answer") == "answer")
  writeFile "native-file" "native-42"
  exists <- doesFileExist "native-file"
  contents <- readFile "native-file"
  check "directory/file round trip" (exists && contents == "native-42")
  removeFile "native-file"
  removed <- doesFileExist "native-file"
  check "directory removal" (not removed)
  caught <- Exception.try (Exception.evaluate (error "native-error" :: Int)) :: IO (Either Exception.ErrorCall Int)
  case caught of
    Left exception -> check "extensible exception" ("native-error" `isInfixOf` show exception)
    Right _ -> error "extensible exception was not thrown"
  compatCaught <- CompatException.try (CompatException.evaluate (error "compat-error" :: Int)) :: IO (Either CompatException.ErrorCall Int)
  case compatCaught of
    Left exception -> check "compatibility exception package" ("compat-error" `isInfixOf` show exception)
    Right _ -> error "compatibility exception was not thrown"
  process <- getProcessID
  check "Unix process" (process > 0)
  smp <- getEnv "TVP_GHC_SMP"
  check "RTS capability count" (numCapabilities == (if smp == "YES" then 2 else 1))
  expectedShell <- getEnv "TVP_EXPECTED_SYSTEM_SHELL"
  -- Schedule.c rejects forkProcess at N>1. Each threaded mode also runs N1.
  if smp == "YES" then return () else do
    hPutStrLn stderr "ghc: Unix fork/exec/wait starting"
    child <- forkProcess (executeFile expectedShell True ["-c", "exit 23"]
               (Just [("LC_ALL", "C"), ("PATH", "")]))
    hPutStrLn stderr "ghc: fork returned; waiting for child"
    childStatus <- getProcessStatus True False child
    check "Unix fork execute wait" (childStatus == Just (Exited (ExitFailure 23)))
    hPutStrLn stderr "ghc: Unix fork/exec/wait passed"
  (exitCode, output, errors) <- readProcessWithExitCode expectedShell
    ["-c", "read value; printf '%s' \"$value\"; exit 23"] "native-42\n"
  check "process stdin/stdout/exit" (exitCode == ExitFailure 23 && output == "native-42" && null errors)
  readlink <- getEnv "TVP_SYSTEM_READLINK"
  status <- system ("PATH=; '" ++ readlink ++ "' /proc/$$/exe > system-shell; "
                    ++ "printf '%s\\n' \"$0\" > system-argv0; exit 23")
  check "system exit status" (status == ExitFailure 23)
  actualShell <- readFile "system-shell"
  check "system declared shell" (actualShell == expectedShell ++ "\n")
  argv0 <- readFile "system-argv0"
  check "system command argv0" (argv0 == expectedShell ++ "\n")
  left <- newEmptyMVar
  right <- newEmptyMVar
  if smp == "YES" then do
    forkOnIO 0 (putMVar left (20 :: Int))
    forkOnIO 1 (putMVar right (22 :: Int))
    return ()
   else do
    forkIO (putMVar left (20 :: Int))
    forkIO (putMVar right (22 :: Int))
    return ()
  a <- takeMVar left
  b <- takeMVar right
  check "concurrent workers" (a + b == 42)
  performGC
  putStrLn "ghc-consumer-ok"
