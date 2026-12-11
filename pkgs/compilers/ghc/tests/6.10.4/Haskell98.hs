module Main where

import List (sort)
import Maybe (fromMaybe)
import Ratio ((%))

main = if sort [22 :: Int, 20] == [20, 22]
          && fromMaybe (0 :: Int) (Just 42) == 42
          && (21 % 2 + 63 % 2 :: Rational) == 42
  then putStrLn "ghc-haskell98-ok"
  else error "installed Haskell98 compatibility modules"
