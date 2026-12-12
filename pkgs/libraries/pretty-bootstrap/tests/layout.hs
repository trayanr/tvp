module Main where

import Control.DeepSeq (rnf)
import qualified Data.Semigroup as Semi
import Data.String (fromString)
import qualified Text.PrettyPrint as P
import qualified Text.PrettyPrint.HughesPJ as HPJ
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("pretty layout: " ++ name)
  if ok then return () else error name

printer :: P.TextDetails -> String -> String
printer (P.Chr c) rest = c : rest
printer (P.Str s) rest = s ++ rest
printer (P.PStr s) rest = s ++ rest

main :: IO ()
main = do
  check "plain facade and HughesPJ retain document construction"
    (P.render (P.text "answer" P.<+> P.int 42) == "answer 42"
      && HPJ.isEmpty HPJ.empty
      && HPJ.render (HPJ.brackets (HPJ.hcat (HPJ.punctuate HPJ.comma [HPJ.int 1, HPJ.int 2]))) == "[1,2]")
  check "PageMode chooses a vertical layout at the declared width"
    (P.renderStyle (P.Style P.PageMode 8 1.0)
      (P.sep (map P.text ["alpha", "beta", "gamma"])) == "alpha\nbeta\ngamma")
  check "LeftMode and OneLineMode preserve their distinct newline behavior"
    (P.renderStyle (P.Style P.LeftMode 4 1.0)
      (P.nest 2 (P.text "x" P.$$ P.text "y")) == "x\ny"
      && P.renderStyle (P.Style P.OneLineMode 4 1.0)
        (P.text "x" P.$$ P.text "y") == "x y"
      && P.renderStyle (P.Style P.ZigZagMode 80 1.5) (P.text "zigzag") == "zigzag")
  check "Semigroup, Monoid and IsString use the upstream Doc instances"
    (P.render ((fromString "λ" :: P.Doc) Semi.<> P.text "x") == "λx"
      && P.render (mconcat [P.text "a", mempty, P.text "b"]) == "ab")
  check "portable Mode and Style Show/Eq remain available"
    (P.style == P.Style P.PageMode 100 1.5
      && show P.PageMode == "PageMode"
      && take 5 (show P.style) == "Style")
  check "general rendering and the real shared NFData interface work"
    (P.fullRender P.PageMode 80 1.0 printer "<end>" (P.text "value") == "value<end>"
      && (rnf (P.nest 2 (P.text "deep" P.$$ P.int 42)) `seq` True))
  putStrLn "pretty-layout-ok"
