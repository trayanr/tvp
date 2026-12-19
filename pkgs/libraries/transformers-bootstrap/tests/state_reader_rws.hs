module Main where

import Control.Exception (SomeException, displayException, evaluate, try)
import Data.Functor.Identity (Identity, runIdentity)
import Data.List (isInfixOf)
import qualified Control.Monad.Trans.Class as Trans
import qualified Control.Monad.Signatures as Signatures
import qualified Control.Monad.Trans.Reader as Reader
import qualified Control.Monad.Trans.State as State
import qualified Control.Monad.Trans.State.Lazy as LazyState
import qualified Control.Monad.Trans.State.Strict as StrictState
import qualified Control.Monad.Trans.RWS as RWS
import qualified Control.Monad.Trans.RWS.Lazy as LazyRWS
import qualified Control.Monad.Trans.RWS.Strict as StrictRWS
import qualified Control.Monad.Trans.RWS.CPS as CPSRWS

check :: String -> Bool -> IO ()
check name ok = if ok then return () else error name

throws :: String -> Int -> IO Bool
throws marker value = do
  outcome <- try (evaluate value) :: IO (Either SomeException Int)
  return $ case outcome of
    Left exception -> marker `isInfixOf` displayException exception
    Right _ -> False

readerState :: Reader.ReaderT Int (State.StateT Int Identity) (Int, Int, Int)
readerState = do
  outer <- Reader.ask
  inner <- Reader.local (+ 3) Reader.ask
  Trans.lift (State.modify (+ inner))
  restored <- Reader.ask
  return (outer, inner, restored)

lazyState :: LazyState.State Int Int
lazyState = do
  before <- LazyState.get
  LazyState.modify (+ 3)
  after <- LazyState.get
  return (before * 10 + after)

strictState :: StrictState.State Int Int
strictState = do
  before <- StrictState.get
  StrictState.modify' (+ 3)
  after <- StrictState.get
  return (before * 10 + after)

defaultRWS :: RWS.RWS Int [String] Int (Int, Int)
defaultRWS = do
  before <- RWS.get
  environment <- RWS.ask
  RWS.tell ["outer"]
  inner <- RWS.local (+ 10) RWS.ask
  RWS.put (before + environment)
  RWS.tell [show inner]
  return (environment, inner)

lazyRWS :: LazyRWS.RWS Int [String] Int (Int, Int)
lazyRWS = do
  before <- LazyRWS.get
  environment <- LazyRWS.ask
  LazyRWS.tell ["outer"]
  inner <- LazyRWS.local (+ 10) LazyRWS.ask
  LazyRWS.put (before + environment)
  LazyRWS.tell [show inner]
  return (environment, inner)

strictRWS :: StrictRWS.RWS Int [String] Int (Int, Int)
strictRWS = do
  before <- StrictRWS.get
  environment <- StrictRWS.ask
  StrictRWS.tell ["outer"]
  inner <- StrictRWS.local (+ 10) StrictRWS.ask
  StrictRWS.put (before + environment)
  StrictRWS.tell [show inner]
  return (environment, inner)

cpsRWS :: CPSRWS.RWS Int [String] Int (Int, Int)
cpsRWS = do
  before <- CPSRWS.get
  environment <- CPSRWS.ask
  CPSRWS.tell ["outer"]
  inner <- CPSRWS.local (+ 10) CPSRWS.ask
  CPSRWS.put (before + environment)
  CPSRWS.tell [show inner]
  return (environment, inner)

-- Give the exported operation-signature alias a concrete consumer.
listenRWS :: Signatures.Listen [String] (RWS.RWS Int [String] Int) Int
listenRWS = RWS.listen

main :: IO ()
main = do
  check "ReaderT local restores its environment and lift updates lower state"
    (runIdentity (State.runStateT (Reader.runReaderT readerState 4) 10)
      == ((4, 7, 4), 17))
  check "default State interface"
    (State.runState (State.modify (+ 2) >> State.get) (3 :: Int) == (5, 5))
  check "lazy State transitions" (LazyState.runState lazyState 5 == (58, 8))
  check "strict State transitions" (StrictState.runState strictState 5 == (58, 8))
  let expected = ((3, 13), 8, ["outer", "13"])
  check "default RWS environment, output and state" (RWS.runRWS defaultRWS 3 5 == expected)
  check "lazy RWS environment, output and state" (LazyRWS.runRWS lazyRWS 3 5 == expected)
  check "strict RWS environment, output and state" (StrictRWS.runRWS strictRWS 3 5 == expected)
  check "CPS RWS environment, output and state" (CPSRWS.runRWS cpsRWS 3 5 == expected)
  check "RWS listen signature and output"
    (RWS.runRWS (listenRWS (RWS.tell ["heard"] >> return 9)) 3 5
      == ((9, ["heard"]), 5, ["heard"]))
  check "lazy State can ignore an undefined intermediate pair"
    (fst (LazyState.runState
      ((LazyState.state (\_ -> error "unused lazy state pair") :: LazyState.State Int ())
        >> return 7) 0) == 7)
  strictStateForces <- throws "strict state pair" $ fst (StrictState.runState
    ((StrictState.state (\_ -> error "strict state pair") :: StrictState.State Int ())
      >> return 7) 0)
  check "strict State forces an intermediate pair" strictStateForces
  check "lazy RWS can ignore an undefined intermediate triple"
    (let (value, _, _) = LazyRWS.runRWS
           ((LazyRWS.rws (\_ _ -> error "unused lazy RWS triple")
              :: LazyRWS.RWS Int [String] Int ()) >> return 7) 0 0
     in value == 7)
  strictRWSForces <- throws "strict RWS triple" $
    let (value, _, _) = StrictRWS.runRWS
          ((StrictRWS.rws (\_ _ -> error "strict RWS triple")
             :: StrictRWS.RWS Int [String] Int ()) >> return 7) 0 0
    in value
  check "strict RWS forces an intermediate triple" strictRWSForces
  putStrLn "state-reader-rws-ok"
