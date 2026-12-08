module Main where

import Control.Applicative ((<|>))
import Control.Exception (SomeException, displayException, evaluate, try)
import Control.Monad.IO.Class (liftIO)
import Control.Monad.Fix (mfix)
import Control.Monad.Zip (mzip)
import Data.Functor.Identity (Identity(..))
import Data.List (isInfixOf)
import qualified Control.Monad.Signatures as Signatures
import qualified Control.Monad.Trans.Class as Trans
import qualified Control.Monad.Trans.State as State
import qualified Control.Monad.Trans.Writer as Writer
import qualified Control.Monad.Trans.Writer.Lazy as LazyWriter
import qualified Control.Monad.Trans.Writer.Strict as StrictWriter
import qualified Control.Monad.Trans.Writer.CPS as CPSWriter
import qualified Control.Monad.Trans.Except as Except
import qualified Control.Monad.Trans.Maybe as MaybeT
import qualified Control.Monad.Trans.Cont as Cont
import qualified Control.Monad.Trans.Identity as IdentityT
import qualified Control.Monad.Trans.Accum as Accum
import qualified Control.Monad.Trans.Select as Select

check :: String -> Bool -> IO ()
check name ok = if ok then return () else error name

throws :: String -> Int -> IO Bool
throws marker value = do
  outcome <- try (evaluate value) :: IO (Either SomeException Int)
  return $ case outcome of
    Left exception -> marker `isInfixOf` displayException exception
    Right _ -> False

defaultWriter :: Writer.Writer [String] (Int, [String])
defaultWriter = do
  Writer.tell ["start"]
  (value, heard) <- Writer.listen (Writer.tell ["inner"] >> return 3)
  Writer.censor (map (++ "!")) (Writer.tell ["tail"])
  Writer.pass (return ((value, heard), (++ ["end"])))

lazyWriter :: LazyWriter.Writer [String] (Int, [String])
lazyWriter = do
  LazyWriter.tell ["start"]
  (value, heard) <- LazyWriter.listen (LazyWriter.tell ["inner"] >> return 3)
  LazyWriter.censor (map (++ "!")) (LazyWriter.tell ["tail"])
  LazyWriter.pass (return ((value, heard), (++ ["end"])))

strictWriter :: StrictWriter.Writer [String] (Int, [String])
strictWriter = do
  StrictWriter.tell ["start"]
  (value, heard) <- StrictWriter.listen (StrictWriter.tell ["inner"] >> return 3)
  StrictWriter.censor (map (++ "!")) (StrictWriter.tell ["tail"])
  StrictWriter.pass (return ((value, heard), (++ ["end"])))

cpsWriter :: CPSWriter.Writer [String] (Int, [String])
cpsWriter = do
  CPSWriter.tell ["start"]
  (value, heard) <- CPSWriter.listen (CPSWriter.tell ["inner"] >> return 3)
  CPSWriter.censor (map (++ "!")) (CPSWriter.tell ["tail"])
  CPSWriter.pass (return ((value, heard), (++ ["end"])))

failedEffect :: Except.ExceptT String (State.State Int) Int
failedEffect = do
  Trans.lift (State.modify (+ 1))
  Except.throwE "stop"
  Trans.lift (State.modify (+ 100))
  return 99

failedMaybe :: MaybeT.MaybeT (State.State Int) Int
failedMaybe = do
  Trans.lift (State.modify (+ 1))
  MaybeT.MaybeT (return Nothing)
  Trans.lift (State.modify (+ 100))
  return 99

patternFailure :: MaybeT.MaybeT Identity Int
patternFailure = do
  Just value <- return Nothing
  return value

accumulation :: Accum.Accum [String] ([String], [String])
accumulation = do
  before <- Accum.look
  Accum.add ["one"]
  after <- Accum.look
  Accum.add ["two"]
  return (before, after)

choice :: Select.Select Int Int
choice = Select.select $ \score -> if score 3 >= score 5 then 3 else 5

catchString :: Signatures.Catch String (Except.ExceptT String Identity) Int
catchString = Except.catchE

callInt :: Signatures.CallCC (Cont.Cont Int) Int Int
callInt = Cont.callCC

