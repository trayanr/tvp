module Main where

import Data.List (sort)
import Data.Maybe (fromMaybe)
import Data.Ratio ((%))

-- Link solely through the Haskell2010 compatibility package, whose module
-- wrappers intentionally replace base's exposed copies in this invocation.
main = if sort [22 :: Int, 20] == [20, 22]
          && fromMaybe (0 :: Int) (Just 42) == 42
          && (21 % 2 + 63 % 2 :: Rational) == 42
  then putStrLn "ghc-haskell2010-ok"
  else error "installed Haskell2010 compatibility modules"
