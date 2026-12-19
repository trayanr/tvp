module Main where

import Control.DeepSeq (rnf)
import Control.Exception (SomeException, evaluate, try)
import qualified Text.PrettyPrint.Annotated as A
import qualified Text.PrettyPrint.Annotated.HughesPJ as AHPJ
import qualified Text.PrettyPrint.HughesPJClass as PC
import qualified Text.PrettyPrint.Annotated.HughesPJClass as APC
import System.IO (hPutStrLn, stderr)

data Tag = Tag Int

instance PC.Pretty Tag where
  pPrint (Tag value) = PC.text "Tag" PC.<+> PC.int value

instance APC.Pretty Tag where
  pPrint (Tag value) = APC.text "Tag" APC.<+> APC.int value

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("pretty annotations/classes: " ++ name)
  if ok then return () else error name

throws :: IO a -> IO Bool
throws action = do
  result <- try (action >> return ()) :: IO (Either SomeException ())
  return (case result of Left _ -> True; Right _ -> False)

main :: IO ()
main = do
  let doc = AHPJ.annotate "outer" (A.text "λ" A.<+> A.annotate "inner" (A.text "x"))
      (rendered, spans) = A.renderSpans doc
  check "annotated facade and HughesPJ report nested character spans"
    (rendered == "λ x"
      && map A.spanAnnotation spans == ["outer", "inner"]
      && map A.spanStart spans == [0, 2]
      && map A.spanLength spans == [3, 1])
  let (mappedText, mappedSpans) = A.renderSpans (fmap (++ "!") doc)
  check "Doc and Span functors map annotations without changing rendered text"
    (mappedText == rendered && map A.spanAnnotation mappedSpans == ["outer!", "inner!"]
      && A.spanAnnotation (fmap (+ 1) (A.Span 2 3 (41 :: Int))) == 42)
  check "plain and annotated Pretty classes retain custom and standard instances"
    (PC.prettyShow (Tag 7) == "Tag 7" && APC.prettyShow (Tag 7) == "Tag 7"
      && PC.prettyShow (Just (42 :: Int)) == "Just 42"
      && APC.prettyShow ((True, 3) :: (Bool, Int)) == "(True, 3)"
      && A.render (APC.pPrint (Tag 7) :: A.Doc String) == "Tag 7")
  let poison = A.annotate (error "deep annotation payload" :: Int) (A.text "body")
  check "rendering does not force unused annotation payloads" (A.render poison == "body")
  deepThrows <- throws (evaluate (rnf poison))
  check "the actual NFData instance forces annotation payloads" deepThrows
  putStrLn "pretty-annotated-class-ok"
