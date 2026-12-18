{-# LANGUAGE ForeignFunctionInterface #-}
{-# LANGUAGE MagicHash #-}
{-# LANGUAGE UnboxedTuples #-}
{-# LANGUAGE UnliftedFFITypes #-}

-- Adapted from GHC's T19237 safe-FFI argument corruption regression:
-- https://github.com/ghc/ghc/commit/f192e623f579e09b7b5442cc707a40482b76e81e
module Main where

import Control.Concurrent (forkIO, killThread, yield)
import Control.Exception (bracket)
import Control.Monad (forever, replicateM_)
import GHC.Exts (Int#)

foreign import ccall safe "expect_999" expect_999 :: Int# -> IO ()

main :: IO ()
main = do
  -- Keep another runnable thread while safe calls release the capability.
  -- Yield explicitly so the worker can receive the cleanup exception even
  -- when optimization removes allocation from the loop.
  bracket (forkIO (forever yield)) killThread $ \_ ->
    replicateM_ 100000 (baz (# #))
  putStrLn "ghc-safe-foreign-call-ok"

{-# NOINLINE baz #-}
baz :: (# #) -> IO ()
baz c = expect_999 (bar c)

{-# NOINLINE bar #-}
bar :: (# #) -> Int#
bar (# #) = 999#
