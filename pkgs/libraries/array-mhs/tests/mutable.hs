{-# LANGUAGE CPP #-}
module Main where

import Control.Monad.ST (runST)
import qualified Data.Array as Array
import qualified Data.Array.IArray as IArray
import qualified Data.Array.IO as IOArray
import qualified Data.Array.IO.Safe as SafeIO
import qualified Data.Array.IO.Internals as InternalIO
import qualified Data.Array.MArray as MArray
import qualified Data.Array.MArray.Safe as SafeMArray
import qualified Data.Array.ST as STArray
import qualified Data.Array.ST.Safe as SafeST
import qualified Data.Array.Unsafe as Unsafe
import qualified Data.Array.Unboxed as Unboxed
import Data.Int (Int32)
import Data.Word (Word8, Word32)
import qualified Mhs.MutArr as MutArr
import qualified Mhs.MutUArr as MutUArr
import System.IO (IOMode(..), hPutStrLn, stderr, withBinaryFile)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("array mutable: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  primitiveBoxed <- MutArr.newMutIOArr 2 (11 :: Int)
  distinctBoxed <- MutArr.newMutIOArr 2 (11 :: Int)
  let boxedAlias = primitiveBoxed
  check "boxed provider equality identifies storage rather than equal contents"
    (primitiveBoxed == boxedAlias && primitiveBoxed /= distinctBoxed)
  MutArr.unsafeWriteMutIOArr primitiveBoxed 0 99
  aliasValue <- MutArr.unsafeReadMutIOArr boxedAlias 0
  distinctValue <- MutArr.unsafeReadMutIOArr distinctBoxed 0
  check "boxed provider aliases share writes and distinct arrays do not"
    (aliasValue == 99 && distinctValue == 11)
  primitiveUnboxed <- MutUArr.newMutIOUArr 2
  distinctUnboxed <- MutUArr.newMutIOUArr 2
  MutUArr.unsafeWriteMutIOUArr primitiveUnboxed 0 (11 :: Int)
  MutUArr.unsafeWriteMutIOUArr distinctUnboxed 0 (11 :: Int)
  let unboxedAlias = primitiveUnboxed
  check "unboxed provider equality identifies storage rather than equal bytes"
    (primitiveUnboxed == unboxedAlias && primitiveUnboxed /= distinctUnboxed)
  let stIdentities = runST $ do
        a <- MutArr.newMutSTArr 2 (11 :: Int)
        b <- MutArr.newMutSTArr 2 (11 :: Int)
        u <- MutUArr.newMutSTUArr 2
        v <- MutUArr.newMutSTUArr 2
        MutUArr.unsafeWriteMutSTUArr u 0 (11 :: Int)
        MutUArr.unsafeWriteMutSTUArr v 0 (11 :: Int)
        let aAlias = a
            uAlias = u
        return (a == aAlias && a /= b && u == uAlias && u /= v)
  check "ST boxed and unboxed wrappers preserve provider storage identity" stIdentities
  boxed <- SafeIO.newListArray (1, 3) [10, 20, 30] :: IO (SafeIO.IOArray Int Int)
  snapshot <- SafeMArray.freeze boxed :: IO (Array.Array Int Int)
  MArray.modifyArray' boxed 2 (+ 2)
  values <- SafeIO.getElems boxed
  check "IO boxed freeze copies and mutable update is visible"
    (values == [10, 22, 30] && Array.elems snapshot == [10, 20, 30])
#ifdef TVP_ARRAY_IDENTITY_EQ
  otherBoxed <- MArray.newListArray (1, 3) [10, 22, 30]
    :: IO (IOArray.IOArray Int Int)
  check "0.5.8.1 boxed wrapper Eq compares storage identity"
    (boxed == boxed && boxed /= otherBoxed)
#endif
  copied <- SafeMArray.thaw snapshot :: IO (IOArray.IOArray Int Int)
  MArray.writeArray copied 1 77
  copiedValues <- MArray.getElems copied
  check "thaw copies immutable input"
    (copiedValues == [77, 20, 30] && Array.elems snapshot == [10, 20, 30])
  mapped <- SafeMArray.mapIndices (0, 2) (\i -> 3 - i) copied
  mappedValues <- SafeMArray.getElems mapped
  check "mutable reindexing follows declared bounds" (mappedValues == [30, 20, 77])
  let boxedST = SafeST.runSTArray $ do
        a <- STArray.newListArray (0, 2) [3, 4, 5]
        STArray.writeArray a 1 40
        return a
  check "ST boxed array survives safe runSTArray"
    (Array.elems (boxedST :: Array.Array Int Int) == [3, 40, 5])
  let unboxedST = STArray.runSTUArray $ do
        a <- SafeST.newListArray (0, 2) [1, 2, 3]
        STArray.modifyArray a 2 (+ 7)
        return a
  check "ST unboxed array survives runSTUArray"
    (IArray.elems (unboxedST :: Unboxed.UArray Int Int32) == [1, 2, 10])
  flags <- MArray.newArray (0, _wordSize + 1) False
    :: IO (IOArray.IOUArray Int Bool)
  MArray.writeArray flags (_wordSize - 1) True
  MArray.writeArray flags _wordSize True
  MArray.writeArray flags (_wordSize + 1) True
  flagSnapshot <- MArray.freeze flags :: IO (Unboxed.UArray Int Bool)
  MArray.writeArray flags _wordSize False
  currentFlag <- MArray.readArray flags _wordSize
  check "Boolean IO freeze preserves packed bits and copies storage"
    ([flagSnapshot IArray.! i | i <- [_wordSize - 1, _wordSize, _wordSize + 1]]
      == [True, True, True] && not currentFlag)
  unsigned <- MArray.newListArray (0, 1) [0, 4294967295]
    :: IO (IOArray.IOUArray Int Word32)
#ifdef TVP_ARRAY_IDENTITY_EQ
  otherUnsigned <- MArray.newListArray (0, 1) [0, 4294967295]
    :: IO (IOArray.IOUArray Int Word32)
  check "0.5.8.1 unboxed wrapper Eq compares storage identity"
    (unsigned == unsigned && unsigned /= otherUnsigned)
#endif
  signed <- Unsafe.castIOUArray unsigned :: IO (InternalIO.IOUArray Int Int32)
  signedLast <- MArray.readArray signed 1
  MArray.writeArray signed 0 (-2)
  unsignedFirst <- MArray.readArray unsigned 0
  check "same-width IO unboxed cast shares representation"
    (signedLast == -1 && unsignedFirst == 4294967294)
  frozen <- InternalIO.unsafeFreezeIOUArray signed
  -- Neither mutable nor immutable source is used after the ownership transfer.
  thawed <- InternalIO.unsafeThawIOUArray frozen
  transferred <- MArray.getElems thawed
  check "internal unsafe IO conversion transfers intact contents" (transferred == [-2, -1])
  bytes <- MArray.newListArray (0, 3) [0, 65, 128, 255]
    :: IO (IOArray.IOUArray Int Word8)
  withBinaryFile "array-roundtrip.bin" WriteMode $ \handle -> IOArray.hPutArray handle bytes 4
  received <- SafeIO.newArray (0, 5) 17 :: IO (SafeIO.IOUArray Int Word8)
  count <- withBinaryFile "array-roundtrip.bin" ReadMode $ \handle -> SafeIO.hGetArray handle received 6
  receivedValues <- SafeMArray.getElems received
  check "handle IO preserves raw bytes and reports a short read"
    (count == 4 && receivedValues == [0, 65, 128, 255, 17, 17])
  putStrLn "array-mutable-ok"
