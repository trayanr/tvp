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

newtype Lift m a = Lift { runLift :: m a }
instance Functor m => Functor (Lift m) where
  fmap f (Lift value) = Lift (fmap f value)
instance Applicative m => Applicative (Lift m) where
  pure value = Lift (pure value)
  Lift f <*> Lift value = Lift (f <*> value)
instance Monad m => Monad (Lift m) where
  Lift value >>= f = Lift (value >>= runLift . f)

-- Both methods use superclasses of a quantified Monad dictionary. The
-- dictionary function must be applied before either superclass is projected.
hierarchy :: (forall m. Monad m => Monad (t m)) => t Maybe Int
hierarchy = fmap (+ 1) (pure 41)

class Base a where
  baseValue :: a -> Int
class Base a => Middle a where
  middleValue :: a -> Int
class Middle a => High a where
  highValue :: a -> Int

newtype Layer a = Layer a
instance Base Int where
  baseValue value = value
instance Base a => Base (Layer a) where
  baseValue (Layer value) = 100 + baseValue value
instance Base a => Middle (Layer a) where
  middleValue (Layer value) = 200 + baseValue value
instance Base a => High (Layer a) where
  highValue (Layer value) = 300 + baseValue value

tupleEvidence :: (forall a. Base a => (Middle (f a), High (f a)))
  => f Int -> (Int, Int, Int)
tupleEvidence value = (baseValue value, middleValue value, highValue value)

nestedEvidence :: (forall a. Base a => Show a => High (f a))
  => f Int -> (Int, Int, Int)
nestedEvidence value = (baseValue value, middleValue value, highValue value)

quantifiedChecks :: Bool
quantifiedChecks =
  genericShow (Box (42 :: Int)) == "42"
    && genericPair (BoxPair (42 :: Int) True) == "42/True"
    && unconditional (Constant 7) == "7"
    && conditional == 42
    && runLift (hierarchy :: Lift Maybe Int) == Just 42
    && tupleEvidence (Layer (42 :: Int)) == (142, 242, 342)
    && nestedEvidence (Layer (42 :: Int)) == (142, 242, 342)
