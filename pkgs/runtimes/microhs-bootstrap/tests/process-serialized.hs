module Main where

import ProcessChecks (processChecks)
import StorableChecks (storableChecks)
import System.Environment (getArgs)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [termSignal, storableFacts] -> do
      processChecks (read termSignal)
      storableChecks (read storableFacts)
    _ -> error "expected SIGTERM and C scalar facts from the native header check"
