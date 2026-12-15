module Main where

import qualified Data.Array.Parallel.PArray as P
import qualified Data.Array.Parallel.Unlifted as U
import Vectorised (sumSquares, sumClamped)

main = do
  let input = U.fromList [1 :: Int, 4, 5]
      values = P.fromList [1 :: Int, 4, 5]
  if U.sum (U.map (\value -> value * value) input) == 42
     && U.toList (U.map (+ 1) input) == [2, 5, 6]
     && P.length values == 3
     && P.length (P.zip values (P.replicate 3 (1 :: Int))) == 3
     && sumSquares values == 42
     && sumClamped values == 9
    then putStrLn "ghc-dph-ok"
    else error "installed DPH primitive, lifted and vectorised interfaces"
