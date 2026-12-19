{-# LANGUAGE ForeignFunctionInterface #-}
module Main where

import Foreign.C.Types (CInt(..))
import Foreign.Ptr (FunPtr, freeHaskellFunPtr)

foreign import ccall "wrapper" makeCallback :: (CInt -> IO CInt) -> IO (FunPtr (CInt -> IO CInt))
foreign import ccall "dynamic" callCallback :: FunPtr (CInt -> IO CInt) -> CInt -> IO CInt

main = do
  callback <- makeCallback (\value -> return (value + 1))
  answer <- callCallback callback 41
  freeHaskellFunPtr callback
  if answer == 42 then putStrLn "ghc-callback-ok"
    else error "installed FFI callback adjustor"
