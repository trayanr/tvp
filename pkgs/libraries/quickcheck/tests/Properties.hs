module Main where

import Control.Monad (unless)
import System.Random (mkStdGen)
import Test.QuickCheck
import Test.QuickCheck.Test (isSuccess)
import Test.QuickCheck.Gen (unGen)
import Test.QuickCheck.Function (Fun(..))

args :: Args
args = stdArgs { replay = Just (mkStdGen 1729, 20), maxSuccess = 40,
                 maxSize = 30, chatty = False }

reverseTwice :: [Int] -> Bool
reverseTwice xs = reverse (reverse xs) == xs

functionProperty :: Fun Int Int -> Int -> Int -> Bool
functionProperty (Fun _ f) x y = f x + f y == f y + f x

main :: IO ()
main = do
  ordinary <- quickCheckWithResult args reverseTwice
  functions <- quickCheckWithResult args functionProperty
  shrunk <- quickCheckWithResult args
    (forAllShrink (return (100 :: Int)) shrink (\n -> n < 0))
  let generated = unGen (vectorOf 6 (choose (1, 9) :: Gen Int)) (mkStdGen 1729) 20
      repeated = unGen (vectorOf 6 (choose (1, 9) :: Gen Int)) (mkStdGen 1729) 20
      shrinkingWorked = case shrunk of Failure { numShrinks = n } -> n > 0; _ -> False
  unless (isSuccess ordinary && numTests ordinary == 40 && isSuccess functions &&
          length generated == 6 && generated == repeated &&
          all (\n -> n >= 1 && n <= 9) generated && shrinkingWorked)
    (error "QuickCheck generator, function, property or shrinking interface")
  putStrLn "quickcheck-properties-ok"
