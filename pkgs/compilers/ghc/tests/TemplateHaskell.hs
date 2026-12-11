module Main where

import Language.Haskell.TH (integerL, litE)

answer :: Integer
answer = $(litE (integerL 42))

main = print answer
