module Main where

import qualified Data.Array.Parallel.PArray as P

-- The boxed package is the upstream reference implementation. Exercise its
-- supported unvectorised API without claiming that it supplies a vectoriser
-- Prelude, which only the copy/vseg packages expose.
main = do
  let values = P.fromList [1 :: Int, 4, 5]
      pairs = P.zip values (P.replicate 3 (1 :: Int))
  if P.toList values == [1, 4, 5]
      && P.length values == 3
      && P.toList pairs == [(1, 1), (4, 1), (5, 1)]
    then putStrLn "ghc-dph-boxed-ok"
    else error "installed boxed DPH reference array interface"
