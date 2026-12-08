{
module Posn where
}
%wrapper "posn"
tokens :-
  $white+  ;
  [a-z]+   { located }
{
located :: AlexPosn -> String -> (String, (Int, Int, Int))
located (AlexPn offset line column) text = (text, (offset, line, column))
posnCheck :: Bool
posnCheck = alexScanTokens "a\tbb\nc"
  == [("a", (0, 1, 1)), ("bb", (2, 1, 9)), ("c", (5, 2, 1))]
}
