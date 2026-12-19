module Main where

import qualified Data.Array as Array
import qualified Data.Array.MArray as MArray
import qualified Data.Array.Storable as Storable
import qualified Data.Array.Storable.Safe as SafeStorable
import qualified Data.Array.Storable.Internals as InternalStorable
import qualified Data.Array.Unsafe as Unsafe
import Foreign.ForeignPtr (mallocForeignPtrArray, withForeignPtr)
import Foreign.Storable (peekElemOff, pokeElemOff)
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("array storable: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  a <- SafeStorable.newListArray (5, 7) [10, 20, 30]
    :: IO (Storable.StorableArray Int Int)
  old <- Storable.withStorableArray a $ \pointer -> do
    value <- peekElemOff pointer 1
    pokeElemOff pointer 1 99
    return value
  changed <- SafeStorable.getElems a
  bounds <- MArray.getBounds a
  check "scoped foreign pointer callback mutates the installed array"
    (old == 20 && changed == [10, 99, 30] && bounds == (5, 7))
  snapshot <- SafeStorable.freeze a :: IO (Array.Array Int Int)
  SafeStorable.writeArray a 5 88
  check "freezing storable storage copies values"
    (Array.elems snapshot == [10, 99, 30])
  let InternalStorable.StorableArray storedBounds storedSize _ = a
  check "exposed internal layout records logical bounds and element count"
    (storedBounds == (5, 7) && storedSize == 3)
  pointer <- mallocForeignPtrArray 3
  withForeignPtr pointer $ \raw -> do
    pokeElemOff raw 0 (7 :: Int)
    pokeElemOff raw 1 8
    pokeElemOff raw 2 9
  wrapped <- Unsafe.unsafeForeignPtrToStorableArray pointer (-1, 1)
    :: IO (Storable.StorableArray Int Int)
  InternalStorable.withStorableArray wrapped $ \raw -> pokeElemOff raw 2 42
  contents <- SafeStorable.getAssocs wrapped
  rawLast <- withForeignPtr pointer $ \raw -> peekElemOff raw 2
  check "owned ForeignPtr wrapping preserves offset indexing and shared storage"
    (contents == [(-1, 7), (0, 8), (1, 42)] && rawLast == (42 :: Int))
  SafeStorable.touchStorableArray a
  InternalStorable.touchStorableArray wrapped
  putStrLn "array-storable-ok"
