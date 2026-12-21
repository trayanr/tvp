{-# LANGUAGE ForeignFunctionInterface #-}
module Main where

import Control.Concurrent (forkIO, newEmptyMVar, putMVar, takeMVar)
import Control.Exception (bracket)
import Foreign.C.Types (CInt (..))
import Foreign.Ptr (FunPtr, freeHaskellFunPtr)

type Callback = CInt -> IO CInt

foreign import ccall "wrapper" makeCallback :: Callback -> IO (FunPtr Callback)
foreign import ccall "dynamic" invokeCallback :: FunPtr Callback -> Callback

main :: IO ()
main = do
  result <- newEmptyMVar
  _ <- forkIO (putMVar result ((10 ^ (80 :: Int) + 35 :: Integer) `mod` (10 ^ (80 :: Int))))
  offset <- takeMVar result
  bracket (makeCallback (pure . (+ 7))) freeHaskellFunPtr $ \callback ->
    invokeCallback callback (fromIntegral offset) >>= print
