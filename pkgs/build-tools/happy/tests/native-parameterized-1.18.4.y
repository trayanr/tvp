{
module Main where

import Control.Monad.Error ()
import System.IO (hPutStrLn, stderr)
}

%name parseList Items
%name parseSingle Item
%partial parsePrefix Item
%tokentype { Char }
%monad { Either String } { (>>=) } { return }
%error { parseError }
%token item { 'a' }
%token comma { ',' }

%%

Items :: { String }
  : separated(item, comma) {% return $1 }

Item :: { Char }
  : item { $1 }

separated(p, separator)
  : p { [$1] }
  | p separator separated(p, separator) { $1 : $3 }

{
parseError :: [Char] -> Either String a
parseError = Left

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("happy ordinary: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  check "parameterized nonterminals and monadic reduction"
    (parseList "a,a,a" == Right "aaa" && parseList "a" == Right "a")
  check "full parser returns the offending token suffix"
    (parseList "a,,a" == Left ",a" && parseList "" == Left "")
  check "multiple entry points retain complete-input checking"
    (parseSingle "a" == Right 'a' && parseSingle "a,a" == Left ",a")
  check "partial entry point accepts a completed prefix"
    (parsePrefix "a,a" == Right 'a')
  putStrLn "happy-ordinary-ok"
}
