{-# LANGUAGE CPP #-}
module Main where

import Control.Concurrent (forkIO, forkOn, newEmptyMVar, putMVar, takeMVar)
import qualified Control.Exception as Exception
import Control.Monad (unless)
import qualified Control.Monad.Trans.State.Strict as State
import qualified Control.Concurrent.STM as STM
import Control.DeepSeq (deepseq)
import Control.Parallel.Strategies (parMap, rdeepseq)
import Data.Array
import qualified Data.ByteString.Char8 as Bytes
import qualified Data.Foldable as Foldable
import qualified Data.Data as Generic
import Data.List (isInfixOf)
import qualified Data.Map as Map
import qualified Data.Sequence as Sequence
import qualified Data.Primitive.ByteArray as Primitive
#ifdef TVP_GHC_VECTOR
import qualified Data.Primitive.Array as PrimitiveArray
import qualified Data.Traversable as Traversable
import qualified GHC.Exts as Exts
import qualified Data.Vector as Boxed
import qualified Data.Vector.Primitive as PrimitiveVector
import qualified Data.Vector.Storable as Storable
import qualified Data.Vector.Unboxed as Unboxed
#endif
import Data.Word (Word64)
import Data.Time.Calendar (fromGregorian, toGregorian, addDays)
import qualified Distribution.Text as CabalText
import qualified Distribution.Version as Cabal
import GHC.Conc (numCapabilities)
import System.Directory (doesFileExist, removeFile)
import System.Environment (getEnv)
import System.Exit (ExitCode(..))
import System.FilePath ((</>), takeFileName)
import System.IO (hPutStrLn, stderr)
import Data.Time.Format (defaultTimeLocale, formatTime)
import System.Mem (performGC)
import System.Posix.Process (getProcessID, forkProcess, executeFile, getProcessStatus, ProcessStatus(..))
import System.Process (readProcessWithExitCode, system)
import System.Random (mkStdGen, randomR)
import Text.PrettyPrint (render, text, (<+>))
import qualified Text.XHtml as XHtml

check label value = unless value (error label)

main = do
  check "array" (sum (elems (listArray (0, 2) [12, 14, 16] :: Array Int Int)) == 42)
  check "map" (Map.lookup 6 (Map.fromList [(6 :: Int, 42 :: Int)]) == Just 42)
  check "sequence" (Foldable.toList (Sequence.fromList [20 :: Int, 22]) == [20, 22])
  check "deepseq" ([20 :: Int, 22] `deepseq` True)
#ifdef TVP_GHC_VECTOR
  check "boxed vectors" (Boxed.sum (Boxed.map (+ 1) (Boxed.fromList [19 :: Int, 21])) == 42)
  check "boxed vector IsList conversions"
    (Boxed.toList (Exts.fromList [20, 22] :: Boxed.Vector Int) == [20, 22]
      && Boxed.toList (Exts.fromListN 2 [20, 22] :: Boxed.Vector Int) == [20, 22])
  check "primitive array list conversions"
    (PrimitiveArray.indexArray (PrimitiveArray.fromList [20, 22] :: PrimitiveArray.Array Int) 0 == 20
      && PrimitiveArray.indexArray (PrimitiveArray.fromListN 2 [20, 22] :: PrimitiveArray.Array Int) 1 == 22)
  check "boxed vector traversal"
    (Traversable.traverse (Just . (+ 1)) (Boxed.fromList [19 :: Int, 21])
      == Just (Boxed.fromList [20, 22]))
  check "unboxed vectors" (Unboxed.sum (Unboxed.map (\value -> value * value) (Unboxed.fromList [1 :: Int, 4, 5])) == 42)
  check "primitive vectors" (PrimitiveVector.sum (PrimitiveVector.fromList [20 :: Int, 22]) == 42)
  check "storable vectors" (Storable.sum (Storable.fromList [20 :: Int, 22]) == 42)
#endif
  mutable <- Primitive.newByteArray 16
  Primitive.writeByteArray mutable 0 (20 :: Word64)
  Primitive.writeByteArray mutable 1 (22 :: Word64)
  firstWord <- Primitive.readByteArray mutable 0 :: IO Word64
  secondWord <- Primitive.readByteArray mutable 1 :: IO Word64
  immutable <- Primitive.unsafeFreezeByteArray mutable
  check "primitive mutable/frozen byte arrays"
    (firstWord + secondWord == 42 && (Primitive.indexByteArray immutable 1 :: Word64) == 22)
  check "parallel evaluation strategy" (sum (parMap rdeepseq (\value -> value * value) [1 :: Int, 4, 5]) == 42)
  transactional <- STM.atomically (STM.newTVar (41 :: Int))
  previous <- STM.atomically
    ((STM.writeTVar transactional 99 >> STM.retry) `STM.orElse` do
      value <- STM.readTVar transactional
      STM.writeTVar transactional (value + 1)
      return value)
  current <- STM.atomically (STM.readTVar transactional)
  check "STM retry/orElse rollback" (previous == 41 && current == 42)
  awaited <- STM.atomically (STM.newTVar (0 :: Int))
  completed <- newEmptyMVar
  forkIO $ do
    value <- STM.atomically $ do
      candidate <- STM.readTVar awaited
      if candidate == 42 then return candidate else STM.retry
    putMVar completed value
  STM.atomically (STM.writeTVar awaited 42)
  result <- takeMVar completed
  check "STM concurrent handoff" (result == 42)
  check "bytestring" (Bytes.unpack (Bytes.reverse (Bytes.pack "evitan")) == "native")
  check "floating exponent" ((read "4.2e1" :: Double) == 42)
  let huge = 2 ^ (150 :: Int) :: Integer
  check "Integer ABI arithmetic" (read (show huge) == huge && quotRem (-huge - 1) huge == (-1, -1))
  -- Read the mantissas at runtime so optimization cannot replace the Integer
  -- conversions. integer-simple imports both word encoders from the shared RTS.
  writeFile "integer-mantissa" "1267650600228229401496703205376"
  mantissaText <- readFile "integer-mantissa"
  let mantissa = read mantissaText :: Integer
  check "Integer mantissa to Double" ((encodeFloat mantissa (-90) :: Double) == 1024)
  check "negative Integer mantissa to Double" ((encodeFloat (-mantissa) (-90) :: Double) == -1024)
  check "Integer mantissa to Float" ((encodeFloat mantissa (-90) :: Float) == 1024)
  check "negative Integer mantissa to Float" ((encodeFloat (-mantissa) (-90) :: Float) == -1024)
  removeFile "integer-mantissa"
  check "generic constructor" (Generic.showConstr (Generic.toConstr (Just (42 :: Int))) == "Just")
  check "transformers strict state" (State.evalState (State.modify (+ 1) >> State.get) (41 :: Int) == 42)
  check "Cabal Text version" (CabalText.display (Cabal.Version [8, 0, 2] []) == "8.0.2")
  check "random fixed range" (fst (randomR (42 :: Int, 42) (mkStdGen 12345)) == 42)
  check "Gregorian leap date" (toGregorian (addDays 1 (fromGregorian 2000 2 28)) == (2000, 2, 29))
  check "time explicit Gregorian locale" (formatTime defaultTimeLocale "%Y-%m-%d" (fromGregorian 2000 1 1) == "2000-01-01")
  check "pretty printer" (render (text "native" <+> text "42") == "native 42")
  -- Apply attributes after constructing Html, exercising the concrete Html
  -- instance of (!), whose infix definition must retain XHTML's own syntax.
  let html = XHtml.paragraph (XHtml.toHtml ("native-42" :: String)) :: XHtml.Html
      attributedHtml = html XHtml.! [XHtml.identifier "native-answer", XHtml.title "forty & two"]
      renderedHtml = XHtml.showHtmlFragment attributedHtml
  check "XHTML concrete Html attributes, escaping and rendering"
    (renderedHtml == "<p id=\"native-answer\" title=\"forty &amp; two\">native-42</p>")
  check "filepath" (takeFileName ("native" </> "answer") == "answer")
  writeFile "native-file" "native-42"
  exists <- doesFileExist "native-file"
  contents <- readFile "native-file"
  check "directory/file round trip" (exists && contents == "native-42")
  removeFile "native-file"
  removed <- doesFileExist "native-file"
  check "directory removal" (not removed)
  caught <- Exception.try (Exception.evaluate (error "native-error" :: Int)) :: IO (Either Exception.ErrorCall Int)
  case caught of
    Left exception -> check "extensible exception" ("native-error" `isInfixOf` show exception)
    Right _ -> error "extensible exception was not thrown"
  process <- getProcessID
  check "Unix process" (process > 0)
  smp <- getEnv "TVP_GHC_SMP"
  check "RTS capability count" (numCapabilities == (if smp == "YES" then 2 else 1))
  expectedShell <- getEnv "TVP_EXPECTED_SYSTEM_SHELL"
  -- Exercise the installed RTS fork implementation and the real child
  -- cleanup and wait at both N1 and N2, including profiled threaded ways.
  hPutStrLn stderr "ghc: Unix fork/exec/wait starting"
  child <- forkProcess (executeFile expectedShell True ["-c", "exit 23"]
             (Just [("LC_ALL", "C"), ("PATH", "")]))
  hPutStrLn stderr "ghc: fork returned; waiting for child"
  childStatus <- getProcessStatus True False child
  check "Unix fork execute wait" (childStatus == Just (Exited (ExitFailure 23)))
  hPutStrLn stderr "ghc: Unix fork/exec/wait passed"
  (exitCode, output, errors) <- readProcessWithExitCode expectedShell
    ["-c", "read value; printf '%s' \"$value\"; exit 23"] "native-42\n"
  check "process stdin/stdout/exit" (exitCode == ExitFailure 23 && output == "native-42" && null errors)
  readlink <- getEnv "TVP_SYSTEM_READLINK"
  status <- system ("PATH=; '" ++ readlink ++ "' /proc/$$/exe > system-shell; "
                    ++ "printf '%s\\n' \"$0\" > system-argv0; exit 23")
  check "system exit status" (status == ExitFailure 23)
  actualShell <- readFile "system-shell"
  check "system declared shell" (actualShell == expectedShell ++ "\n")
  argv0 <- readFile "system-argv0"
  check "system command argv0" (argv0 == expectedShell ++ "\n")
  left <- newEmptyMVar
  right <- newEmptyMVar
  if smp == "YES" then do
    forkOn 0 (putMVar left (20 :: Int))
    forkOn 1 (putMVar right (22 :: Int))
    return ()
   else do
    forkIO (putMVar left (20 :: Int))
    forkIO (putMVar right (22 :: Int))
    return ()
  a <- takeMVar left
  b <- takeMVar right
  check "concurrent workers" (a + b == 42)
  performGC
  putStrLn "ghc-consumer-ok"
