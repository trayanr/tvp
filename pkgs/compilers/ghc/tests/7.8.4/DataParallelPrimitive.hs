module Main where

import qualified Data.Array.Parallel.Unlifted as U

main = do
  let values = U.fromList [1 :: Int, 4, 5]
  if U.sum (U.map (\value -> value * value) values) == 42
     && U.toList (U.map (+ 1) values) == [2, 5, 6]
    then putStrLn "ghc-dph-primitive-ok"
    else error "installed sequential/parallel DPH primitive interface"
