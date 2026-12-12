module Main where

import Control.Monad.State (evalState, get, modify)

main = if evalState (modify (+ 1) >> get) (41 :: Int) == 42
  then putStrLn "ghc-mtl-ok"
  else error "explicitly selected installed compiler-helper mtl interface"
