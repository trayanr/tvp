module Main where

import System.IO (hPutStrLn, stderr)
import Data.IORef (IORef, newIORef, modifyIORef, readIORef)
import Control.Monad.IO.Class (liftIO)
import qualified Data.ByteString.Char8 as BS
import qualified Data.ByteString.Lazy.Char8 as BL
import qualified Data.Text as T
import qualified Data.Text.Lazy as TL
import qualified Control.Monad.Reader as R
import qualified Control.Monad.State.Strict as S
import qualified Control.Monad.Except as E
import qualified Control.Monad.Cont as C
import qualified Text.Parsec as P
import qualified Text.Parsec.ByteString as PB
import qualified Text.Parsec.ByteString.Lazy as PBL
import qualified Text.Parsec.Text as PT
import qualified Text.Parsec.Text.Lazy as PTL

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("parsec streams: " ++ name)
  if ok then return () else error name

byteNumber :: P.Stream s m Char => P.ParsecT s () m Int
byteNumber = do
  _ <- P.string "abc"
  digits <- P.many1 P.digit
  P.eof
  return (read digits)

textNumber :: P.Stream s m Char => P.ParsecT s () m Int
textNumber = do
  _ <- P.string "λ尾"
  digits <- P.many1 P.digit
  P.eof
  return (read digits)

data Packet = Packet String
instance Monad m => P.Stream Packet m Char where
  uncons (Packet []) = return Nothing
  uncons (Packet (x:xs)) = return (Just (x, Packet xs))

readerParser :: P.ParsecT String () (R.Reader Int) Int
readerParser = do
  base <- R.ask
  nested <- R.local (+ 2) R.ask
  _ <- P.string "ok"
  P.eof
  return (base + nested)

-- try restores parser state, while effects in the underlying monad remain.
stateParser :: P.ParsecT String Int (S.State Int) (Int, Int, String)
stateParser = do
  result <- P.try (P.modifyState (+ 10) >> S.modify (+ 1)
      >> P.string "ax" >> return (0, 0, "unexpected"))
    P.<|> (do outer <- S.get
              user <- P.getState
              text <- P.string "ab"
              return (outer, user, text))
  P.eof
  return result

errorParser :: P.ParsecT String () (E.Except String) String
errorParser = E.catchError (E.throwError "caught") $ \message -> do
  _ <- P.string "ok"
  P.eof
  return message

continuationParser :: P.ParsecT String ()
  (C.Cont (Either P.ParseError (Int, String))) (Int, String)
continuationParser = do
  answer <- C.callCC $ \exit -> do
    _ <- P.char 'a'
    exit 42
    P.unexpected "unreachable continuation"
  rest <- P.getInput
  return (answer, rest)

appendParser :: P.Parsec String () String
appendParser = (P.many (P.char 'a') <> P.many (P.char 'b')) <* P.eof

ioParser :: IORef [String] -> P.ParsecT String () IO [String]
ioParser effects = do
  liftIO (modifyIORef effects (++ ["before"]))
  _ <- P.string "ok"
  liftIO (modifyIORef effects (++ ["after"]))
  P.eof
  liftIO (readIORef effects)

main :: IO ()
main = do
  check "strict/lazy ByteString streams retain chunked input"
    (P.parse (byteNumber :: PB.Parser Int) "bytes" (BS.pack "abc12") == Right 12
      && P.parse (byteNumber :: PBL.Parser Int) "lazy-bytes"
        (BL.fromChunks [BS.pack "a", BS.pack "bc", BS.pack "12"]) == Right 12)
  check "strict/lazy Text streams retain Unicode and chunks"
    (P.parse (textNumber :: PT.Parser Int) "text" (T.pack "λ尾42") == Right 42
      && P.parse (textNumber :: PTL.Parser Int) "lazy-text"
        (TL.fromChunks [T.pack "λ", T.pack "尾4", T.pack "2"]) == Right 42)
  writeFile "bytes.input" "abc12"
  writeFile "text.input" "λ尾42"
  bytes <- PB.parseFromFile byteNumber "bytes.input"
  lazyBytes <- PBL.parseFromFile byteNumber "bytes.input"
  text <- PT.parseFromFile textNumber "text.input"
  lazyText <- PTL.parseFromFile textNumber "text.input"
  check "all four installed stream file helpers use actual IO providers"
    (bytes == Right 12 && lazyBytes == Right 12
      && text == Right 42 && lazyText == Right 42)
  check "custom Stream input uses the public class interface"
    (P.parse (byteNumber :: P.Parsec Packet () Int) "packet" (Packet "abc12") == Right 12)
  check "Reader instance preserves local scope"
    (R.runReader (P.runParserT readerParser () "reader" "ok") 20 == Right 42)
  check "try rolls back parser state while preserving underlying State effects"
    (S.runState (P.runParserT stateParser 7 "state" "ab") 100
      == (Right (101, 7, "ab"), 101))
  check "MonadError catches provider errors through the parser transformer"
    (E.runExcept (P.runParserT errorParser () "except" "ok") == Right (Right "caught"))
  check "MonadCont escape preserves the current parser input"
    (C.runCont (P.runParserT continuationParser () "cont" "ab") id == Right (42, "b"))
  effects <- newIORef []
  ioResult <- P.runParserT (ioParser effects) () "io" "ok"
  observed <- readIORef effects
  check "MonadIO lifts real ordered effects inside ParsecT"
    (ioResult == Right ["before", "after"] && observed == ["before", "after"])
  check "Semigroup and Monoid concatenate actual parser results"
    (P.parse appendParser "append" "aabbb" == Right "aabbb"
      && P.parse (mempty :: P.Parsec String () String) "empty" "" == Right "")
  putStrLn "parsec-streams-ok"
