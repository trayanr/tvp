{-# LANGUAGE FlexibleContexts #-}
module Main where

import Data.Functor.Product (Product(..))
import qualified Control.Monad.Writer as Writer
import qualified Control.Monad.Writer.Class as WriterClass
import qualified Control.Monad.Writer.Lazy as LazyWriter
import qualified Control.Monad.Writer.Strict as StrictWriter
import qualified Control.Monad.Writer.CPS as CPSWriter
import qualified Control.Monad.Error.Class as Error
import qualified Control.Monad.Except as Except
import qualified Control.Monad.State.Class as StateClass
import qualified Control.Monad.State.Strict as State

check :: String -> Bool -> IO ()
check name ok = if ok then return () else error name

writerAction :: WriterClass.MonadWriter [String] m => m (Int, [String])
writerAction = do
  WriterClass.tell ["start"]
  (value, heard) <- WriterClass.listen (WriterClass.tell ["inner"] >> return 3)
  WriterClass.censor (map (++ "!")) (WriterClass.tell ["tail"])
  WriterClass.pass (return ((value, heard), (++ ["end"])))

survivingState :: Except.ExceptT String (State.State Int) (Int, Int)
survivingState = Error.catchError
  (StateClass.put 99 >> Error.throwError "stop")
  (\message -> do current <- StateClass.get; return (current, length message))

rolledBackState :: State.StateT Int (Except.Except String) (Int, Int)
rolledBackState = Error.catchError
  (StateClass.put 99 >> Error.throwError "stop")
  (\message -> do current <- StateClass.get; return (current, length message))

errorCleanup :: Except.ExceptT String (CPSWriter.Writer [String]) Int
errorCleanup = Error.onError
  (do
    WriterClass.tell ["before"]
    Error.throwError "boom"
    WriterClass.tell ["unreachable"]
    return 99)
  (WriterClass.tell ["cleanup"])

cpsState :: CPSWriter.WriterT [String] (State.State Int) Int
cpsState = do
  StateClass.modify (+ 2)
  WriterClass.tell ["state"]
  StateClass.get

main :: IO ()
main = do
  let expected = ((3, ["inner"]), ["start", "inner", "tail!", "end"])
  check "default Writer class listen/censor/pass"
    (Writer.runWriter writerAction == expected)
  check "lazy Writer class listen/censor/pass"
    (LazyWriter.runWriter writerAction == expected)
  check "strict Writer class listen/censor/pass"
    (StrictWriter.runWriter writerAction == expected)
  check "CPS Writer class listen/censor/pass"
    (CPSWriter.runWriter writerAction == expected)
  check "pair Writer class listen/censor/pass preserves ordered output"
    ((writerAction :: ([String], (Int, [String]))) == (snd expected, fst expected))
  check "pair Writer writer/tell/listen through the public class interface"
    ((WriterClass.listen (WriterClass.tell "a" >> WriterClass.writer (42, "b"))
      :: (String, (Int, String))) == ("ab", (42, "ab")))
  check "ExceptT over State preserves state changed before failure"
    (State.runState (Except.runExceptT survivingState) 3 == (Right (99, 4), 99))
  check "StateT over Except rolls state back when entering its handler"
    (Except.runExcept (State.runStateT rolledBackState 3) == Right ((3, 4), 3))
  check "onError runs cleanup and rethrows while lower Writer output survives"
    (CPSWriter.runWriter (Except.runExceptT errorCleanup)
      == (Left "boom", ["before", "cleanup"]))
  check "tryError captures withError's transformed liftEither failure"
    (Except.runExcept
      (Error.tryError (Error.withError (++ "!") (Error.liftEither (Left "bad")))
        :: Except.Except String (Either String Int)) == Right (Left "bad!"))
  check "modifyError changes the eliminated exception type"
    ((Error.modifyError length
      (Error.throwError "oops" :: Except.ExceptT String (Either Int) Int)
      :: Either Int Int) == Left 4)
  check "CPS Writer lifts the lower State capability"
    (State.runState (CPSWriter.runWriterT cpsState) 3 == ((5, ["state"]), 5))
  let productErrors = Error.catchError (Pair (Left "abc") (Right 7)) (return . length)
        :: Product (Either String) (Either String) Int
  case productErrors of
    Pair left right -> check "mtl2.3.2 Product MonadError handles each branch"
      (left == Right 3 && right == Right 7)
  putStrLn "writer-error-ok"
