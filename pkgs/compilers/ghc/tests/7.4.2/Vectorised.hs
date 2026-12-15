{-# LANGUAGE ParallelArrays #-}
{-# OPTIONS -fvectorise #-}
module Vectorised (sumSquares, sumClamped) where

import Data.Array.Parallel
import Data.Array.Parallel.Prelude.Int
import qualified Prelude

sumSquares :: PArray Int -> Int
sumSquares values = sumP [: value * value | value <- fromPArrayP values :]

-- Exercise the exported Ord operation as well as arithmetic through both
-- lifted implementations; vseg's Ord instances also carry Eq superclasses.
sumClamped :: PArray Int -> Int
sumClamped values = sumP [: min value 4 | value <- fromPArrayP values :]
