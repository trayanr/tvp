module Main where

import ProcessChecks (processChecks)
import StorableChecks (storableChecks)
import SeekChecks (seekChecks, seekPipeChecks)
import System.Environment (getArgs)
import SignalChecks (signalMode)
import BlockIOChecks (blockIOChecks, blockIOFdChecks, blockIOPipeChecks)

main :: IO ()
main = do
  args <- getArgs
  handled <- signalMode args
  if handled then return () else case args of
    ["seek-pipe"] -> seekPipeChecks
    ["block-io-pipe"] -> blockIOPipeChecks
    [termSignal, storableFacts, seekFacts, blockIOFacts] -> do
      processChecks (read termSignal)
      storableChecks (read storableFacts)
      seekChecks (read seekFacts)
      blockIOChecks
      blockIOFdChecks (read blockIOFacts)
    _ -> error "expected SIGTERM, C scalar and seek/block-IO file-open facts from the native header check"
