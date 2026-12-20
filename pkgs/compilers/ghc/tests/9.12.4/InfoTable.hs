module Main where

import Control.Exception (evaluate)
import Data.List (isSuffixOf)
import GHC.InfoProv (InfoProv (..), whereFrom)

data Sample = Sample !Int

{-# NOINLINE makeSample #-}
makeSample :: Int -> Sample
makeSample n = Sample (n + 1)

main :: IO ()
main = do
  sample <- evaluate (makeSample 41)
  provenance <- whereFrom sample
  case provenance of
    Just info
      | ipMod info == "Main"
      , "InfoTable.hs" `isSuffixOf` ipSrcFile info ->
          putStrLn "ghc-ipe-ok"
    _ -> fail ("Unexpected info table provenance: " ++ show provenance)
