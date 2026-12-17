{-# LANGUAGE FlexibleContexts #-}
module Main where

import qualified Control.Monad.Writer as Writer
import qualified Control.Monad.Writer.Class as WriterClass
import qualified Control.Monad.Writer.Lazy as LazyWriter
import qualified Control.Monad.Writer.Strict as StrictWriter
import qualified Control.Monad.Error as LegacyError
import qualified Control.Monad.Error.Class as ErrorClass
import qualified Control.Monad.Except as Except
import qualified Control.Monad.List as List
import qualified Control.Monad.Cont as Cont
import qualified Control.Monad.Cont.Class as ContClass
import qualified Control.Monad.Identity as Identity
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

-- Parser generators depend on the class-polymorphic exception interface and
-- its interaction with transformer state, rather than only pure Either.
survivingState :: Except.ExceptT String (State.State Int) (Int, Int)
survivingState = ErrorClass.catchError
  (StateClass.put 99 >> ErrorClass.throwError "stop")
  (\message -> do current <- StateClass.get; return (current, length message))

rolledBackState :: State.StateT Int (Except.Except String) (Int, Int)
rolledBackState = ErrorClass.catchError
  (StateClass.put 99 >> ErrorClass.throwError "stop")
  (\message -> do current <- StateClass.get; return (current, length message))

legacyError :: LegacyError.ErrorT String Identity.Identity Int
legacyError = LegacyError.catchError
  (LegacyError.throwError "legacy")
  (return . length)

escape :: ContClass.MonadCont m => m Int
escape = ContClass.callCC $ \exit -> do
  exit 42
  return 0

main :: IO ()
main = do
  let expected = ((3, ["inner"]), ["start", "inner", "tail!", "end"])
  check "default Writer class listen/censor/pass"
    (Writer.runWriter writerAction == expected)
  check "lazy Writer class listen/censor/pass"
    (LazyWriter.runWriter writerAction == expected)
  check "strict Writer class listen/censor/pass"
    (StrictWriter.runWriter writerAction == expected)
  check "Happy-shaped mapWriter transforms both result and grammar diagnostics"
    (Writer.runWriter (Writer.mapWriter
      (\((value, heard), messages) -> (value + length heard, map ("grammar: " ++) messages))
      writerAction) == (4, map ("grammar: " ++) (snd expected)))
  check "base4.9 pair Writer instance preserves ordered output"
    ((writerAction :: ([String], (Int, [String]))) == (snd expected, fst expected))
  check "pair Writer writer/tell/listen through its public class"
    ((WriterClass.listen (WriterClass.tell "a" >> WriterClass.writer (42, "b"))
      :: (String, (Int, String))) == ("ab", (42, "ab")))
  check "ExceptT over State preserves state changed before failure"
    (State.runState (Except.runExceptT survivingState) 3 == (Right (99, 4), 99))
  check "StateT over Except restores state when entering its handler"
    (Except.runExcept (State.runStateT rolledBackState 3) == Right ((3, 4), 3))
  check "withExcept maps the actual liftEither failure"
    (Except.runExcept (Except.withExcept length
      (Except.liftEither (Left "bad") :: Except.Except String Int)) == Left 3)
  check "liftEither retains a successful parser value"
    (Except.runExcept (Except.liftEither (Right 17) :: Except.Except String Int) == Right 17)
  check "legacy ErrorT facade remains usable with transformers0.5"
    (Identity.runIdentity (LegacyError.runErrorT legacyError) == Right 6)
  check "legacy ListT preserves nondeterministic alternatives and bind order"
    (Identity.runIdentity (List.runListT
      (List.ListT (return [2, 3]) >>= \n -> List.ListT (return [n, n * 10])))
      == [2, 20, 3, 30 :: Int])
  check "class-polymorphic callCC escapes the remainder of a continuation"
    (Cont.runCont escape id == 42)
  check "ContT lifts continuation and lower State effects"
    (State.runState (Cont.runContT (ContClass.callCC $ \exit -> do
      StateClass.modify (+ 2)
      exit 11
      StateClass.put 99
      return 0) return) 3 == (11, 5 :: Int))
  putStrLn "mtl-effects-ok"
