{-# OPTIONS -fglasgow-exts #-}
module Producer where
import GHC.Prim (Int#)

choose :: Int# -> Int#
choose x =
  {- A nested {- lexer -} comment before an unboxed literal. -}
  case 42# of
    42# -> x
    _ -> x
