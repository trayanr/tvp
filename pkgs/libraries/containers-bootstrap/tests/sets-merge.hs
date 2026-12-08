{-# LANGUAGE CPP #-}
module Main where

import Control.DeepSeq (rnf, liftRnf)
import Data.Data (Data, gmapQ, showConstr, toConstr)
import qualified Data.Set as Set
import qualified Data.Set.Internal as SetInternal
import qualified Data.IntSet as IntSet
import qualified Data.IntSet.Internal as IntSetInternal
import qualified Data.IntSet.Internal.IntTreeCommons as IntTree
import qualified Data.Containers.ListUtils as ListUtils
#ifdef TVP_CONTAINERS_SET_MERGE
import Data.Functor.Identity (Identity(..))
import qualified Data.Set.Merge as MergeSet
import qualified Data.Map as Map
import qualified Data.Map.Merge.Set.Lazy as MergeMapSet
import qualified Data.Map.Merge.Set.Strict as StrictMergeMapSet
import qualified Data.Map.Merge.Set.Internal as InternalMergeMapSet
#endif
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("containers sets: " ++ name)
  if ok then return () else error name

reflect :: Data a => a -> String
reflect value = showConstr (toConstr value)

main :: IO ()
main = do
  let left = Set.fromList [7, 1, 3, 3, 5] :: Set.Set Int
      right = Set.fromList [2, 3, 5, 8]
      union = Set.union left right
  check "ordered Set construction, union, intersection and difference"
    (Set.toAscList left == [1, 3, 5, 7]
      && Set.toAscList union == [1, 2, 3, 5, 7, 8]
      && Set.toAscList (Set.intersection left right) == [3, 5]
      && Set.toAscList (Set.difference left right) == [1, 7]
      && SetInternal.valid union)
  let (below, member, above) = Set.splitMember 3 union
  check "Set indexed lookup and split agree with ascending order"
    (Set.elemAt 2 union == 3 && Set.lookupIndex 7 union == Just 4
      && Set.toAscList below == [1, 2] && member
      && Set.toAscList above == [5, 7, 8])
  let ints = IntSet.fromList [minBound, -65, -1, 0, 63, 64, maxBound]
      others = IntSet.fromList [-1, 1, 64]
  check "IntSet handles negative, machine-boundary and extreme keys"
    (IntSet.toAscList ints == [minBound, -65, -1, 0, 63, 64, maxBound]
      && IntSet.toAscList (IntSet.intersection ints others) == [-1, 64]
      && IntSet.toAscList (IntSet.difference others ints) == [1]
      && IntSetInternal.size ints == 7 && IntTree.branchMask 1 9 == 8
#ifdef TVP_CONTAINERS_SET_MERGE
      && IntTree.unPrefix (IntTree.mask 9 8) == 8
#else
      && IntTree.mask 9 8 == 0
#endif
      && IntTree.i2w (-1) > IntTree.i2w 0)
  check "IntSet ranges and strict bitmap folds retain extreme keys"
    (IntSet.toAscList (IntSet.fromRange (minBound, minBound + 2))
      == [minBound, minBound + 1, minBound + 2]
      && IntSet.toAscList (IntSet.fromRange (maxBound - 2, maxBound))
        == [maxBound - 2, maxBound - 1, maxBound]
      && IntSet.foldr' (:) [] ints == [minBound, -65, -1, 0, 63, 64, maxBound]
      && IntSet.foldl' (\keys key -> keys ++ [key]) [] ints
        == [minBound, -65, -1, 0, 63, 64, maxBound])
  check "ListUtils removes duplicates while preserving first occurrence"
    (ListUtils.nubOrd [3, 1, 3, 2, 1 :: Int] == [3, 1, 2]
      && ListUtils.nubInt [-1, 0, -1, 64, 0] == [-1, 0, 64]
      && ListUtils.nubOrdOn fst [(2, 'a'), (1, 'b'), (2, 'c')] == [(2, 'a'), (1, 'b')])
  check "Set and IntSet deep evaluation use the existing base classes"
    (rnf ints `seq` liftRnf (\value -> value `seq` ()) union `seq` True)
  check "Set Data preserves its abstract constructor and list view"
    (reflect union == "fromList"
      && gmapQ reflect union == [reflect (Set.toList union)])
  check "IntSet Data preserves its abstract constructor and list view"
    (reflect ints == "fromList"
      && gmapQ reflect ints == [reflect (IntSet.toList ints)])
#ifdef TVP_CONTAINERS_SET_MERGE
  let symmetric = MergeSet.merge MergeSet.preserveMissing MergeSet.preserveMissing
        MergeSet.dropMatched left right
  check "0.8.1 Set.Merge tactics select the symmetric difference"
    (Set.toAscList symmetric == [1, 2, 7, 8])
  let source = Map.fromList [(1, 10), (3, 30)] :: Map.Map Int Int
      keys = Set.fromList [2, 3]
      lazyMerged = MergeMapSet.merge MergeMapSet.preserveMissing
        (MergeMapSet.generateMissingSet (* 100))
        (MergeMapSet.mapMatched (\key value -> key + value)) source keys
      strictMerged = StrictMergeMapSet.merge StrictMergeMapSet.dropMissing
        (StrictMergeMapSet.generateMissingSet (* 100))
        (StrictMergeMapSet.mapMatched (\key value -> key + value)) source keys
  check "0.8.1 lazy and strict Map/Set merge retain their separate tactics"
    (Map.toAscList lazyMerged == [(1, 10), (2, 200), (3, 33)]
      && Map.toAscList strictMerged == [(2, 200), (3, 33)])
  let selected = InternalMergeMapSet.runWhenMatched
        (MergeMapSet.mapMatched (\key value -> key + value)) 3 (30 :: Int)
        :: Identity (Maybe Int)
  check "0.8.1 public merge internals execute the installed tactic"
    (runIdentity selected == Just 33)
  let effectful = MergeSet.mergeA
        (MergeSet.filterAMissing (\value -> Just (odd value)))
        (MergeSet.filterAMissing (\value -> Just (even value)))
        (MergeSet.filterAMatched (\_ -> Just False)) left right
  check "0.8.1 applicative Set merge preserves its effect"
    (fmap Set.toAscList effectful == Just [1, 2, 7, 8])
#endif
  putStrLn "containers-sets-merge-ok"
