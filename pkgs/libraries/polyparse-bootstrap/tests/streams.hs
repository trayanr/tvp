module Main where
import qualified Data.ByteString.Lazy as Bytes
import qualified Data.ByteString.Lazy.Char8 as Chars
import qualified Data.Text.Lazy as Text
import qualified Text.ParserCombinators.Poly.ByteString as ByteParser
import qualified Text.ParserCombinators.Poly.ByteStringChar as CharParser
import qualified Text.ParserCombinators.Poly.Text as TextParser
import qualified Text.ParserCombinators.Poly.StateText as StateText
import qualified Text.Parse.ByteString as ParseBytes

decimal :: ParseBytes.TextParser Int
decimal = ParseBytes.parseDec

signedInteger :: ParseBytes.TextParser Integer
signedInteger = ParseBytes.parse

maybeInteger :: ParseBytes.TextParser (Maybe Integer)
maybeInteger = ParseBytes.parse

rejectedUnsigned :: String -> Bool
rejectedUnsigned input =
  case ParseBytes.runParser ParseBytes.parseUnsignedInteger (Chars.pack input) of
    (Left message, rest) -> Chars.unpack rest == input
      && message == "parsing Integer: not a digit\nexpected one or more decimal digits"
    _ -> False

main =
  let bytes = case ByteParser.runParser (ByteParser.manySatisfy (< 67)) (Bytes.pack [65,66,90]) of
        (Right value, rest) -> Bytes.unpack value == [65,66] && Bytes.unpack rest == [90]
        _ -> False
      chars = case CharParser.runParser (CharParser.many1Satisfy (/= ';')) (Chars.pack "ab;") of
        (Right value, rest) -> Chars.unpack value == "ab" && Chars.unpack rest == ";"
        _ -> False
      text = case TextParser.runParser (TextParser.many1Satisfy (/= ';')) (Text.pack "λx;") of
        (Right value, rest) -> Text.unpack value == "λx" && Text.unpack rest == ";"
        _ -> False
      stateText = case StateText.runParser
        (do value <- StateText.many1Satisfy (/= ';'); StateText.stUpdate (+ 1); return value)
        (5 :: Int) (Text.pack "λx;") of
          (Right value, state, rest) -> Text.unpack value == "λx" && state == 6 && Text.unpack rest == ";"
          _ -> False
      textNoMatch = case TextParser.runParser (TextParser.manySatisfy (== ';')) (Text.pack "λx;") of
        (Right value, rest) -> Text.null value && Text.unpack rest == "λx;"
        _ -> False
      textFailure = case TextParser.runParser (TextParser.many1Satisfy (== ';')) (Text.pack "λx;") of
        (Left message, rest) -> message == "Parse.many1Satisfy: failed" && Text.unpack rest == "λx;"
        _ -> False
      stateTextFailure = case StateText.runParser
        (StateText.many1Satisfy (== ';')) (5 :: Int) (Text.pack "λx;") of
          (Left message, state, rest) -> message == "Parse.many1Satisfy: failed"
            && state == 5 && Text.unpack rest == "λx;"
          _ -> False
      textReparse = case TextParser.runParser
        (do TextParser.reparse (Text.pack "λ"); TextParser.many1Satisfy (/= ';'))
        (Text.pack "x;") of
          (Right value, rest) -> Text.unpack value == "λx" && Text.unpack rest == ";"
          _ -> False
      number = case ParseBytes.runParser decimal (Chars.pack "42;") of
        (Right value, rest) -> value == 42 && Chars.unpack rest == ";"
        _ -> False
      largeSigned = case ParseBytes.runParser signedInteger (Chars.pack "-123456789012345678901234567890!") of
        (Right value, rest) -> value == -123456789012345678901234567890 && Chars.unpack rest == "!"
        _ -> False
      leadingZero = case ParseBytes.runParser ParseBytes.parseUnsignedInteger (Chars.pack "00042;") of
        (Right value, rest) -> value == 42 && Chars.unpack rest == ";"
        _ -> False
      maybeJust = case ParseBytes.runParser maybeInteger (Chars.pack "Just 42;") of
        (Right (Just value), rest) -> value == 42 && Chars.unpack rest == ";"
        _ -> False
      maybeNothing = case ParseBytes.runParser maybeInteger (Chars.pack "Nothing;") of
        (Right Nothing, rest) -> Chars.unpack rest == ";"
        _ -> False
      maybeFailure = case ParseBytes.runParser maybeInteger (Chars.pack "Bogus;") of
        (Left message, rest) -> message == "expected a Maybe (Just or Nothing)\n  expected Just got Bogus\n"
          && Chars.unpack rest == ";"
        _ -> False
  in if bytes && chars && text && stateText && number && largeSigned && leadingZero
      && textNoMatch && textFailure && stateTextFailure && textReparse
      && maybeJust && maybeNothing && maybeFailure
      && all rejectedUnsigned ["", "x", "+42"]
    then putStrLn "streams-ok"
    else error "installed Polyparse ByteString/Text integration failed"
