{-# LANGUAGE ForeignFunctionInterface #-}
{-# LANGUAGE MagicHash #-}
{-# LANGUAGE UnboxedTuples #-}
{-# LANGUAGE UnliftedFFITypes #-}

-- Adapted from GHC's T19237 safe-FFI argument corruption regression:
-- https://github.com/ghc/ghc/commit/f192e623f579e09b7b5442cc707a40482b76e81e
module Main where

import Control.Concurrent (forkIO, killThread)
import Control.Exception (bracket)
import Control.Monad (forever, replicateM_)
import GHC.Exts (Int#)

foreign import ccall safe "expect_999" expect_999 :: Int# -> IO ()

main :: IO ()
main = do
  -- The competing thread makes a capability available for reuse while each
  -- safe call is suspended. Keep the same workload as the upstream test.
  bracket (forkIO (forever (putStr ""))) killThread $ \_ ->
    replicateM_ 100000 (baz (# #))
  putStrLn "ghc-safe-foreign-call-ok"

{-# NOINLINE baz #-}
baz :: (# #) -> IO ()
baz c = expect_999 (bar c)

{-# NOINLINE bar #-}
bar :: (# #) -> Int#
bar (# #) = 999#
