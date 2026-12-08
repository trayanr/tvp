module Main where

import qualified Control.Applicative as A
import System.IO (hPutStrLn, stderr)

import qualified Text.ParserCombinators.Parsec as P
import qualified Text.ParserCombinators.Parsec.Char as C
import qualified Text.ParserCombinators.Parsec.Combinator as K
import qualified Text.ParserCombinators.Parsec.Error as E
import qualified Text.ParserCombinators.Parsec.Pos as S
import qualified Text.ParserCombinators.Parsec.Prim as R

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("parsec legacy: " ++ name)
  if ok then return () else error name

rightIs :: Eq a => a -> Either e a -> Bool
rightIs expected (Right actual) = actual == expected
rightIs _ (Left _) = False

isFailure :: Either e a -> Bool
isFailure (Left _) = True
isFailure (Right _) = False

-- This must fail after consuming 'a'. A parser that always backtracks would
-- incorrectly choose the second branch and hide the reference shim's defect.
committed :: P.Parser String
committed = C.string "ab" P.<|> C.string "ac"

retried :: P.Parser String
retried = (R.try (C.string "ab") P.<|> C.string "ac") <* K.eof

peek :: P.GenParser Char Int (String, Int, String, String)
peek = do
  seen <- K.lookAhead (R.updateState (+ 100) >> C.string "ab")
  user <- R.getState
  remaining <- R.getInput
  consumed <- C.string "ab"
  K.eof
  return (seen, user, remaining, consumed)

rollback :: P.GenParser Char Int (Int, String)
rollback = do
  result <- R.try (R.updateState (+ 20) >> C.string "ax"
      >> return (0, "wrong branch"))
    P.<|> (do user <- R.getState
              text <- C.string "ab"
              return (user, text))
  K.eof
  return result

replaceState :: P.GenParser Char Int (Char, String, Int, S.SourcePos)
replaceState = do
  before <- R.getParserState
  _ <- R.setParserState
    (R.State "xy" (S.newPos "replacement" 4 9) (R.stateUser before + 1))
  c <- C.anyChar
  remaining <- R.getInput
  user <- R.getState
  pos <- R.getPosition
  return (c, remaining, user, pos)

hasExpectation :: String -> E.ParseError -> Bool
hasExpectation wanted err = any matches (E.errorMessages err)
  where matches (E.Expect actual) = actual == wanted
        matches _ = False

-- Message equality upstream compares constructor kinds, not message contents.
-- Match the constructor and its actual String to make this diagnostic useful.
labelledError :: Bool
labelledError =
  case P.parse (C.string "a\n" >> R.label (C.char 'x') "letter x")
      "diagnostic" "a\nz" of
    Left err -> E.errorPos err == S.newPos "diagnostic" 2 1
      && hasExpectation "letter x" err
      && not (hasExpectation "different label" err)
      && S.sourceName (E.errorPos err) == "diagnostic"
      && S.sourceLine (E.errorPos err) == 2
      && S.sourceColumn (E.errorPos err) == 1
    Right _ -> False

explicitFailure :: P.Parser ()
explicitFailure = fail "deliberate parser failure"

failureMessage :: Bool
failureMessage =
  case P.parse explicitFailure "failure" "" of
    Left err -> any isDeliberate (E.errorMessages err)
    Right _ -> False
  where isDeliberate (E.Message text) = text == "deliberate parser failure"
        isDeliberate _ = False

data Piece = Piece Char Int deriving Show

piece :: P.GenParser Piece Int Char
piece = R.tokenPrimEx show nextPos (Just nextUser) match
  where nextPos pos (Piece _ width) _ = S.incSourceColumn pos width
        nextUser pos _ rest user = user + S.sourceColumn pos + length rest
        match (Piece c _) = if c == '!' then Nothing else Just c

pieces :: P.GenParser Piece Int (String, Int, S.SourcePos)
pieces = do
  first <- piece
  second <- piece
  user <- R.getState
  pos <- R.getPosition
  K.eof
  return ([first, second], user, pos)

badPiece :: Bool
badPiece =
  case P.runParser pieces 10 "pieces" [Piece 'a' 2, Piece '!' 4] of
    Left err -> E.errorPos err == S.newPos "pieces" 1 3
    Right _ -> False

listParser :: P.Parser [String]
listParser = K.between (C.char '[') (C.char ']')
  (K.sepBy1 (K.many1 C.digit) (C.char ',')) <* K.eof

main :: IO ()
main = do
  check "consumed failures commit; explicit try restores alternatives"
    (isFailure (P.parse committed "committed" "ac")
      && rightIs "ac" (P.parse retried "retried" "ac"))
  check "Applicative and Alternative use the real parser operations"
    (rightIs ('a','b') (P.parse
      (((,) <$> C.char 'a' <*> C.char 'b') <* K.eof) "applicative" "ab")
      && rightIs "ok" (P.parse ((A.empty A.<|> C.string "ok") <* K.eof)
        "alternative-empty" "ok")
      && isFailure (P.parse (C.string "ab" A.<|> C.string "ac")
        "alternative-commit" "ac"))
  check "successful lookAhead restores input and user state"
    (rightIs ("ab", 3, "ab", "ab") (P.runParser peek 3 "peek" "ab"))
  check "failed lookAhead retains consumption unless explicitly retried"
    (isFailure (P.parse
      (K.lookAhead (C.string "ab") P.<|> C.string "ac") "peek-failure" "ac")
      && rightIs "ac" (P.parse
        ((R.try (K.lookAhead (C.string "ab")) P.<|> C.string "ac") <* K.eof)
        "peek-retry" "ac"))
  check "try restores the failed branch's user state"
    (rightIs (7, "ab") (P.runParser rollback 7 "rollback" "ab"))
  check "raw parser-state replacement preserves remainder and position"
    (rightIs ('x', "y", 5, S.newPos "replacement" 4 10)
      (P.runParser replaceState 4 "original" "discarded"))
  check "labels and MonadFail preserve actual diagnostic messages"
    (labelledError && failureMessage)
  check "source positions account for tabs, lines and Unicode characters"
    (S.updatePosString (S.initialPos "positions") "a\tb\nλ"
      == S.newPos "positions" 2 2)
  check "custom tokens preserve input positions and user-state callbacks"
    (rightIs ("ab", 15, S.newPos "pieces" 1 7)
      (P.runParser pieces 10 "pieces" [Piece 'a' 2, Piece 'b' 4])
      && badPiece)
  check "list combinators reject malformed separators and trailing input"
    (rightIs ["12", "3"] (P.parse listParser "list" "[12,3]")
      && isFailure (P.parse listParser "list" "[12,,3]")
      && isFailure (P.parse listParser "list" "[12,3]tail"))
  putStrLn "parsec-semantics-ok"
