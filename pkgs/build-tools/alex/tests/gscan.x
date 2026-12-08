{
module Gscan where
}
%wrapper "gscan"
tokens :-
  <0,inside> $white+  ;
  <0> \[              { switch inside }
  <inside> \]         { switch 0 }
  <0> [a-z]+          { word "outer:" }
  <inside> [a-z]+     { word "inner:" }
{
switch next _ _ _ _ continue (_, words) = continue (next, words)
word prefix _ _ input len continue (sc, words) =
  continue (sc, (prefix ++ take len input) : words)
scan :: String -> [String]
scan = alexGScan stop []
  where
    stop _ _ "" (_, words) = reverse words
    stop _ _ _ _ = error "gscan lexical error"
gscanCheck :: Bool
gscanCheck = scan "let [ inner words ] tail"
  == ["outer:let", "inner:inner", "inner:words", "outer:tail"]
}
