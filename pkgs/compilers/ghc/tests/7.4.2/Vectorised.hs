{-# LANGUAGE ParallelArrays #-}
{-# OPTIONS -fvectorise #-}
module Vectorised (sumSquares, sumClamped) where

import Data.Array.Parallel (PArray, fromPArrayP)
import Data.Array.Parallel.Prelude.Int (Int)
import qualified Data.Array.Parallel.Prelude.Int as DPHInt
import qualified Prelude

sumSquares :: PArray Int -> Int
sumSquares values = DPHInt.sumP [: value DPHInt.* value | value <- fromPArrayP values :]

-- Exercise the exported Ord operation as well as arithmetic through both
-- lifted implementations; vseg's Ord instances also carry Eq superclasses.
sumClamped :: PArray Int -> Int
sumClamped values = DPHInt.sumP [: DPHInt.min value 4 | value <- fromPArrayP values :]
