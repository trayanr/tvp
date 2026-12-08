{
module MonadLexer where
}
%wrapper "monad"
tokens :-
  <0> $white+       { skip }
  <0> "/*"          { begin comment }
  <comment> "*/"    { begin 0 }
  <comment> [^\*]+  { skip }
  <comment> \*      { skip }
  <comment> \n      { skip }
  <0> [a-z]+        { token (\(_,_,input) len -> Word (take len input)) }
{
data Token = Word String | End deriving (Eq, Show)
alexEOF :: Alex Token
alexEOF = return End
scan :: String -> Either String [String]
scan input = runAlex input loop
  where
    loop = do
      next <- alexMonadScan
      case next of
        End -> return []
        Word word -> do rest <- loop; return (word : rest)
monadCheck :: Bool
monadCheck = scan "alpha /* hidden\nwords **/ beta" == Right ["alpha", "beta"]
  && (case scan "alpha @" of Left _ -> True; Right _ -> False)
  && runAlex "" (alexSetStartCode 7 >> alexGetStartCode) == Right 7
  && runAlex "" ((,) <$> pure (42 :: Int) <*> pure (7 :: Int)) == Right (42, 7)
}
