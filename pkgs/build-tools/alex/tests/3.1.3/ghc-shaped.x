{
module Main where
import System.IO (hPutStrLn, stderr)
import Data.Char (ord)
import Data.Word (Word8)
}
$letter = [a-z]
tokens :-
  <0,extended> $white+       ;
  <0> "forall" / { enabled } { mark "keyword-forall" }
  <0> ^ "line"              { mark "begin-line" }
  <extended> "->"           { mark "extended-arrow" }
  <0,extended> $letter+      { mark "identifier" }
{
-- GHC7.8.4 provides its own input/position and user-predicate interfaces and
-- invokes alexScanUser directly, without selecting a built-in wrapper.
type AlexInput = (Int, Char, [Word8], String)
alexGetByte :: AlexInput -> Maybe (Word8, AlexInput)
alexGetByte (_, _, [], []) = Nothing
alexGetByte (offset, prev, byte:bytes, rest) = Just (byte, (offset, prev, bytes, rest))
alexGetByte (offset, _, [], char:rest) = Just (fromIntegral (ord char), (offset + 1, char, [], rest))
alexInputPrevChar :: AlexInput -> Char
alexInputPrevChar (_, char, _, _) = char
enabled :: Bool -> AlexInput -> Int -> AlexInput -> Bool
enabled user _ _ _ = user
mark :: String -> AlexInput -> Int -> (String, Int, Int)
mark name (offset, _, _, _) len = (name, offset, len)
scanWith :: Bool -> Int -> String -> Either Int [(String, Int, Int)]
scanWith user sc input = loop (0, '\n', [], input)
  where
    loop original = case alexScanUser user original sc of
      AlexEOF -> Right []
      AlexError (offset, _, _, _) -> Left offset
      AlexSkip next _ -> loop next
      AlexToken next len action -> case loop next of
        Left offset -> Left offset
        Right rest -> Right (action original len : rest)
check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("alex ghc-shaped: " ++ name)
  if ok then return () else error name
main :: IO ()
main = do
  check "custom AlexInput and user predicates retain callback spans"
    (scanWith True 0 "forall x" == Right [("keyword-forall", 0, 6), ("identifier", 7, 1)]
      && scanWith False 0 "forall x" == Right [("identifier", 0, 6), ("identifier", 7, 1)])
  check "previous-character context distinguishes beginning of line"
    (scanWith True 0 "line x line\nline"
      == Right [("begin-line", 0, 4), ("identifier", 5, 1),
                ("identifier", 7, 4), ("begin-line", 12, 4)])
  check "named start codes select the intended dialect"
    (scanWith True extended "->x" == Right [("extended-arrow", 0, 2), ("identifier", 2, 1)]
      && scanWith True 0 "->x" == Left 0)
  check "lexical errors preserve input before the erroneous character"
    (scanWith True 0 "x @" == Left 2)
  putStrLn "alex-ghc-lexer-ok"
}
