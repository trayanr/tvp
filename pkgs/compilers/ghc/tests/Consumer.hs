module Main where

import Control.Arrow (arr)
import Control.Arrow.Transformer.State (StateArrow, runState)
import Control.Concurrent (forkIO, newEmptyMVar, putMVar, takeMVar)
import Control.Concurrent.STM (atomically, newTVar, readTVar, writeTVar)
import Control.Monad (unless)
import qualified Control.Monad.State as State
import Data.Array
import qualified Data.Generics as Generic
import Data.Graph.Inductive.Graph (mkGraph, labEdges)
import Data.Graph.Inductive.Tree (Gr)
import Data.List (isInfixOf)
import qualified Data.Map as Map
import Data.Time.Calendar (fromGregorian, toGregorian, addDays)
import qualified Distribution.Version as Cabal
import GHC.Conc (forkOnIO)
import Language.Haskell.Parser
import qualified Network.CGI.Cookie as Cookie
import qualified Network.Socket as Socket
import qualified System.Console.Readline as Readline
import System.Cmd (system)
import System.Environment (getEnv)
import System.Exit (ExitCode(..))
import System.Posix.Process (getProcessID, forkProcess, executeFile, getProcessStatus, ProcessStatus(..))
import System.Random (mkStdGen)
import Test.HUnit (assertEqual)
import qualified Test.QuickCheck as QC
import Text.ParserCombinators.Parsec
import qualified Text.Html as Html
import qualified Text.XHtml as XHtml
import Text.Regex (mkRegex, matchRegex)
import Text.Regex.Posix ((=~))

check label value = unless value (error label)

main = do
  check "array" (sum (elems (listArray (0, 2) [12, 14, 16] :: Array Int Int)) == 42)
  check "map" (Map.lookup 6 (Map.fromList [(6 :: Int, 42 :: Int)]) == Just 42)
  check "floating exponent" ((read "4.2e1" :: Double) == 42)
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
  check "Cabal version" (Cabal.showVersion (Cabal.Version [6, 6] []) == "6.6")
  let graph = mkGraph [(1, "one"), (2, "two")] [(1, 2, 42)] :: Gr String Int
  check "fgl graph" (labEdges graph == [(1, 2, 42)])
  check "Gregorian leap date" (toGregorian (addDays 1 (fromGregorian 2000 2 28)) == (2000, 2, 29))
  check "HTML escaping" ("&lt;42&gt;" `isInfixOf` Html.renderHtml (Html.toHtml "<42>"))
  check "XHTML escaping" ("&lt;42&gt;" `isInfixOf` XHtml.renderHtml (XHtml.toHtml "<42>"))
  check "CGI cookie parsing" (Cookie.findCookie "answer" "answer=42; another=x" == Just "42")
  check "arrow state transformer" (runState (arr (+ 1) :: StateArrow Int (->) Int Int) (41, 7) == (42, 7))
  counter <- atomically (newTVar (41 :: Int))
  answer <- atomically (do n <- readTVar counter; writeTVar counter (n + 1); readTVar counter)
  check "STM transaction" (answer == 42)
  process <- getProcessID
  check "Unix process" (process > 0)
  sock <- Socket.socket Socket.AF_UNIX Socket.Stream 0
  Socket.sClose sock
  Readline.initialize
  Readline.setLineBuffer "native-42"
  line <- Readline.getLineBuffer
  check "Readline buffer" (line == "native-42")
  smp <- getEnv "TVP_GHC_SMP"
  expectedShell <- getEnv "TVP_EXPECTED_SYSTEM_SHELL"
  -- GHC6.6's RTS explicitly rejects forkProcess with multiple capabilities.
  -- Every way exercises this block at N1; threaded ways also run at N2.
  if smp == "YES" then return () else do
    child <- forkProcess (executeFile expectedShell True ["-c", "exit 23"]
               (Just [("LC_ALL", "C"), ("PATH", "")]))
    childStatus <- getProcessStatus True False child
    check "Unix fork execute wait" (childStatus == Just (Exited (ExitFailure 23)))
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
