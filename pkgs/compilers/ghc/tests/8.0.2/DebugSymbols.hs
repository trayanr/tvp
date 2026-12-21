{-# LANGUAGE ForeignFunctionInterface #-}
module Main where

import Foreign.C.String (CString, peekCString, withCString)
import Foreign.Ptr (FunPtr, Ptr, castFunPtrToPtr, nullPtr)
import System.Environment (getArgs)

foreign import ccall unsafe "DEBUG_LoadSymbols" loadSymbols :: CString -> IO ()
foreign import ccall "&DEBUG_LoadSymbols" loadSymbolsAddress :: FunPtr (CString -> IO ())
foreign import ccall unsafe "lookupGHCName" lookupName :: Ptr () -> IO CString

main = do
  [path] <- getArgs
  withCString path loadSymbols
  pointer <- lookupName (castFunPtrToPtr loadSymbolsAddress)
  if pointer == nullPtr then error "debug RTS did not load executable symbols" else do
    name <- peekCString pointer
    if name == "DEBUG_LoadSymbols" then putStrLn "ghc-debug-symbols-ok"
      else error "debug RTS BFD symbol identity"
