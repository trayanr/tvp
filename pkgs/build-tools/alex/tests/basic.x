{
module Basic where
}
%wrapper "basic"
$letter = [a-z]
$digit = [0-9]
@number = $digit{1,3}
tokens :-
  $white+       ;
  "--".*        ;
  "let"         { const "keyword-let" }
  "if" / "!"   { const "guarded-if" }
  $letter+      { id }
  @number       { ("number:" ++) }
  "=="          { const "equal-two" }
  "="           { const "equal-one" }
  "!"           { const "bang" }
{
tokens :: String -> [String]
tokens = alexScanTokens
basicCheck :: Bool
basicCheck = tokens "let letter == = if! -- skipped\nfoo 1234"
  == ["keyword-let", "letter", "equal-two", "equal-one", "guarded-if",
      "bang", "foo", "number:123", "number:4"]
}
