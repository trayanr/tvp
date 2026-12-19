{-# LANGUAGE QuantifiedConstraints, RankNTypes, FlexibleContexts #-}
module QuantifiedReject where

newtype Box a = Box a
instance Show a => Show (Box a) where
  show (Box value) = show value

unconditional :: (forall a. Show (f a)) => f Int -> String
unconditional value = show value

-- Show Int at this use site cannot prove Show (Box a) for every rigid a.
main :: IO ()
main = putStrLn (unconditional (Box (42 :: Int)))
