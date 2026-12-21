module Bytecode where

import Control.Exception (evaluate)
import System.Mem (performGC)

data Box = Box Integer (Maybe Integer)

-- Run as bytecode in iserv, including its profiling flavour. Both local
-- constructors require an interpreted info table with the actual RTS layout.
main = do
  let box = Box (2 ^ (150 :: Int)) (Just 42)
  _ <- evaluate box
  performGC
  case box of
    Box large (Just answer)
      | large > 2 ^ (149 :: Int) && answer == 42 -> print answer
    _ -> error "external interpreted constructor/GC layout"
