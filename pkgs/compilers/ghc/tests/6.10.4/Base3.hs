module Main where

import Control.Exception (Exception, evaluate, try)
import Data.Generics (showConstr, toConstr)
import Data.List (isInfixOf)

main = do
  result <- try (evaluate (error "base3-error" :: Int)) :: IO (Either Exception Int)
  case result of
    Left exception | "base3-error" `isInfixOf` show exception
                   && showConstr (toConstr (Just (42 :: Int))) == "Just" -> putStrLn "ghc-base3-ok"
    _ -> error "installed base3 compatibility interfaces"
