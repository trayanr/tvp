module Main where
import Data.List (sort)
import qualified Data.Map as Map
import Text.ParserCombinators.Parsec
import Control.Monad.State
import Control.Exception (bracket, finally)
import qualified Network.Socket as Socket
import Foreign.Ptr (nullPtr, nullFunPtr)
import qualified System.Posix.DynamicLinker as DL
import System.Posix.Process (getProcessID)
import qualified System.Posix.Internals as Posix

main = do
  pid <- getProcessID
  dynamicSymbol <- DL.dlsym DL.Default "getpid"
  peerOk <- bracket
    (Socket.socketPair Socket.AF_UNIX Socket.Stream 0)
    (\(a, b) -> Socket.sClose a `finally` Socket.sClose b)
    (\(a, b) -> do
      (pa, _, _) <- Socket.getPeerCred a
      (pb, _, _) <- Socket.getPeerCred b
      sent <- Socket.send a "x"
      payload <- Socket.recv b 1
      return (pa == fromIntegral pid && pb == fromIntegral pid
        && sent == 1 && payload == "x"))
  let parsedOk = case parse (many1 digit) "fixture" "42" of
        Right value -> value == "42"
        Left _ -> False
      stateValue = evalState (modify (+ 41) >> get) (1 :: Int)
  if sort [3,1,2] == [1,2,3]
      && Map.lookup "answer" (Map.fromList [("answer",42)]) == Just (42 :: Int)
      && parsedOk && stateValue == 42 && pid > 0
      && Posix.sizeof_sigset_t > 0 && peerOk
      && DL.haveRtldNext && DL.undl DL.Next /= nullPtr
      && DL.undl DL.Default == nullPtr && dynamicSymbol /= nullFunPtr
    then putStrLn "modules-ok"
    else error "installed bootstrap module integration failed"
