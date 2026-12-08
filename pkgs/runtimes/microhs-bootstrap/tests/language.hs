module Main where
import Data.List (sort)
import qualified Data.Text as Text
import qualified Data.Text.Lazy as LazyText
import TimeChecks (timeChecks)
import DataChecks (dataChecks)
import TupleChecks (tupleChecks)
import QuantifiedChecks (quantifiedChecks)
import ApplicativeChecks (applicativeChecks)
import RecordChecks (recordChecks)

spanText :: (Char -> Bool) -> LazyText.Text -> (LazyText.Text, LazyText.Text)
spanText = LazyText.span

breakText :: (Char -> Bool) -> LazyText.Text -> (LazyText.Text, LazyText.Text)
breakText = LazyText.break

splitIs :: (LazyText.Text, LazyText.Text) -> (String, String) -> Bool
splitIs (prefix, suffix) expected =
  (LazyText.unpack prefix, LazyText.unpack suffix) == expected

textSplits =
  let chunked = LazyText.fromChunks
        [Text.empty, Text.pack "λ", Text.pack "x;", Text.pack "尾", Text.empty]
      boundary = LazyText.fromChunks [Text.pack "λx", Text.pack ";尾"]
      lazyInput = LazyText.fromChunks
        (Text.pack "λx" : error "lazy Text span forced the unneeded input tail")
  in splitIs (spanText (const True) LazyText.empty) ("", "")
    && splitIs (breakText (const False) LazyText.empty) ("", "")
    && splitIs (spanText (const False) chunked) ("", "λx;尾")
    && splitIs (breakText (const True) chunked) ("", "λx;尾")
    && splitIs (spanText (const True) chunked) ("λx;尾", "")
    && splitIs (breakText (const False) chunked) ("λx;尾", "")
    && splitIs (spanText (/= ';') chunked) ("λx", ";尾")
    && splitIs (breakText (== ';') chunked) ("λx", ";尾")
    && splitIs (spanText (/= ';') boundary) ("λx", ";尾")
    && splitIs (breakText (== ';') boundary) ("λx", ";尾")
    && LazyText.unpack (LazyText.take 2 (fst (spanText (const True) lazyInput))) == "λx"

main = do
  recordChecks
  if sort [3,1,2] == [1,2,3]
    && (product [1..25] :: Integer) == 15511210043330985984000000
    && Text.unpack (Text.pack "Haskell λ") == "Haskell λ"
    && textSplits
    && timeChecks
    && dataChecks
    && tupleChecks
    && quantifiedChecks
    && applicativeChecks
  then putStrLn "language-ok"
  else error "installed source compiler language/library integration failed"
