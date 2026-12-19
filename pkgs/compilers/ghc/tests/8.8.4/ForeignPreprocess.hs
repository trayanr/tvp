{-# LANGUAGE ForeignFunctionInterface #-}
module Main where

import Foreign.C.Types (CInt(..))

foreign import ccall unsafe "tvp_foreign_preprocess_answer"
  foreignAnswer :: IO CInt

main :: IO ()
main = do
  answer <- foreignAnswer
  if answer == 42 then putStrLn "ghc-foreign-preprocessor-ok"
    else error "foreign C preprocessing changed the actual result"
