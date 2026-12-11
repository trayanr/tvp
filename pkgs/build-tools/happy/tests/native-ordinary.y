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
  : Item {% return [$1] }
  | Item comma Items {% return ($1 : $3) }

Item :: { Char }
  : item { $1 }

{
parseError :: [Char] -> Either String a
parseError = Left

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("happy ordinary: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  check "explicit list productions and monadic reductions"
    (parseList "a,a,a" == Right "aaa" && parseList "a" == Right "a")
  check "full parser returns the offending token suffix"
    (parseList "a,,a" == Left ",a" && parseList "" == Left "")
  check "multiple entry points retain complete-input checking"
    (parseSingle "a" == Right 'a' && parseSingle "a,a" == Left ",a")
  check "partial entry point accepts a completed prefix"
    (parsePrefix "a,a" == Right 'a')
  putStrLn "happy-ordinary-ok"
}
