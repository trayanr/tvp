module Main where
import qualified Text.ParserCombinators.Poly as P
import qualified Text.ParserCombinators.Poly.Plain as Plain
import qualified Text.ParserCombinators.Poly.Base as Base
import qualified Text.ParserCombinators.Poly.Result as Result
import Text.ParserCombinators.Poly.Parser ()
import qualified Text.ParserCombinators.Poly.State as State
import Text.ParserCombinators.Poly.StateParser ()

patternParser :: Plain.Parser (Maybe Int) Int
patternParser = do
  Just value <- Plain.next
  return value

main =
  let parsed = P.runParser (P.many1 (P.satisfy (< (3 :: Int)))) [1,2,3]
      soft = Plain.runParser (Plain.satisfy (== 'a') `Plain.onFail` return 'x') "b!"
      hard = case Plain.runParser
        (Base.commit (Plain.satisfy (== 'a')) `Plain.onFail` return 'x') "b!" of
          (Left message, rest) -> not (null message) && rest == "!"
          _ -> False
      patternFailure = case Plain.runParser patternParser [Nothing] of
        (Left message, []) -> not (null message)
        _ -> False
      state = State.runParser
        (do value <- State.next; State.stUpdate (+ value); State.stGet)
        (10 :: Int) [2,3]
      reparsed = P.runParser (P.next >> P.reparse [9] >> P.next) [1,2 :: Int]
      result = Result.resultToEither (Result.Committed (Result.Success "tail" (7 :: Int)))
  in if parsed == (Right [1,2], [3]) && soft == (Right 'x', "b!")
      && hard && patternFailure && state == (Right 12, 12, [3])
      && reparsed == (Right 9, [2]) && result == (Right 7, "tail")
    then putStrLn "plain-ok"
    else error "installed Polyparse plain/state/commit/MonadFail behavior failed"
