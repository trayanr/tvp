module Main where

import ProcessChecks (processChecks)
import StorableChecks (storableChecks)
import SeekChecks (seekChecks, seekPipeChecks)
import System.Environment (getArgs)
import SignalChecks (signalMode)

main :: IO ()
main = do
  args <- getArgs
  handled <- signalMode args
  if handled then return () else case args of
    ["seek-pipe"] -> seekPipeChecks
    [termSignal, storableFacts, seekFacts] -> do
      processChecks (read termSignal)
      storableChecks (read storableFacts)
      seekChecks (read seekFacts)
    _ -> error "expected SIGTERM, C scalar and file-open facts from the native header check"
