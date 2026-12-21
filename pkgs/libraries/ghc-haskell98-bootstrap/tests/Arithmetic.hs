module Main where

import Array
import Bits
import Char
import Complex
import Int
import List
import Maybe
import Monad
import Random
import Ratio
import Word

check :: String -> Bool -> IO ()
check name ok = if ok then return () else fail name

main :: IO ()
main = do
  let a = listArray (1, 3) [7, 11, 13] :: Array Int Int
  check "Array and Ix" (a ! 2 == 11 && range (bounds a) == [1, 2, 3])
  check "Bits and Word" ((3 `shiftL` 5 :: Word32) == 96)
  check "Int8 wrapping" ((maxBound :: Int8) + 1 == minBound)
  check "Word8 wrapping" ((maxBound :: Word8) + 1 == 0)
  check "Char and List" (map toUpper (sort "cab") == "ABC")
  check "Maybe" (fromMaybe 9 (listToMaybe [17, 23 :: Int]) == 17)
  total <- foldM (\x y -> return (x + y)) 0 [1 .. 10 :: Int]
  check "Monad" (total == 55)
  check "Ratio" (1 % 3 + 1 % 6 == (1 % 2 :: Rational))
  check "Complex" (magnitude (3 :+ 4 :: Complex Double) == 5)
  let draws = take 5 (randomRs (1, 100 :: Int) (mkStdGen 23))
  check "seeded Random" (length draws == 5 && all (\n -> n >= 1 && n <= 100) draws)
  putStrLn "ghc-haskell98-arithmetic-ok"
