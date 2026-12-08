{-# LANGUAGE DeriveDataTypeable, StandaloneKindSignatures, PolyKinds, RankNTypes #-}
module DataChecks (dataChecks) where

import Data.Data (Data, dataCast1, dataCast2, gmapQ, showConstr, toConstr)
import Data.Kind (Type)

newtype Box a = Box a

-- No Data instance: an absent parameter needs only automatic Typeable.
data NoData = NoData
type Phantom :: forall k. Type -> k -> Type
newtype Phantom a b = Phantom a deriving Data

-- These fixed Type parameters need Data dictionaries for working casts,
-- even though they never occur in a constructor field.
data Unary a = Unary deriving Data
data Binary a b = Binary deriving Data
data Other a = Other deriving Data

unary :: forall d. Data d => Box (Unary d)
unary = Box Unary

binary :: forall d e. (Data d, Data e) => Box (Binary d e)
binary = Box Binary

pair :: forall d e. (Data d, Data e) => Box (d, e)
pair = Box (error "cast argument must stay unevaluated")

phantom :: forall d e. (Data d, Data e) => Box (Phantom d e)
phantom = Box (Phantom (error "cast argument must stay unevaluated"))

dataChecks :: Bool
dataChecks =
  let value = Phantom (Just (3 :: Int)) :: Phantom (Maybe Int) NoData
      higher = Phantom (4 :: Int) :: Phantom Int Maybe
      unaryOK = case (dataCast1 unary :: Maybe (Box (Unary Int))) of
        Just (Box Unary) -> True
        Nothing -> False
      binaryOK = case (dataCast2 binary :: Maybe (Box (Binary Int Bool))) of
        Just (Box Binary) -> True
        Nothing -> False
      tupleOK = case (dataCast2 pair :: Maybe (Box (Int, Bool))) of
        Just _ -> True
        Nothing -> False
      mismatchOK = case (dataCast1 unary :: Maybe (Box (Other Int))) of
        Nothing -> True
        Just _ -> False
      polyDefaultOK = case (dataCast2 phantom :: Maybe (Box (Phantom Int Bool))) of
        Nothing -> True
        Just _ -> False
  in showConstr (toConstr value) == "Phantom"
    && gmapQ (showConstr . toConstr) value == ["Just"]
    && showConstr (toConstr higher) == "Phantom"
    && unaryOK && binaryOK && tupleOK && mismatchOK && polyDefaultOK
