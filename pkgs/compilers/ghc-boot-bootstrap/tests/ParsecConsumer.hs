module Main where

import Text.ParserCombinators.Parsec
import Text.ParserCombinators.Parsec.Expr
import Text.ParserCombinators.Parsec.Language (haskellDef)
import qualified Text.ParserCombinators.Parsec.Token as Token
import Text.ParserCombinators.Parsec.Perm

lexer = Token.makeTokenParser haskellDef

expression :: Parser Integer
expression = buildExpressionParser
  [[Infix (Token.reservedOp lexer "+" >> return (+)) AssocLeft]]
  (Token.integer lexer)

permutation :: Parser (Char, Char)
permutation = permute ((,) <$$> char 'a' <||> char 'b')

main :: IO ()
main =
  case (parse (expression >>= \x -> eof >> return x) "sum" "12 + 30",
        parse (permutation >>= \x -> eof >> return x) "perm" "ba",
        parse (expression >>= \x -> eof >> return x) "invalid" "12 + ?") of
    (Right 42, Right ('a', 'b'), Left err)
      | sourceName (errorPos err) == "invalid"
        && sourceLine (errorPos err) == 1
        && sourceColumn (errorPos err) == 6 -> putStrLn "ghc-boot-parsec-ok"
    _ -> error "native Parsec token/expression/permutation/error behavior failed"
