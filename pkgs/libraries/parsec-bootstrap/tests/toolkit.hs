module Main where

import System.IO (hPutStrLn, stderr)
import qualified Text.ParserCombinators.Parsec as P
import qualified Text.Parsec.Expr as E
import qualified Text.Parsec.Token as T
import qualified Text.Parsec.Language as L
import qualified Text.Parsec.Perm as Perm
import qualified Text.ParserCombinators.Parsec.Expr as LegacyE
import qualified Text.ParserCombinators.Parsec.Token as LegacyT
import qualified Text.ParserCombinators.Parsec.Language as LegacyL
import qualified Text.ParserCombinators.Parsec.Perm as LegacyPerm

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("parsec toolkit: " ++ name)
  if ok then return () else error name

failed :: Either e a -> Bool
failed (Left _) = True
failed (Right _) = False

lexer :: T.TokenParser ()
lexer = T.makeTokenParser L.haskellDef

expression :: P.Parser Integer
expression = E.buildExpressionParser table term
  where term = T.parens lexer expression P.<|> T.natural lexer
        binary name f assoc = E.Infix (T.reservedOp lexer name >> return f) assoc
        table =
          [ [E.Prefix (T.reservedOp lexer "-" >> return negate)
            ,E.Postfix (T.reservedOp lexer "!" >> return (+ 1))]
          , [binary "^" (^) E.AssocRight]
          , [binary "*" (*) E.AssocLeft]
          , [binary "+" (+) E.AssocLeft, binary "-" (-) E.AssocLeft]
          , [binary "<" (\a b -> if a < b then 1 else 0) E.AssocNone]
          ]

runExpression :: String -> Either P.ParseError Integer
runExpression = P.parse (T.whiteSpace lexer >> expression <* P.eof) "expression"

permuted :: P.Parser (String, Char, Char)
permuted = Perm.permute
  ((,,) Perm.<$?> ("", P.many1 (P.char 'a'))
    Perm.<||> P.char 'b' Perm.<|?> ('_', P.char 'c')) <* P.eof

requiredPair :: P.Parser (Char, Char)
requiredPair = Perm.permute ((,) Perm.<$$> P.char 'a' Perm.<||> P.char 'b') <* P.eof

legacyExpression :: P.Parser Integer
legacyExpression = LegacyE.buildExpressionParser
  [[LegacyE.Infix (P.char '+' >> return (+)) LegacyE.AssocLeft]]
  (read <$> P.many1 P.digit)

legacyPair :: P.Parser (Char, Char)
legacyPair = LegacyPerm.permute
  ((,) LegacyPerm.<$$> P.char 'a' LegacyPerm.<||> P.char 'b') <* P.eof

main :: IO ()
main = do
  check "expression precedence, left/right association and prefix/postfix"
    (runExpression "2+3*4" == Right 14
      && runExpression "2^3^2" == Right 512
      && runExpression "10-3-2" == Right 5
      && runExpression "(-2)! + 4" == Right 3)
  check "nonassociative and repeated-prefix expressions reject"
    (failed (runExpression "1<2<3") && failed (runExpression "- -2"))
  check "real language/token records preserve nested comments and reserved boundaries"
    (P.parse (T.whiteSpace lexer >> T.identifier lexer <* P.eof) "comments"
        "{- outer {- nested -} end -} answer" == Right "answer"
      && failed (P.parse (T.identifier lexer <* P.eof) "reserved" "let")
      && P.parse (T.identifier lexer <* P.eof) "identifier" "letter" == Right "letter"
      && failed (P.parse (T.reservedOp lexer "+" <* P.eof) "operator" "++"))
  check "token number and escaped Unicode literal helpers"
    (P.parse (T.natural lexer <* P.eof) "integer" "123456789012345678901234567890"
        == Right 123456789012345678901234567890
      && P.parse (T.natural lexer <* P.eof) "hex" "0x2a" == Right 42
      && P.parse (T.natural lexer <* P.eof) "octal" "0o52" == Right 42
      && P.parse (T.float lexer <* P.eof) "float" "1.25e2" == Right 125.0
      && P.parse (T.charLiteral lexer <* P.eof) "char" "'\\n'" == Right '\n'
      && P.parse (T.stringLiteral lexer <* P.eof) "string" "\"hello\\nλ\"" == Right "hello\nλ")
  check "token record combinators retain delimited lists"
    (P.parse (T.brackets lexer (T.commaSep lexer (T.natural lexer)) <* P.eof)
      "list" "[1, 2, 3]" == Right [1,2,3])
  check "existential permutation tree handles order/defaults/requirements"
    (P.parse permuted "permutation" "cbaa" == Right ("aa", 'b', 'c')
      && P.parse permuted "defaults" "b" == Right ("", 'b', '_')
      && failed (P.parse permuted "duplicate" "bb")
      && failed (P.parse permuted "required" "aac")
      && P.parse requiredPair "pair" "ba" == Right ('a', 'b'))
  check "legacy expression/token/language/permutation facades execute"
    (P.parse (legacyExpression <* P.eof) "legacy-expr" "20+22" == Right 42
      && P.parse (LegacyT.identifier (LegacyT.makeTokenParser LegacyL.haskellDef)
          <* P.eof) "legacy-token" "answer" == Right "answer"
      && P.parse legacyPair "legacy-perm" "ba" == Right ('a', 'b'))
  putStrLn "parsec-toolkit-ok"
