module Main where

import Control.Monad (unless)
import Data.Array
import qualified Data.Generics as Generic
import qualified Debug.QuickCheck as QC
import Language.Haskell.Parser
import qualified Network.Socket as Socket
import qualified System.Console.Readline as Readline
import System.Cmd (system)
import System.Environment (getEnv)
import System.Exit (ExitCode(..))
import System.Posix.Process (getProcessID, forkProcess, executeFile, getProcessStatus, ProcessStatus(..))
import System.Random (mkStdGen)
import Text.ParserCombinators.Parsec

check label value = unless value (error label)

main = do
  check "array" (sum (elems (listArray (0, 2) [12, 14, 16] :: Array Int Int)) == 42)
  check "read floating exponent" ((read "4.2e1" :: Double) == 42)
  check "generic constructor" (Generic.conString (Generic.toConstr (Just (42 :: Int))) == "Just")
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
  process <- getProcessID
  check "unix process" (process > 0)
  sock <- Socket.socket Socket.AF_UNIX Socket.Stream 0
  Socket.sClose sock
  Readline.initialize
  Readline.setLineBuffer "native-42"
  line <- Readline.getLineBuffer
  check "readline buffer" (line == "native-42")
  expectedShell <- getEnv "TVP_EXPECTED_SYSTEM_SHELL"
  child <- forkProcess (executeFile expectedShell True ["-c", "exit 23"]
             (Just [("LC_ALL", "C"), ("PATH", "")]))
  childStatus <- getProcessStatus True False child
  check "unix fork execute wait" (childStatus == Just (Exited (ExitFailure 23)))
  readlink <- getEnv "TVP_SYSTEM_READLINK"
  status <- system ("PATH=; '" ++ readlink ++ "' /proc/$$/exe > system-shell; "
                    ++ "printf '%s\\n' \"$0\" > system-argv0; exit 23")
  check "system exit status" (status == ExitFailure 23)
  actualShell <- readFile "system-shell"
  check "system declared shell" (actualShell == expectedShell ++ "\n")
  argv0 <- readFile "system-argv0"
  check "system POSIX shell argv0" (argv0 == "sh\n")
  putStrLn "ghc-installed-consumer-ok"
