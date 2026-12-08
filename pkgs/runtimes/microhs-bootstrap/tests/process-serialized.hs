module Main where

import ProcessChecks (processChecks)
import System.Environment (getArgs)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [termSignal] -> processChecks (read termSignal)
    _ -> error "expected SIGTERM from the native header check"
