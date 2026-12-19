module Main where

import Compiler.Hoopl
  ( UniqueMap, freshUnique, mapFromList, mapLookup, mapSize
  , runSimpleUniqueMonad )

main = do
  let (left, right) = runSimpleUniqueMonad $ do
        a <- freshUnique
        b <- freshUnique
        return (a, b)
      values = mapFromList [(left, 20 :: Int), (right, 22)] :: UniqueMap Int
  if left /= right && mapSize values == 2
      && mapLookup left values == Just 20
      && mapLookup right values == Just 22
    then putStrLn "ghc-hoopl-ok"
    else error "installed Hoopl unique supply and map interface"
