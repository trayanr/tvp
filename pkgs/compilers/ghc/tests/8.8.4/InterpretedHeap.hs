module InterpretedHeap where

import Control.Exception (evaluate)
import System.Mem (performGC)

data InterpretedPacket = InterpretedBox Integer (Maybe Integer)

-- Keep an interpreted constructor live through a deterministic heap census.
-- Type and value selectors must use the same names as compiled constructors.
main = do
  let packet = InterpretedBox (2 ^ (150 :: Int)) (Just 42)
  _ <- evaluate packet
  performGC
  case packet of
    InterpretedBox large (Just answer)
      | large > 2 ^ (149 :: Int) && answer == 42 -> print answer
    _ -> error "external interpreted heap-profile selectors"
