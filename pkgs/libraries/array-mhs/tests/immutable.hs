module Main where

import qualified Data.Array as Array
import qualified Data.Array.Base as Base
import qualified Data.Array.IArray as IArray
import qualified Data.Array.Unboxed as Unboxed
import Data.Int (Int32, Int64)
import Data.Word (Word8, Word32)
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("array immutable: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  let table = Array.accumArray (+) 0 ((0, 0), (1, 2))
        [((0, 1), 2), ((0, 1), 3), ((1, 2), 9)]
        :: Array.Array (Int, Int) Int
  check "Happy-shaped two-dimensional lookup and accumulated entries"
    (Array.bounds table == ((0, 0), (1, 2))
      && Array.elems table == [0, 5, 0, 0, 0, 9]
      && table Array.! (0, 1) == 5 && table Array.! (1, 2) == 9)
  let lazy = Array.array (0, 1)
        [(0, 42), (1, error "unselected boxed element was forced")]
        :: Array.Array Int Int
  check "boxed array elements remain lazy" (lazy Array.! 0 == 42)
  let original = Array.listArray (1, 3) [10, 20, 30] :: Array.Array Int Int
      changed = Array.accum (+) (original Array.// [(2, 7)]) [(2, 5)]
      reversed = Array.ixmap (0, 2) (\i -> 3 - i) original
  check "persistent updates and reindexing retain the original"
    (Array.elems original == [10, 20, 30]
      && Array.assocs changed == [(1, 10), (2, 12), (3, 30)]
      && Array.elems reversed == [30, 20, 10])
  check "boxed array equality compares values and detects unequal contents"
    (original == Array.listArray (1, 3) [10, 20, 30]
      && original /= Array.listArray (1, 3) [10, 99, 30])
  let squares = Base.genArray (1, 3) (\i -> i * i) :: Array.Array Int Int
  check "Base and IArray expose the installed class instance"
    (Base.numElements squares == 3 && Base.unsafeAt squares 1 == 4
      && IArray.elems (IArray.amap (+ 1) squares) == [2, 5, 10]
      && (squares IArray.!? 2) == Just 4 && (squares IArray.!? 4) == Nothing)
  let empty = IArray.listArray (1, 0) [] :: Array.Array Int Int
  check "empty array bounds and folds"
    (IArray.bounds empty == (1, 0) && null (IArray.elems empty)
      && IArray.foldlArray' (+) 99 empty == 99)
  -- The owning package repairs upstream's missing immutable Bool reader.
  -- Keep bits around a machine-word boundary in the installed consumer.
  let booleans = Unboxed.accumArray (/=) False (0, _wordSize + 1)
        [(0, True), (_wordSize - 1, True), (_wordSize, True),
         (_wordSize, True), (_wordSize + 1, True)] :: Unboxed.UArray Int Bool
  check "packed immutable Boolean reads span a machine-word boundary"
    ([booleans Unboxed.! i | i <- [0, 1, _wordSize - 1, _wordSize, _wordSize + 1]]
      == [True, False, True, False, True])
  let signed = Unboxed.listArray (-2, 0) [-4, 9, 16] :: Unboxed.UArray Int Int32
      wide = Unboxed.listArray (0, 1) [-4294967296, 4294967296]
        :: Unboxed.UArray Int Int64
      bytes = Unboxed.listArray (0, 2) [0, 128, 255] :: Unboxed.UArray Int Word8
      words32 = Unboxed.listArray (0, 1) [0, 4294967295]
        :: Unboxed.UArray Int Word32
      reals = Unboxed.listArray (0, 2) [0.25, 1.5, -2.0]
        :: Unboxed.UArray Int Double
  check "unboxed signed, unsigned, wide and floating elements"
    (Unboxed.elems signed == [-4, 9, 16]
      && IArray.foldlArray' (+) 0 signed == 21
      && Unboxed.elems wide == [-4294967296, 4294967296]
      && IArray.foldrArray (:) [] bytes == [0, 128, 255]
      && words32 Unboxed.! 1 == 4294967295
      && Unboxed.elems reals == [0.25, 1.5, -2.0])
  check "unboxed array Show/Read round-trip"
    ((read (show signed) :: Unboxed.UArray Int Int32) == signed)
  putStrLn "array-immutable-ok"
