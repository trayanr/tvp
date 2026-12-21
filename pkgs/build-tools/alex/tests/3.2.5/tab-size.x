{
module Main where
}
%wrapper "posn"
tokens :-
  $white+ ;
  [a-z]+ { located }
{
located (AlexPn offset line column) text = (text, (offset, line, column))
main :: IO ()
main =
  if alexScanTokens "a\tbb\tc"
       == [("a", (0, 1, 1)), ("bb", (2, 1, 5)), ("c", (5, 1, 9))]
  then putStrLn "alex-tab-size-ok"
  else error "custom tab size failed to preserve token positions"
}
