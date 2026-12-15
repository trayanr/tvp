{-# LANGUAGE TemplateHaskell #-}
module Main where

import Control.Monad (unless)
import System.Random (mkStdGen)
import Test.QuickCheck
import Test.QuickCheck.All

prop_reverseTwice :: [Int] -> Bool
prop_reverseTwice xs = reverse (reverse xs) == xs

return []

runProperties :: IO Bool
runProperties = $(forAllProperties)
  (quickCheckWithResult stdArgs { replay = Just (mkStdGen 42, 10),
                                 maxSuccess = 20, chatty = False })

main :: IO ()
main = do
  ok <- runProperties
  unless ok (error "QuickCheck Template Haskell property discovery")
  putStrLn "quickcheck-th-ok"
