{-# OPTIONS -fglasgow-exts #-}
module Consumer where
import GHC.Prim (Int#)
import Producer (choose)

result :: Int# -> Int#
result x = choose x
