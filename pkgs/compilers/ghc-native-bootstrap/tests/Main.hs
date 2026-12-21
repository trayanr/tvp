module Main where

import Array
import Data.IORef
import Producer

main :: IO ()
main = do
  let tree = Node (Node Empty 1 Empty) 2 (Node Empty 3 Empty)
      values = listArray (0, 2) [7, 11, 13] :: Array Int Int
  ref <- newIORef (total tree + pick (41 :: Int))
  modifyIORef ref (+ 1)
  value <- readIORef ref
  if value == 49 && values ! 1 == 11
    then putStrLn "ghc-native-consumer-ok"
    else fail "native compiler/library consumer"
