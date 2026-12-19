module Main where

import Control.Exception (SomeException, try)
import Data.Dynamic (Dynamic)
import Data.List (isInfixOf)
import DynFlags (GeneralFlag(Opt_ExternalInterpreter), gopt_set)
import GHC
import System.Environment (getArgs)

main = do
  [top] <- getArgs
  result <- try (runGhc (Just top) $ do
    flags <- getSessionDynFlags
    _ <- setSessionDynFlags (gopt_set flags Opt_ExternalInterpreter)
    setContext [IIDecl (simpleImportDecl (mkModuleName "Prelude"))]
    dynCompileExpr "(42 :: Int)") :: IO (Either SomeException Dynamic)
  case result of
    Left exception
      | "this operation requires -fno-external-interpreter" `isInfixOf` show exception ->
          putStrLn "ghc-external-api-constraint-ok"
    _ -> error "external interpreter did not enforce local HValue API constraint"
