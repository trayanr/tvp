module Main where

import Control.Exception (evaluate)
import Control.Monad (unless)
import GHC.Compact (compact, compactAdd, compactSize, getCompact, isCompact)
import GHC.Exts.Heap (GenClosure(..), getClosureData)
import System.Mem (performGC)

-- Keep a pointer field so the public heap view exercises constructor metadata
-- and payload decoding under registered/unregisterised and all four ABIs.
data Packet = Packet [Int]

check label result = unless result (error label)

main = do
  region <- compact ([20, 22] :: [Int])
  check "compact contents" (sum (getCompact region) == 42)
  inside <- isCompact (getCompact region)
  check "compact membership" inside
  bytes <- compactSize region
  check "compact allocation" (bytes > 0)
  extended <- compactAdd region ([19, 23] :: [Int])
  performGC
  check "compact survives GC and extension" (sum (getCompact region) == 42 && sum (getCompact extended) == 42)
  value <- evaluate (Packet [20, 22])
  closure <- getClosureData value
  case closure of
    ConstrClosure {name = constructor, modl = origin, ptrArgs = pointers, dataArgs = words} ->
      check "heap constructor metadata and payload"
        (constructor == "Packet" && origin == "Main" && length pointers == 1 && null words)
    _ -> error "ghc-heap did not inspect the evaluated constructor"
  putStrLn "ghc-core-libraries-ok"
