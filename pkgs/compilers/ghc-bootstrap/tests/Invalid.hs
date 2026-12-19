{-# OPTIONS -fglasgow-exts #-}
module Invalid where
import GHC.Prim (Int#, Char#)

invalid :: Int# -> Char#
invalid x = x
