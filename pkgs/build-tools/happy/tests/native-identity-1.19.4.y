{
module Main where
}

%name parseOne
%tokentype { Char }
%error { parseError }
%token a { 'a' }

%%

One :: { Char }
  : a { $1 }

{
parseError :: [Char] -> a
parseError _ = error "unexpected input"

main :: IO ()
main =
  if parseOne "a" == 'a'
     && happyRunIdentity (pure (+) <*> pure (20 :: Int) <*> pure 22) == 42
    then putStrLn "happy-identity-applicative-ok"
    else error "non-monadic parser or generated Applicative application failed"
}
