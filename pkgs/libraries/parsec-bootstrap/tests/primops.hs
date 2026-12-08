module Main where

import System.Directory (removeFile)
import System.IO (hPutStrLn, stderr)

import qualified Text.ParserCombinators.Parsec as P
import qualified Text.ParserCombinators.Parsec.Char as C
import qualified Text.ParserCombinators.Parsec.Combinator as K
import qualified Text.ParserCombinators.Parsec.Error as E
import qualified Text.ParserCombinators.Parsec.Pos as S
import qualified Text.ParserCombinators.Parsec.Prim as R

-- A consumer of the same legacy API and declaration shapes used by GHC6.2.2's
-- genprimopcode: defaults, sections, typed primops, nested descriptions and
-- attributes. Every parsing operation comes from the installed Parsec provider.
data Ty = TyVar String | TyCon String [Ty] | TyArrow Ty Ty | TyTuple [Ty]
  deriving (Eq, Show)

data Value = Flag Bool | TextValue String deriving (Eq, Show)
data Entry = Section String String
  | Primop String String String Ty String [(String, Value)]
  deriving (Eq, Show)
data Specification = Specification [(String, Value)] [Entry]
  deriving (Eq, Show)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("parsec primops: " ++ name)
  if ok then return () else error name

rightIs :: Eq a => a -> Either e a -> Bool
rightIs expected (Right actual) = actual == expected
rightIs _ (Left _) = False

isFailure :: Either e a -> Bool
isFailure (Left _) = True
isFailure (Right _) = False

white :: P.Parser ()
white = R.skipMany
  ((C.space >> return ())
    P.<|> (R.try (C.string "--") >> R.skipMany (C.noneOf "\n") >> return ()))

lexeme :: P.Parser a -> P.Parser a
lexeme p = do value <- p; white; return value

symbol :: String -> P.Parser String
symbol = lexeme . C.string

idChar :: P.Parser Char
idChar = C.alphaNum P.<|> C.oneOf "#_"

keyword :: String -> P.Parser ()
keyword name = lexeme $ R.try $ do
  _ <- C.string name
  K.notFollowedBy idChar
  return ()

name :: P.Parser String
name = lexeme $ R.try $ do
  first <- C.lower
  rest <- R.many idChar
  let word = first : rest
  if elem word ["primop", "section", "with", "defaults", "thats_all_folks"]
    then R.unexpected ("reserved word " ++ word)
    else return word

constructor :: P.Parser String
constructor = lexeme $ do
  first <- C.upper
  rest <- R.many idChar
  return (first : rest)

quoted :: P.Parser String
quoted = lexeme $ K.between (C.char '"') (C.char '"') (R.many character)
  where character = (C.char '\\' >> C.oneOf "\\\"")
          P.<|> C.noneOf "\"\\\r\n"

braced :: P.Parser String
braced = lexeme (K.between (C.char '{') (C.char '}') (concat <$> R.many inside))
  where inside = (do _ <- C.char '{'
                     text <- concat <$> R.many inside
                     _ <- C.char '}'
                     return ("{" ++ text ++ "}"))
          P.<|> ((:[]) <$> C.noneOf "{}")

value :: P.Parser Value
value = (keyword "False" >> return (Flag False))
  P.<|> (keyword "True" >> return (Flag True))
  P.<|> (TextValue <$> braced)

option :: P.Parser (String, Value)
option = do
  key <- name
  _ <- symbol "="
  val <- value
  return (key, val)

primitiveType :: P.Parser Ty
primitiveType = (TyVar <$> name)
  P.<|> (do con <- constructor; return (TyCon con []))

termType :: P.Parser Ty
termType = (do con <- constructor
               args <- R.many primitiveType
               return (TyCon con args))
  P.<|> R.try
    (TyTuple <$> K.between (symbol "(#") (symbol "#)")
      (K.sepBy1 typeParser (symbol ",")))
  P.<|> K.between (symbol "(") (symbol ")") typeParser
  P.<|> primitiveType

