{
module Main where

import Control.Monad (unless)
import System.IO (hPutStrLn, stderr)
}

%name parseGroups Start
%tokentype { Char }
%monad { Maybe }
%token a { 'a' }
%token b { 'b' }
%token c { 'c' }
%attributetype { Attributes }
%attribute value { String }
%attribute count { Int }

%%

Start
  : As Bs Cs
      { $$ = $1 ++ $2 ++ $3
      ; $2.count = $1.count
      ; $3.count = $1.count
      }

As
  : a As { $$ = $1 : $>; $$.count = $>.count + 1 }
  |      { $$ = []; $$.count = 0 }

Bs
  : b Bs { $$ = $1 : $>; $>.count = $$.count - 1 }
  |      { $$ = []; where require ($$.count == 0) }

Cs
  : c Cs { $$ = $1 : $>; $>.count = $$.count - 1 }
  |      { $$ = []; where require ($$.count == 0) }

{
happyError _ = Nothing

require :: Bool -> Maybe ()
require ok = unless ok (fail "attribute counts differ")

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("happy attributes: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  check "synthesized strings and inherited counts agree"
    (parseGroups "" == Just ""
      && parseGroups "abc" == Just "abc"
      && parseGroups "aaaabbbbcccc" == Just "aaaabbbbcccc")
  check "attribute conditions reject unequal groups"
    (parseGroups "abbcc" == Nothing
      && parseGroups "aabcc" == Nothing
      && parseGroups "aabbc" == Nothing)
  check "ordinary syntax errors still reject"
    (parseGroups "acb" == Nothing)
  putStrLn "happy-attributes-ok"
}
