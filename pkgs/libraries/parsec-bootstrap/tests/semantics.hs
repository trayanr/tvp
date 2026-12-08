module Main where

import System.IO (hPutStrLn, stderr)

import qualified Text.Parsec as P
import qualified Text.Parsec.Char as Char
import qualified Text.Parsec.Combinator as Combinator
import qualified Text.Parsec.Error as Error
import qualified Text.Parsec.Pos as Pos
import qualified Text.Parsec.Prim as Prim
import qualified Text.Parsec.String as StringParsec
import qualified Text.ParserCombinators.Parsec as Legacy
import qualified Text.ParserCombinators.Parsec.Char as LegacyChar
import qualified Text.ParserCombinators.Parsec.Combinator as LegacyCombinator
import qualified Text.ParserCombinators.Parsec.Error as LegacyError
import qualified Text.ParserCombinators.Parsec.Pos as LegacyPos
import qualified Text.ParserCombinators.Parsec.Prim as LegacyPrim

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("parsec semantics: " ++ name)
  if ok then return () else error name

isFailure :: Either e a -> Bool
isFailure (Left _) = True
isFailure (Right _) = False

rightIs :: Eq a => a -> Either e a -> Bool
rightIs wanted (Right actual) = actual == wanted
rightIs _ (Left _) = False

-- A consumed failure commits the choice. The reduced reference shim instead
-- always backtracks, so accepting "ac" here would hide a missing interface.
committed :: StringParsec.Parser String
committed = Char.string "ab" P.<|> Char.string "ac"

retried :: StringParsec.Parser String
retried = (Prim.try (Char.string "ab") P.<|> Char.string "ac")
  <* Combinator.eof

failedLookAhead :: StringParsec.Parser String
failedLookAhead = Prim.lookAhead (Char.string "ab") P.<|> Char.string "ac"

retriedLookAhead :: StringParsec.Parser String
retriedLookAhead = (Prim.try (Prim.lookAhead (Char.string "ab"))
  P.<|> Char.string "ac") <* Combinator.eof

peek :: P.Parsec String Int (String, Int, String, String)
peek = do
  seen <- Prim.lookAhead (P.modifyState (+ 100) >> Char.string "ab")
  user <- P.getState
  remaining <- P.getInput
  consumed <- Char.string "ab"
  Combinator.eof
  return (seen, user, remaining, consumed)

rollback :: P.Parsec String Int (Int, String)
rollback = do
  result <- Prim.try (P.modifyState (+ 10) >> Char.string "ax"
      >> return (0, "unexpected"))
    P.<|> (do user <- P.getState
              text <- Char.string "ab"
              return (user, text))
  Combinator.eof
  return result

replaceState :: P.Parsec String Int (Char, Int, Pos.SourcePos)
replaceState = do
  before <- Prim.getParserState
  _ <- Prim.setParserState (Prim.State "z" (Pos.newPos "replaced" 4 9)
    (Prim.stateUser before + 1))
  c <- Char.anyChar
  user <- P.getState
  pos <- P.getPosition
  Combinator.eof
  return (c, user, pos)

-- Match the message contents explicitly: upstream Message equality compares
-- constructor kinds, so `Expect "..." elem errorMessages` is insufficient.
expects :: String -> Error.ParseError -> Bool
expects wanted err = any matches (Error.errorMessages err)
  where matches (Error.Expect actual) = actual == wanted
        matches _ = False

labelledError :: Bool
labelledError =
  case P.parse (Char.string "a\n" >> Prim.label (Char.char 'x') "letter x")
      "diagnostic" "a\nz" of
    Left err -> Error.errorPos err == Pos.newPos "diagnostic" 2 1
      && expects "letter x" err
      && not (expects "different label" err)
      && LegacyPos.sourceName (LegacyError.errorPos err) == "diagnostic"
      && LegacyPos.sourceLine (LegacyError.errorPos err) == 2
      && LegacyPos.sourceColumn (LegacyError.errorPos err) == 1
    Right _ -> False

data Lexeme = Lexeme Char Int deriving Show

nextToken :: P.Parsec [Lexeme] Int Char
nextToken = Prim.tokenPrimEx show nextPos (Just nextUser) match
  where nextPos pos (Lexeme _ width) _ = Pos.incSourceColumn pos width
        nextUser pos _ rest user = user + Pos.sourceColumn pos + length rest
        match (Lexeme c _) = if c == '!' then Nothing else Just c

tokenPair :: P.Parsec [Lexeme] Int (String, Int, Pos.SourcePos, Int)
tokenPair = do
  a <- nextToken
  b <- nextToken
  user <- P.getState
  pos <- P.getPosition
  remaining <- P.getInput
  Combinator.eof
  return ([a,b], user, pos, length remaining)

badTokenPosition :: Bool
badTokenPosition =
  case P.runParser tokenPair 10 "tokens" [Lexeme 'a' 2, Lexeme '!' 4] of
    Left err -> Error.errorPos err == Pos.newPos "tokens" 1 3
    Right _ -> False

legacy :: Legacy.Parser String
legacy = (LegacyPrim.pzero Legacy.<|> LegacyCombinator.count 2 LegacyChar.letter)
  <* LegacyCombinator.eof

main :: IO ()
main = do
  check "consumed choice commits and explicit try restores alternatives"
    (isFailure (P.parse committed "committed" "ac")
      && rightIs "ac" (P.parse retried "retried" "ac"))
  check "lookAhead preserves consumed failure unless wrapped in try"
    (isFailure (P.parse failedLookAhead "lookahead" "ac")
      && rightIs "ac" (P.parse retriedLookAhead "lookahead-try" "ac"))
  check "successful lookAhead restores input and user state"
    (rightIs ("ab", 3, "ab", "ab") (P.runParser peek 3 "peek" "ab"))
  check "try and alternative restore the failed branch's user state"
    (rightIs (7, "ab") (P.runParser rollback 7 "rollback" "ab"))
  check "full parser state replacement retains position and user state"
    (rightIs ('z', 5, Pos.newPos "replaced" 4 10)
      (P.runParser replaceState 4 "original" "unused"))
  check "label contents and precise source positions survive failures"
    (labelledError
      && Pos.updatePosString (Pos.initialPos "positions") "a\tb\nλ"
        == Pos.newPos "positions" 2 2)
  check "tokenPrimEx receives original positions and remaining token streams"
    (rightIs ("ab", 15, Pos.newPos "tokens" 1 7, 0)
      (P.runParser tokenPair 10 "tokens" [Lexeme 'a' 2, Lexeme 'b' 4])
      && badTokenPosition)
  check "legacy facade preserves real parser and combinator behavior"
    (rightIs "ok" (Legacy.parse legacy "legacy" "ok")
      && isFailure (Legacy.parse legacy "legacy" "ok!")
      && isFailure (Legacy.parse
        (LegacyChar.string "ab" Legacy.<|> LegacyChar.string "ac") "legacy" "ac")
      && rightIs "ac" (Legacy.parse
        (LegacyPrim.try (LegacyChar.string "ab") Legacy.<|> LegacyChar.string "ac")
        "legacy" "ac"))
  putStrLn "parsec-semantics-ok"
