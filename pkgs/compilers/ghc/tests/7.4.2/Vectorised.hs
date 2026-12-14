{-# LANGUAGE ParallelArrays #-}
{-# OPTIONS -fvectorise #-}
module Vectorised (sumSquares) where

import Data.Array.Parallel
import Data.Array.Parallel.Prelude.Int
import qualified Prelude

sumSquares :: PArray Int -> Int
sumSquares values = sumP [: value * value | value <- fromPArrayP values :]