typeParser :: P.Parser Ty
typeParser = K.chainr1 termType (symbol "->" >> return TyArrow)

category :: P.Parser String
category = K.choice (map one ["Dyadic", "Monadic", "Compare", "GenPrimOp"])
  where one kind = keyword kind >> return kind

entry :: P.Parser Entry
entry = (do keyword "section"
            title <- quoted
            description <- K.option "" braced
            return (Section title description))
  P.<|> (do keyword "primop"
            con <- constructor
            spelling <- quoted
            kind <- category
            signature <- typeParser
            description <- K.option "" braced
            attributes <- K.option [] (keyword "with" >> K.many1 option)
            return (Primop con spelling kind signature description attributes))

specification :: P.Parser Specification
specification = do
  white
  keyword "defaults"
  defaults <- R.many option
  entries <- R.many entry
  keyword "thats_all_folks"
  K.eof
  return (Specification defaults entries)

input :: String
input = unlines
  [ "-- Representative authored genprimopcode input"
  , "defaults"
  , "  has_side_effects = False"
  , "  strictness = {strict {arity}}"
  , "section \"Char#\" {Operations on {characters}.}"
  , "primop CharEqOp \"eqChar#\" Compare Char# -> Char# -> Bool"
  , "  with commutable = True"
  , "section \"State# λ\""
  , "primop ReadMutVarOp \"readMutVar#\" GenPrimOp"
  , "  MutVar# s a -> State# s -> (# State# s, a #)"
  , "  with has_side_effects = True"
  , "thats_all_folks"
  ]

expected :: Specification
expected = Specification
  [("has_side_effects", Flag False), ("strictness", TextValue "strict {arity}")]
  [ Section "Char#" "Operations on {characters}."
  , Primop "CharEqOp" "eqChar#" "Compare"
      (TyArrow (TyCon "Char#" [])
        (TyArrow (TyCon "Char#" []) (TyCon "Bool" [])))
      "" [("commutable", Flag True)]
  , Section "State# λ" ""
  , Primop "ReadMutVarOp" "readMutVar#" "GenPrimOp"
      (TyArrow (TyCon "MutVar#" [TyVar "s", TyVar "a"])
        (TyArrow (TyCon "State#" [TyVar "s"])
          (TyTuple [TyCon "State#" [TyVar "s"], TyVar "a"])))
      "" [("has_side_effects", Flag True)]
  ]

main :: IO ()
main = do
  check "legacy genprimopcode declaration shapes preserve types and attributes"
    (rightIs expected (P.parse specification "primops" input))
  check "explicit try handles shared delimiter prefixes and committed failures"
    (isFailure (P.parse (C.string "(#" P.<|> C.string "()") "commit" "()")
      && rightIs "()" (P.parse
        ((R.try (C.string "(#") P.<|> C.string "()") <* K.eof) "try" "()"))
  check "malformed declarations, nested bodies and trailing input are rejected"
    (isFailure (P.parse specification "trailing" (input ++ "unconsumed"))
      && isFailure (P.parse specification "bad-option"
        "defaults has_side_effects = Maybe thats_all_folks")
      && isFailure (P.parse specification "bad-type"
        "defaults primop Bad \"bad\" GenPrimOp Int# -> thats_all_folks")
      && isFailure (P.parse specification "bad-braces"
        "defaults strictness = {not closed"))
  writeFile "primops.input" input
  actualFile <- R.parseFromFile specification "primops.input"
  check "parseFromFile reads and parses the installed provider's actual IO input"
    (rightIs expected actualFile)
  writeFile "primops.input" (input ++ "unconsumed")
  rejectedFile <- R.parseFromFile specification "primops.input"
  check "file parser preserves the filename in a trailing-input failure"
    (case rejectedFile of
       Left err -> S.sourceName (E.errorPos err) == "primops.input"
       Right _ -> False)
  removeFile "primops.input"
  putStrLn "parsec-primops-ok"
