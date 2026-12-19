module Main where
import Foreign.C.Types (CInt)
foreign import ccall unsafe "abs" c_abs :: CInt -> CInt
main = print (c_abs (-42))
