{-# LANGUAGE CPP #-}
module Main where

import Ambiguous
import AmbiguousData (Token(..))
#ifdef TVP_GLR_LABEL
import AmbiguousData (ExpressionLabel(..))
#endif
import qualified Data.Map as Map
import Data.List (sort)
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("happy GLR: " ++ name)
  if ok then return () else error name

results tokens = case doParse tokens of
  ParseOK root forest ->
#ifdef TVP_GLR_LABEL
    sort (decodeLabels forest root)
#else
    sort (decode (findBranches forest) root :: [Int])
#endif
  _ -> error "expected a successful ambiguous parse"

#ifdef TVP_GLR_LABEL
decodeLabels forest node = concatMap evaluateLabel (findBranches forest node)
  where
    evaluateLabel branch = case (unpack (b_sem branch) :: ExpressionLabel) of
      Value value -> [value]
      Add left right ->
        [a + b | a <- decodeLabels forest left, b <- decodeLabels forest right]
      Multiply left right ->
        [a * b | a <- decodeLabels forest left, b <- decodeLabels forest right]
#endif

findBranches forest node = case Map.lookup node forest of
  Just branches -> branches
  Nothing -> error "parse forest references an absent node"

main :: IO ()
main = do
  check "ambiguous expression retains both meanings"
    (results [[Number 1], [Plus], [Number 2], [Times], [Number 3]] == [7, 9])
  check "ambiguous lexemes retain both alternatives"
    (results [[Number 1, Number 2], [Plus], [Number 3]] == [4, 5])
  check "different parse trees retain duplicate semantic results"
    (results [[Number 1], [Plus], [Number 2], [Plus], [Number 3]] == [6, 6])
  check "invalid input reports a parse error"
    (case doParse [[Number 1], [Plus], [Times], [Number 2]] of
      ParseError _ _ -> True
      _ -> False)
  check "incomplete input reports premature EOF"
    (case doParse [[Number 1], [Plus]] of
      ParseEOF _ -> True
      _ -> False)
  putStrLn "happy-glr-ok"
