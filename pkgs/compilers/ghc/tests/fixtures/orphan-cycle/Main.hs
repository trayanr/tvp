module Main where

import OrphanBridge
import OrphanInstance ()
import OrphanType

main :: IO ()
main =
  if bridge (Token 42) && not (bridge (Token 7))
     && Token 7 == Token 7 && not (Token 7 == Token 42)
    then putStrLn "ghc-orphan-cycle-ok"
    else error "SOURCE-imported orphan instance has incorrect behavior"
