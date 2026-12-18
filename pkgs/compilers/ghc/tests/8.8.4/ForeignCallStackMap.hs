{-# LANGUAGE GHCForeignImportPrim #-}
{-# LANGUAGE MagicHash #-}
{-# LANGUAGE UnboxedTuples #-}
{-# LANGUAGE UnliftedFFITypes #-}

module Main where

import Foreign (allocaArray, plusPtr, pokeElemOff, ptrToWordPtr, sizeOf)
import GHC.Exts (Addr#, RealWorld, State#, Word#)
import GHC.IO (IO(..))
import GHC.Ptr (Ptr(..))
import GHC.Types (Word(..))

foreign import prim "tvp_stack_map_roundtrip"
  roundtrip# :: Addr# -> State# RealWorld -> (# State# RealWorld, Word# #)

roundtrip :: Ptr Word -> IO Word
roundtrip (Ptr address) = IO $ \state ->
  case roundtrip# address state of
    (# state', result #) -> (# state', W# result #)

main :: IO ()
main = allocaArray 6 $ \first -> do
  let stride = sizeOf (0 :: Word)
      second = first `plusPtr` (3 * stride) :: Ptr Word
  pokeElemOff first 0 1
  pokeElemOff first 1 (fromIntegral (ptrToWordPtr second))
  pokeElemOff first 2 17
  pokeElemOff second 0 0
  pokeElemOff second 1 (fromIntegral (ptrToWordPtr second))
  pokeElemOff second 2 42
  result <- roundtrip first
  if result == 42
    then putStrLn "ghc-foreign-call-stack-map-ok"
    else fail ("stale stack value: " ++ show result)
