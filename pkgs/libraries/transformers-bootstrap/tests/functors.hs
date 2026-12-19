module Main where

import Control.Applicative ((<|>))
import qualified Control.Applicative.Backwards as Backwards
import qualified Control.Applicative.Lift as Lift
import qualified Control.Monad.Trans.Writer as Writer
import Data.Bifunctor (bimap)
import Data.Bifoldable (bifoldMap)
import Data.Bitraversable (bitraverse)
import Data.Data (gmapQ, showConstr, toConstr)
import qualified Data.Foldable as Foldable
import Data.Foldable1 (foldMap1)
import Data.Functor.Classes (liftEq, liftCompare)
import qualified Data.Functor.Constant as Constant
import Data.Functor.Contravariant (contramap)
import qualified Data.Functor.Reverse as Reverse
import Data.List.NonEmpty (NonEmpty(..))
import Data.Traversable (traverse)

check :: String -> Bool -> IO ()
check name ok = if ok then return () else error name

data NoData = NoData

main :: IO ()
main = do
  let backwards = Backwards.forwards
        ((,) <$> Backwards.Backwards (Writer.writer (1 :: Int, ["left"]))
             <*> Backwards.Backwards (Writer.writer (2 :: Int, ["right"])))
  check "Backwards reverses applicative effects and keeps result positions"
    (Writer.runWriter backwards == ((1, 2), ["right", "left"]))
  check "Reverse folds in the opposite order"
    (Foldable.toList (Reverse.Reverse [1, 2, 3 :: Int]) == [3, 2, 1])
  let (reversedValue, reversedLog) = Writer.runWriter
        (traverse (\value -> Writer.writer (value * 2, [value]))
          (Reverse.Reverse [1, 2, 3 :: Int]))
  check "Reverse traversal reverses effects while retaining the structure"
    (Reverse.getReverse reversedValue == [2, 4, 6] && reversedLog == [3, 2, 1])
  check "Constant applicative combines output without phantom values"
    (Constant.getConstant
      ((,) <$> Constant.Constant ["a"] <*> Constant.Constant ["b"]
        :: Constant.Constant [String] (Int, Int)) == ["a", "b"])
  check "Constant supports the enabled Contravariant instance"
    (Constant.getConstant
      (contramap length (Constant.Constant ["fixed"] :: Constant.Constant [String] Int)
        :: Constant.Constant [String] String) == ["fixed"])
  check "Constant Bifunctor and Bifoldable ignore the absent second value"
    (Constant.getConstant
      (bimap (+ 1) length (Constant.Constant (4 :: Int)
        :: Constant.Constant Int String)) == 5
      && bifoldMap show show (Constant.Constant (4 :: Int)
        :: Constant.Constant Int Int) == "4")
  let (constantValue, constantLog) = Writer.runWriter
        (bitraverse (\value -> Writer.writer (value + 1, ["field"]))
          (\_ -> error "Constant has no second field")
          (Constant.Constant (4 :: Int) :: Constant.Constant Int String))
  check "Constant Bitraversable visits exactly its stored field"
    (Constant.getConstant constantValue == 5 && constantLog == ["field"])
  let reflected = Constant.Constant (Just (3 :: Int))
        :: Constant.Constant (Maybe Int) Bool
  check "Constant Data instance exposes its constructor and single stored field"
    (showConstr (toConstr reflected) == "Constant"
      && gmapQ (showConstr . toConstr) reflected == ["Just"])
  let nonDataPhantom = Constant.Constant (Just (3 :: Int))
        :: Constant.Constant (Maybe Int) NoData
      higherKindPhantom = Constant.Constant (4 :: Int)
        :: Constant.Constant Int Maybe
  check "Constant reflection needs no Data dictionary for its polymorphic phantom"
    (gmapQ (showConstr . toConstr) nonDataPhantom == ["Just"]
      && showConstr (toConstr higherKindPhantom) == "Constant")
  check "Lift errors accumulate from both applicative branches"
    (Lift.runErrors ((+) <$> Lift.failure ["first"] <*> Lift.failure ["second"]
      :: Lift.Errors [String] Int) == Left ["first", "second"])
  check "Lift successful applicative computation"
    (Lift.runErrors ((+) <$> pure 2 <*> pure 3 :: Lift.Errors [String] Int) == Right 5)
  check "Lift pure values can override an empty alternative"
    (((Lift.Other Nothing <|> Lift.Pure 9) :: Lift.Lift Maybe Int) == Lift.Pure 9
      && Lift.unLift (Lift.Pure 7 :: Lift.Lift Maybe Int) == Just 7)
  check "Reverse Eq1 uses the supplied element relation"
    (liftEq (\left right -> abs left == abs right)
      (Reverse.Reverse [1, -2 :: Int]) (Reverse.Reverse [-1, 2 :: Int]))
  check "Constant Ord1 compares only its fixed output"
    (liftCompare compare (Constant.Constant ["a"] :: Constant.Constant [String] Int)
      (Constant.Constant ["b"] :: Constant.Constant [String] Int) == LT)
  let shown = show (Backwards.Backwards (Just (7 :: Int)))
  check "Backwards Read1 and Show1 integrate with base classes"
    (reads shown == [(Backwards.Backwards (Just (7 :: Int)), "")])
  check "modern Foldable1 instance preserves Reverse ordering"
    (foldMap1 (:[]) (Reverse.Reverse (1 :| [2, 3 :: Int])) == [3, 2, 1])
  check "modern Foldable1 instance for Lift Pure"
    (foldMap1 (:[]) (Lift.Pure 4 :: Lift.Lift NonEmpty Int) == [4])
  putStrLn "functors-ok"
