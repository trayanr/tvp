module Main where

classify :: Int -> Int
classify value | value > 0 = 42
               | otherwise = 0

main = print (classify 1)
