module Main where
import qualified Text.ParserCombinators.HuttonMeijer as HM
import qualified Text.ParserCombinators.HuttonMeijerWallace as HMW
import qualified Text.ParserCombinators.Poly.Lazy as Lazy
import qualified Text.ParserCombinators.Poly.StateLazy as StateLazy
import qualified Text.ParserCombinators.Poly.Lex as Lex
import qualified Text.Parse as Parse

wallace :: HMW.Parser Int Char String (Char, Int)
wallace = do
  value <- HMW.item
  HMW.stupd (+ 1)
  state <- HMW.stget
  return (value, state)

listParser :: Parse.TextParser [Int]
listParser = Parse.parse

main =
  let hutton = HM.papply (HM.string "ab") "ab!" == [("ab", "!")]
      wallaceResult = HMW.papply' wallace 0 [Right 'a', Right 'b']
      lazyResult = Lazy.runParser (Lazy.next `Lazy.discard` Lazy.eof) "a"
      stateLazyResult = StateLazy.runParser (StateLazy.stUpdate (+ 1) >> StateLazy.next) (3 :: Int) "a!"
      lexer = Lex.LexReturn (7 :: Int) "" (\_ -> Lex.LexReturn 8 "" (const Lex.LexFinish))
      lexResult = Lex.runParser (do first <- Lex.next; second <- Lex.next; return (first, second)) lexer
      readResult = Parse.runParser listParser "[1,2,3]!"
  in if hutton && wallaceResult == Right [(('a',1),1,[Right 'b'])]
      && lazyResult == ('a', "") && stateLazyResult == ('a',4,"!")
      && lexResult == (Right (7,8), "") && readResult == (Right [1,2,3], "!")
    then putStrLn "alternatives-ok"
    else error "installed Polyparse historical/lazy/lexer/read interfaces failed"
