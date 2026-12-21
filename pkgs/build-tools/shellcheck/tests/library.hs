{-# LANGUAGE CPP #-}

module Main (main) where

import Control.Monad (unless)
import Data.Functor.Identity (runIdentity)
import ShellCheck.Checker (checkScript)
import ShellCheck.Interface
  ( cCode,
    crComments,
    csFilename,
    csScript,
    emptyCheckSpec,
    mockedSystemInterface,
    pcComment,
  )

#ifdef TVP_SHELLCHECK_DEV
import Data.List (isInfixOf)
import ShellCheck.Debug (stringToAst)
#endif

main :: IO ()
main = do
  let spec = emptyCheckSpec {csFilename = "test.sh", csScript = "#!/bin/bash\necho $1\n"}
      result = runIdentity (checkScript (mockedSystemInterface []) spec)
  unless (2086 `elem` map (cCode . pcComment) (crComments result)) $
    fail "ShellCheck.Checker omitted SC2086 for an unquoted expansion"
#ifdef TVP_SHELLCHECK_DEV
  unless ("Inner_T_Literal \"tvp_library_probe\"" `isInfixOf` show (stringToAst "echo tvp_library_probe")) $
    fail "ShellCheck.Debug omitted the command argument from its AST"
#endif
  putStrLn "library-ok"
