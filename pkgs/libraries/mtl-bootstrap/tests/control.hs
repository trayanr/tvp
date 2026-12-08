{-# LANGUAGE FlexibleContexts #-}
module Main where

import qualified Control.Monad.Cont as Cont
import qualified Control.Monad.Cont.Class as ContClass
import qualified Control.Monad.Accum as Accum
import qualified Control.Monad.Select as Select
import qualified Control.Monad.Trans.Select as SelectT
import qualified Control.Monad.Reader as Reader
import qualified Control.Monad.State.Class as StateClass
import qualified Control.Monad.State.Strict as State
import qualified Control.Monad.Writer.Class as WriterClass
import qualified Control.Monad.Writer.CPS as CPSWriter
import qualified Control.Monad.RWS.CPS as CPSRWS
import qualified Control.Monad.Identity as Identity
import qualified Control.Monad.Error.Class as Error
import qualified Control.Monad.Except as Except
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("mtl control: " ++ name)
  if ok then return () else error name

accumAction :: Accum.MonadAccum [String] m => m ([String], Int, String, [String])
accumAction = do
  before <- Accum.look
  Accum.add ["one"]
  count <- Accum.looks length
  preceding <- Accum.accum (\values -> (last values, ["two"]))
  after <- Accum.look
  return (before, count, preceding, after)

accumError :: Except.ExceptT String (Accum.Accum [String]) Int
accumError = do
  Accum.add ["before"]
  Error.throwError "stop"
  Accum.add ["unreachable"]
  return 99

accumWriter :: CPSWriter.WriterT [String] (Accum.Accum [String]) [String]
accumWriter = do
  Accum.add ["a"]
  WriterClass.tell ["writer"]
  Accum.look

choice :: Select.MonadSelect Int m => m Int
choice = Select.select $ \score -> if score 3 >= score 5 then 3 else 5

selectedState :: State.StateT Int (SelectT.Select Int) Int
selectedState = do
  initial <- StateClass.get
  answer <- Select.select $ \score ->
    if score initial >= score (initial + 1) then initial else initial + 1
  StateClass.put (answer * 10)
  return answer

stateEscape :: State.StateT Int (Cont.Cont (Int, Int)) Int
stateEscape = do
  before <- StateClass.get
  value <- ContClass.callCC $ \exit -> do
    StateClass.put (before + 2)
    exit 7
    StateClass.put 99
    return 0
  current <- StateClass.get
  return (value + current)

writerEscape :: CPSWriter.WriterT [String] (Cont.Cont (Int, [String])) Int
writerEscape = do
  WriterClass.tell ["before"]
  value <- ContClass.callCC $ \exit -> do
    WriterClass.tell ["inside"]
    exit 7
    WriterClass.tell ["unreachable"]
    return 0
  WriterClass.tell ["tail"]
  return value

rwsEscape :: CPSRWS.RWST Int [String] Int (Cont.Cont (Int, Int, [String])) Int
rwsEscape = do
  WriterClass.tell ["before"]
  value <- ContClass.callCC $ \exit -> do
    StateClass.modify (+ 2)
    WriterClass.tell ["inside"]
    exit 7
    return 0
  WriterClass.tell ["tail"]
  current <- StateClass.get
  return (value + current)

genericEscape :: Identity.IdentityT (Cont.Cont Int) Int
genericEscape = ContClass.liftCallCC Cont.callCC $ \exit -> do
  exit 7
  error "unreachable generic continuation"

labelLoop :: Cont.Cont Int Int
labelLoop = do
  (again, value) <- ContClass.label (0 :: Int)
  if value < 3 then again (value + 1) else return value

main :: IO ()
main = do
  let expectedAccum = ((["seed"], 2, "one", ["seed", "one", "two"]), ["one", "two"])
  check "Accum class views initial input and additions but returns only additions"
    (Accum.runAccum accumAction ["seed"] == expectedAccum)
  check "DerivedVia ReaderT lifts the Accum capability"
    (Accum.runAccum (Reader.runReaderT (accumAction :: Reader.ReaderT () (Accum.Accum [String]) ([String], Int, String, [String])) ()) ["seed"]
      == expectedAccum)
  check "ExceptT accumulation before failure survives and later additions stop"
    (Accum.runAccum (Except.runExceptT accumError) ["seed"] == (Left "stop", ["before"]))
  check "CPS Writer keeps accumulation and writer output separate"
    (Accum.runAccum (CPSWriter.runWriterT accumWriter) ["seed"]
      == ((["seed", "a"], ["writer"]), ["a"]))
  check "Select class responds to the supplied ranking"
    (SelectT.runSelect choice id == 5 && SelectT.runSelect choice negate == 3)
  check "DerivedVia StateT selection ranks the complete resulting state"
    (SelectT.runSelect (State.runStateT selectedState 2) snd == (3, 30)
      && SelectT.runSelect (State.runStateT selectedState 2) (negate . snd) == (2, 20))
  check "StateT MonadCont escape preserves state at the escape site"
    (Cont.runCont (State.runStateT stateEscape 3) id == (12, 5))
  check "CPS Writer MonadCont discards the escaped region's output"
    (Cont.runCont (CPSWriter.runWriterT writerEscape) id == (7, ["before", "tail"]))
  check "CPS RWS MonadCont preserves escape state but discards inner output"
    (Cont.runCont (CPSRWS.runRWST rwsEscape 10 3) id == (12, 5, ["before", "tail"]))
  check "quantified generic liftCallCC works through IdentityT"
    (Cont.runCont (Identity.runIdentityT genericEscape) (* 2) == 14)
  check "label re-enters its continuation with the replacement value"
    (Cont.runCont labelLoop id == 3)
  putStrLn "continuation-accum-select-ok"
