module Main where

import Control.Exception (evaluate)
import System.Mem (performGC)

{-# NOINLINE pair #-}
pair :: Int -> (Int, Int)
pair n = (n, n + 1)

main = do
  values <- mapM (\n -> do p <- evaluate (pair n); return (snd p)) [1 .. 20000]
  performGC
  if sum values == 200030000 then putStrLn "ghc-selector-gc-ok"
    else error "selector sum"