passWriter :: Signatures.Pass [String] (Writer.Writer [String]) Int
passWriter = Writer.pass

main :: IO ()
main = do
  let expected = ((3, ["inner"]), ["start", "inner", "tail!", "end"])
  check "default Writer listen/censor/pass" (Writer.runWriter defaultWriter == expected)
  check "lazy Writer listen/censor/pass" (LazyWriter.runWriter lazyWriter == expected)
  check "strict Writer listen/censor/pass" (StrictWriter.runWriter strictWriter == expected)
  check "CPS Writer listen/censor/pass" (CPSWriter.runWriter cpsWriter == expected)
  check "Pass signature changes only the enclosed output"
    (Writer.runWriter (passWriter (Writer.writer ((8, reverse), ["a", "b"])))
      == (8, ["b", "a"]))
  check "ExceptT stops later effects and preserves earlier lower state"
    (State.runState (Except.runExceptT failedEffect) 0 == (Left "stop", 1))
  check "ExceptT recovery uses the error"
    (runIdentity (Except.runExceptT (catchString (Except.throwE "stop")
      (return . length))) == Right 4)
  check "MaybeT alternative runs after a failed branch with its lower effects"
    (State.runState (MaybeT.runMaybeT (failedMaybe <|> Trans.lift State.get)) 0
      == (Just 1, 1))
  check "MaybeT MonadFail pattern becomes Nothing"
    (runIdentity (MaybeT.runMaybeT patternFailure) == Nothing)
  check "IdentityT lift preserves Writer effects"
    (Writer.runWriter (IdentityT.runIdentityT
      (do value <- Trans.lift (Writer.writer (7, ["lift"])); return (value + 1)))
      == (8, ["lift"]))
  check "IdentityT MonadZip follows the lower list zipper"
    (IdentityT.runIdentityT (mzip (IdentityT.IdentityT [1, 2 :: Int])
      (IdentityT.IdentityT [10, 20, 30 :: Int])) == [(1, 10), (2, 20)])
  check "IdentityT MonadFix ties a productive result"
    (runIdentity (IdentityT.runIdentityT
      (mfix (\values -> return (1 : take 2 values))
        :: IdentityT.IdentityT Identity [Int])) == [1, 1, 1])
  liftedIO <- IdentityT.runIdentityT (liftIO (return (9 :: Int)))
  check "IdentityT MonadIO instance" (liftedIO == 9)
  check "Cont callCC exits before later computation"
    (Cont.runCont
      (do
        value <- callInt (\exit -> exit 7 >> error "unreachable continuation")
        return (value + 1))
      (* 2) == 16)
  check "Accum sees the input and preceding additions but returns only additions"
    (Accum.runAccum accumulation ["seed"]
      == ((["seed"], ["seed", "one"]), ["one", "two"]))
  check "Accum conversion appends its output to State"
    (State.runState (Accum.accumToStateT accumulation) ["seed"]
      == ((["seed"], ["seed", "one"]), ["seed", "one", "two"]))
  check "Select responds to the supplied objective"
    (Select.runSelect choice id == 5 && Select.runSelect choice negate == 3)
  check "Select to Cont evaluates the chosen answer"
    (runIdentity (Cont.runContT (Select.selectToContT choice) (Identity . negate)) == -3)
  check "lazy Writer can ignore an undefined intermediate pair"
    (fst (LazyWriter.runWriter
      ((LazyWriter.writer (error "unused lazy writer pair") :: LazyWriter.Writer [String] ())
        >> return 7)) == 7)
  strictForces <- throws "strict writer pair" $ fst (StrictWriter.runWriter
    ((StrictWriter.writer (error "strict writer pair") :: StrictWriter.Writer [String] ())
      >> return 7))
  check "strict Writer forces an intermediate pair" strictForces
  cpsForces <- throws "CPS writer output" $ fst (CPSWriter.runWriter
    ((CPSWriter.tell (error "CPS writer output") :: CPSWriter.Writer [String] ())
      >> return 7))
  check "CPS Writer forces each accumulated output" cpsForces
  putStrLn "writer-control-ok"
