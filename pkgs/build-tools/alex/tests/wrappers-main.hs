module Main where
import qualified Basic
import qualified Posn
import qualified MonadLexer
import qualified Gscan
import Control.Exception (ErrorCall, evaluate, try)
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("alex wrappers: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  check "basic longest match, first-rule tie, regex context, repetitions and skip"
    Basic.basicCheck
  check "posn retains offsets, tab stops and newline positions" Posn.posnCheck
  check "monad state/start codes, skips, EOF, errors and real modern classes"
    MonadLexer.monadCheck
  check "gscan continuations preserve state and start-code transitions" Gscan.gscanCheck
  rejected <- try (evaluate (length (Basic.tokens "let @"))) :: IO (Either ErrorCall Int)
  check "invalid input raises the basic wrapper's lexical error"
    (case rejected of Left _ -> True; Right _ -> False)
  putStrLn "alex-wrappers-ok"
