module Main where

import GHC (Target(..), TargetId(..), guessTarget, mkModuleName, moduleNameString)

main = do
  target <- guessTarget "Fixture.hs" Nothing
  case target of
    Target (TargetFile "Fixture.hs" Nothing) _
      | moduleNameString (mkModuleName "Fixture") == "Fixture" -> putStrLn "ghc-api-ok"
    _ -> error "installed compiler API target/module interfaces"
