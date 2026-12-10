{-# OPTIONS -fglasgow-exts #-}
module Consumer where
import GHC.Prim (Int#)

identity :: Int# -> Int#
identity value = value
