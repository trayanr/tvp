{-# LANGUAGE FlexibleContexts #-}
module Main where

import Control.Exception (SomeException, displayException, evaluate, try)
import Data.List (isInfixOf)
import qualified Control.Monad.Identity as Identity
import qualified Control.Monad.Trans as Trans
import qualified Control.Monad.Reader as Reader
import qualified Control.Monad.Reader.Class as ReaderClass
import qualified Control.Monad.State as State
import qualified Control.Monad.State.Class as StateClass
import qualified Control.Monad.State.Lazy as LazyState
import qualified Control.Monad.State.Strict as StrictState
import qualified Control.Monad.RWS as RWS
import qualified Control.Monad.RWS.Class as RWSClass
import qualified Control.Monad.RWS.Lazy as LazyRWS
import qualified Control.Monad.RWS.Strict as StrictRWS

check :: String -> Bool -> IO ()
check name ok = if ok then return () else error name

throws :: String -> Int -> IO Bool
throws marker value = do
  outcome <- try (evaluate value) :: IO (Either SomeException Int)
  return $ case outcome of
    Left exception -> marker `isInfixOf` displayException exception
    Right _ -> False

stateAction :: StateClass.MonadState Int m => m (Int, Int)
stateAction = do
  old <- StateClass.state (\n -> (n, n + 2))
  StateClass.modify' (* 3)
  projected <- StateClass.gets (+ 1)
  return (old, projected)

readerStack :: Reader.ReaderT Int (StrictState.State Int) (Int, Int, Int)
readerStack = do
  before <- ReaderClass.ask
  Trans.lift (StateClass.modify (+ 1))
  scoped <- ReaderClass.local (+ 2) $ do
    environment <- ReaderClass.ask
    StateClass.modify (+ environment)
    ReaderClass.reader (* 2)
  after <- ReaderClass.ask
  return (before, scoped, after)

-- Happy1.19.12's authored ParseMonad uses this ReaderT-over-Either layout,
-- including the constructor for failure and asks for source line information.
parserLocation :: Reader.ReaderT (String, Int) (Either String) (String, Int)
parserLocation = do
  line <- Reader.asks snd
  Reader.ReaderT $ \(input, _) ->
    if null input then Left "empty parser input" else Right (input, line)

rwsAction :: RWSClass.MonadRWS Int [String] Int m => m (Int, Int, [String], Int, Int)
rwsAction = do
  environment <- RWSClass.ask
  initial <- RWSClass.get
  (value, heard) <- RWSClass.listen $ RWSClass.local (+ 1) $ do
    scoped <- RWSClass.ask
    RWSClass.modify (+ scoped)
    RWSClass.tell ["inside"]
    RWSClass.get
  RWSClass.censor (map (++ "!")) (RWSClass.tell ["tail"])
  outside <- RWSClass.ask
  return (environment, value, heard, outside, initial)

ignoredState :: StrictState.State Int Int
ignoredState = do
  StateClass.modify (const (error "unused non-strict new state"))
  return 7

forcedState :: StrictState.State Int Int
forcedState = do
  StateClass.modify' (const (error "strict class modify"))
  return 7

main :: IO ()
main = do
  check "Identity facade retains base Identity"
    (Identity.runIdentity (return (7 :: Int)) == 7)
  liftedIO <- Identity.runIdentityT (Trans.liftIO (return (9 :: Int)))
  check "Identity facade exports IdentityT and Trans lifts IO" (liftedIO == 9)
  check "default State uses class state/modify'/gets"
    (State.runState stateAction 4 == ((4, 19), 18))
  check "lazy State uses the same class operations"
    (LazyState.runState stateAction 4 == ((4, 19), 18))
  check "strict State uses the same class operations"
    (StrictState.runState stateAction 4 == ((4, 19), 18))
  check "Reader local restores environment while lower State survives"
    (StrictState.runState (Reader.runReaderT readerStack 5) 10
      == ((5, 14, 5), 18))
  check "Happy-shaped ReaderT constructor/runReaderT/asks succeeds"
    (Reader.runReaderT parserLocation ("grammar", 12) == Right ("grammar", 12))
  check "Happy-shaped ReaderT preserves Either failure"
    (Reader.runReaderT parserLocation ("", 12) == Left "empty parser input")
  check "Happy-shaped ReaderT local scopes source line changes"
    (Reader.runReaderT (Reader.local (\(input, line) -> (input, line + 1)) parserLocation)
      ("grammar", 12) == Right ("grammar", 13))
  let expected = ((3, 14, ["inside"], 3, 10), 14, ["inside", "tail!"])
  check "default RWS combines the three capabilities"
    (RWS.runRWS rwsAction 3 10 == expected)
  check "lazy RWS class instances preserve local/listen/censor semantics"
    (LazyRWS.runRWS rwsAction 3 10 == expected)
  check "strict RWS class instances preserve local/listen/censor semantics"
    (StrictRWS.runRWS rwsAction 3 10 == expected)
  check "class modify permits an unneeded new state to stay lazy"
    (fst (StrictState.runState ignoredState 0) == 7)
  forced <- throws "strict class modify" (fst (StrictState.runState forcedState 0))
  check "class modify' forces the new state (mtl2.2.2 correction)" forced
  putStrLn "mtl-classes-ok"
