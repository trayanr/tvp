{-# LANGUAGE QuantifiedConstraints, RankNTypes, FlexibleContexts #-}
module QuantifiedChecks (quantifiedChecks) where

newtype Box a = Box a
instance Show a => Show (Box a) where
  show (Box value) = show value

data BoxPair a b = BoxPair a b
instance (Show a, Show b) => Show (BoxPair a b) where
  show (BoxPair first second) = show first ++ "/" ++ show second

data Constant a = Constant Int
instance Show (Constant a) where
  show (Constant value) = show value

genericShow :: (forall a. Show a => Show (f a)) => f Int -> String
genericShow value = show value

genericPair :: (forall a b. (Show a, Show b) => Show (f a b))
  => f Int Bool -> String
genericPair value = show value

unconditional :: (forall a. Show (f a)) => f Int -> String
unconditional value = show value

data Hidden = Hidden
conditional :: (Show Hidden => Show (Box Hidden)) => Int
conditional = 42

quantifiedChecks :: Bool
quantifiedChecks =
  genericShow (Box (42 :: Int)) == "42"
    && genericPair (BoxPair (42 :: Int) True) == "42/True"
    && unconditional (Constant 7) == "7"
    && conditional == 42
