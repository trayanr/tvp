#if __GLASGOW_HASKELL__ != 602
#error This consumer requires the actual GHC 6.2 compiler macro.
#endif
module Producer (Tree(..), total, Pick(..)) where

data Tree a = Empty | Node (Tree a) a (Tree a)

total :: Num a => Tree a -> a
total Empty = 0
total (Node left value right) = total left + value + total right

class Pick a b | a -> b where
  pick :: a -> b

instance Pick Int Int where
  pick value = value + 1
