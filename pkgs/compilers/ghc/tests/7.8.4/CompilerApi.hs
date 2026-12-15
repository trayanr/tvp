module Main where

import GHC (Target(..), TargetId(..), guessTarget, mkModuleName, moduleNameString, runGhc)
import System.Environment (getArgs)

main = do
  [top] <- getArgs
  target <- runGhc (Just top) (guessTarget "Fixture.hs" Nothing)
  case target of
    Target (TargetFile "Fixture.hs" Nothing) True Nothing
      | moduleNameString (mkModuleName "Fixture") == "Fixture" -> putStrLn "ghc-api-ok"
    _ -> error "installed GHC monad/target/module interfaces"
