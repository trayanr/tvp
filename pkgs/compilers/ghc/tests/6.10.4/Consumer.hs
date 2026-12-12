module Main where

import Control.Concurrent (forkIO, newEmptyMVar, putMVar, takeMVar)
import Control.Concurrent.STM (atomically, newTVar, readTVar, writeTVar)
import qualified Control.Exception as Exception
import qualified Control.Exception.Extensible as CompatException
import Control.Monad (unless)
import qualified Control.Monad.State as State
import Control.Parallel (par, pseq)
import Data.Array
import qualified Data.ByteString.Char8 as Bytes
import qualified Data.Foldable as Foldable
import qualified Data.Generics as Generic
import Data.List (isInfixOf)
import qualified Data.Map as Map
import qualified Data.PackedString as Packed
import qualified Data.Sequence as Sequence
import Data.Time.Calendar (fromGregorian, toGregorian, addDays)
import qualified Distribution.Text as CabalText
import qualified Distribution.Version as Cabal
import GHC.Conc (forkOnIO, numCapabilities)
import Language.Haskell.Parser
import qualified Network.Socket as Socket
import System.Directory (doesFileExist, removeFile)
import System.Environment (getEnv)
import System.Exit (ExitCode(..))
import System.FilePath ((</>), takeFileName)
import System.Locale (defaultTimeLocale)
import System.Posix.Process (getProcessID, forkProcess, executeFile, getProcessStatus, ProcessStatus(..))
import System.Process (readProcessWithExitCode, system)
import System.Random (mkStdGen)
import System.Time (ClockTime(..), toUTCTime, formatCalendarTime)
import Test.HUnit (assertEqual)
import qualified Test.QuickCheck as QC
import Text.ParserCombinators.Parsec
import qualified Text.Html as Html
import qualified Text.XHtml as XHtml
import Text.PrettyPrint (render, text, (<+>))
import Text.Regex (mkRegex, matchRegex)
import Text.Regex.Posix ((=~))

check label value = unless value (error label)

main = do
  check "array" (sum (elems (listArray (0, 2) [12, 14, 16] :: Array Int Int)) == 42)
  check "map" (Map.lookup 6 (Map.fromList [(6 :: Int, 42 :: Int)]) == Just 42)
  check "sequence" (Foldable.toList (Sequence.fromList [20 :: Int, 22]) == [20, 22])
  check "bytestring" (Bytes.unpack (Bytes.reverse (Bytes.pack "evitan")) == "native")
  check "packedstring" (Packed.unpackPS (Packed.reversePS (Packed.packString "evitan")) == "native")
  check "floating exponent" ((read "4.2e1" :: Double) == 42)
  check "arbitrary Integer" (read (show (2 ^ (150 :: Int) :: Integer)) == (2 ^ (150 :: Int) :: Integer))
  check "generic constructor" (Generic.showConstr (Generic.toConstr (Just (42 :: Int))) == "Just")
  case parse (many1 digit >>= \x -> eof >> return x) "number" "42" of
    Right "42" -> return ()
    _ -> error "parsec"
  case parseModule "module Fixture where answer = 42" of
    ParseOk _ -> return ()
    _ -> error "haskell-src valid module"
  case parseModule "module Fixture where answer =" of
    ParseFailed _ _ -> return ()
    _ -> error "haskell-src malformed module accepted"
  let result = QC.generate 4 (mkStdGen 12345)
        (QC.evaluate ((\xs -> reverse (reverse xs) == xs) :: [Int] -> Bool))
  check "QuickCheck deterministic property" (QC.ok result == Just True)
  assertEqual "HUnit arithmetic" (42 :: Int) (6 * 7)
  check "mtl state" (State.evalState (State.modify (+ 1) >> State.get) (41 :: Int) == 42)
  check "regex compatibility" (matchRegex (mkRegex "([0-9]+)") "answer=42" == Just ["42"])
  check "POSIX regex" (("answer=42" =~ "[0-9]+") :: Bool)
  check "Cabal version" (CabalText.display (Cabal.Version [6, 10, 4] []) == "6.10.4")
  check "Gregorian leap date" (toGregorian (addDays 1 (fromGregorian 2000 2 28)) == (2000, 2, 29))
  check "old-time explicit UTC/locale" (formatCalendarTime defaultTimeLocale "%Y-%m-%d" (toUTCTime (TOD 946684800 0)) == "2000-01-01")
  check "HTML escaping" ("&lt;42&gt;" `isInfixOf` Html.renderHtml (Html.toHtml "<42>"))
  check "XHTML escaping" ("&lt;42&gt;" `isInfixOf` XHtml.renderHtml (XHtml.toHtml "<42>"))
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
  counter <- atomically (newTVar (41 :: Int))
  answer <- atomically (do n <- readTVar counter; writeTVar counter (n + 1); readTVar counter)
  check "STM transaction" (answer == 42)
  check "parallel sparks" ((20 :: Int) `par` (22 `pseq` (20 + 22)) == 42)
  process <- getProcessID
  check "Unix process" (process > 0)
  sock <- Socket.socket Socket.AF_UNIX Socket.Stream 0
  Socket.sClose sock
  smp <- getEnv "TVP_GHC_SMP"
  check "RTS capability count" (numCapabilities == (if smp == "YES" then 2 else 1))
  expectedShell <- getEnv "TVP_EXPECTED_SYSTEM_SHELL"
  -- The original 6.10 RTS rejects Haskell-action forkProcess at N>1.
  -- The same threaded executable checks fork/execute/wait at N1 first.
  if smp == "YES" then return () else do
    child <- forkProcess (executeFile expectedShell True ["-c", "exit 23"]
               (Just [("LC_ALL", "C"), ("PATH", "")]))
    childStatus <- getProcessStatus True False child
    check "Unix fork execute wait" (childStatus == Just (Exited (ExitFailure 23)))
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
  putStrLn "ghc-consumer-ok"
