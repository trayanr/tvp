module Main where

import Control.DeepSeq (rnf, liftRnf, liftRnf2)
import Control.Exception (SomeException, evaluate, try)
import Data.Data (Data, gmapQ, showConstr, toConstr)
import qualified Data.Map as Map
import qualified Data.Map.Lazy as LazyMap
import qualified Data.Map.Strict as StrictMap
import qualified Data.Map.Internal as MapInternal
import qualified Data.Map.Strict.Internal as StrictMapInternal
import qualified Data.Map.Internal.Debug as MapDebug
import qualified Data.Map.Merge.Lazy as MergeMap
import qualified Data.Map.Merge.Strict as StrictMergeMap
import qualified Data.IntMap as IntMap
import qualified Data.IntMap.Lazy as LazyIntMap
import qualified Data.IntMap.Strict as StrictIntMap
import qualified Data.IntMap.Internal as IntMapInternal
import qualified Data.IntMap.Strict.Internal as StrictIntMapInternal
import qualified Data.IntMap.Internal.Debug as IntMapDebug
import qualified Data.IntMap.Merge.Lazy as MergeIntMap
import qualified Data.IntMap.Merge.Strict as StrictMergeIntMap
import qualified Data.IntSet as IntSet
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("containers maps: " ++ name)
  if ok then return () else error name

throws :: IO a -> IO Bool
throws action = do
  result <- try (action >> return ()) :: IO (Either SomeException ())
  return (case result of Left _ -> True; Right _ -> False)

reflect :: Data a => a -> String
reflect value = showConstr (toConstr value)

main :: IO ()
main = do
  let left = Map.fromList [(4, 40), (1, 10), (2, 20)] :: Map.Map Int Int
      right = LazyMap.fromList [(2, 3), (3, 30)]
      merged = MergeMap.merge
        (MergeMap.mapMissing (\key value -> value + key))
        (MergeMap.mapMissing (\key value -> value - key))
        (MergeMap.zipWithMatched (\key a b -> a + b + key)) left right
  check "lazy Map merge distinguishes missing and matched keys"
    (Map.toAscList merged == [(1, 11), (2, 25), (3, 27), (4, 44)]
      && Map.toAscList left == [(1, 10), (2, 20), (4, 40)])
  let strict = StrictMergeMap.merge StrictMergeMap.preserveMissing
        StrictMergeMap.dropMissing (StrictMergeMap.zipWithMatched (\_ a b -> a * b)) left right
      internal = StrictMapInternal.fromDistinctAscList [(1, 5), (2, 8)] :: Map.Map Int Int
  check "strict Map merge and public internal/debug interfaces"
    (StrictMap.toAscList strict == [(1, 10), (2, 60), (4, 40)]
      && MapInternal.lookup 2 internal == Just 8
      && MapInternal.size internal == 2 && MapDebug.valid merged
      && not (null (MapDebug.showTree merged)))
  let applicative = MergeMap.mergeA
        (MergeMap.traverseMissing (\_ value -> Just (value + 1)))
        (MergeMap.traverseMissing (\_ value -> Just (value - 1)))
        (MergeMap.zipWithAMatched (\_ a b -> Just (a + b))) left right
  check "applicative Map merge retains its effect and key ordering"
    (fmap Map.toAscList applicative == Just [(1, 11), (2, 23), (3, 29), (4, 41)])
  let lazyPoison = LazyMap.singleton (1 :: Int) (error "lazy Map payload" :: Int)
  check "lazy Map preserves an unevaluated payload" (LazyMap.size lazyPoison == 1)
  strictThrows <- throws (evaluate (StrictMap.singleton (1 :: Int) (error "strict Map payload" :: Int)))
  check "strict Map forces its inserted payload" strictThrows
  deepThrows <- throws (evaluate (rnf lazyPoison))
  check "the actual base NFData dictionary forces a lazy Map payload" deepThrows
  let intLeft = IntMap.fromList [(-4, 40), (0, 1), (8, 80)] :: IntMap.IntMap Int
      intRight = LazyIntMap.fromList [(-4, 2), (-1, 10), (8, 8)]
      intMerged = MergeIntMap.merge MergeIntMap.preserveMissing
        MergeIntMap.preserveMissing (MergeIntMap.zipWithMatched (\key a b -> key + a + b))
        intLeft intRight
      intStrict = StrictMergeIntMap.merge StrictMergeIntMap.dropMissing
        StrictMergeIntMap.preserveMissing (StrictMergeIntMap.zipWithMatched (\_ a b -> a - b))
        intLeft intRight
      intInternal = StrictIntMapInternal.fromDistinctAscList [(-2, 7), (0, 9), (3, 11)]
  check "IntMap signed-key trie merging preserves missing and matched values"
    (IntMap.toAscList intMerged == [(-4, 38), (-1, 10), (0, 1), (8, 96)]
      && StrictIntMap.toAscList intStrict == [(-4, 38), (-1, 10), (8, 72)]
      && IntMapInternal.lookup (-2) intInternal == Just 7
      && IntMapInternal.size intInternal == 3
      && not (null (IntMapDebug.showTree intMerged)))
  check "IntMap withoutKeys preserves signed-prefix partitions"
    (IntMap.toAscList (IntMap.withoutKeys intLeft (IntSet.fromList [-4, 8])) == [(0, 1)]
      && IntMap.toAscList (IntMap.withoutKeys
        (IntMap.fromList [(minBound, 1), (-1, 2), (0, 3), (maxBound, 4)] :: IntMap.IntMap Int)
        (IntSet.fromList [minBound, maxBound])) == [(-1, 2), (0, 3)])
  let lazyIntPoison = LazyIntMap.singleton 0 (error "lazy IntMap payload" :: Int)
  check "lazy IntMap preserves an unevaluated payload" (LazyIntMap.size lazyIntPoison == 1)
  strictIntThrows <- throws (evaluate (StrictIntMap.singleton 0 (error "strict IntMap payload" :: Int)))
  check "strict IntMap forces its inserted payload" strictIntThrows
  let forceInt value = value `seq` ()
  check "NFData1 and NFData2 use the compiler base's existing classes"
    (liftRnf forceInt intMerged `seq`
      liftRnf2 forceInt forceInt merged `seq` True)
  check "Map Data preserves the abstract fromList constructor and list field"
    (reflect merged == "fromList"
      && gmapQ reflect merged == [reflect (Map.toList merged)])
  check "IntMap Data preserves the abstract fromList constructor and list field"
    (reflect intMerged == "fromList"
      && gmapQ reflect intMerged == [reflect (IntMap.toList intMerged)])
  putStrLn "containers-maps-ok"
