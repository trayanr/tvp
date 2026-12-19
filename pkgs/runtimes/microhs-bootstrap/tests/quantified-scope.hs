{-# LANGUAGE QuantifiedConstraints, RankNTypes, FlexibleContexts #-}
module QuantifiedScope where

data Hidden = Hidden
newtype Box a = Box a
instance Show a => Show (Box a) where
  show (Box value) = show value

conditional :: (Show Hidden => Show (Box Hidden)) => Int
conditional = 42

-- The implication is provable, but its assumed Show Hidden dictionary must
-- not become available to the following independent use of show.
main :: IO ()
main = if conditional == 42 then putStrLn (show Hidden) else return ()
