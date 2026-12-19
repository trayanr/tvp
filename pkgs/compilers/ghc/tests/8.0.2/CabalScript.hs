module Main (main) where

import Distribution.Simple.Program.Run
    ( ProgramInvocation(..), simpleProgramInvocation )
import Distribution.Simple.Program.Script (invocationAsShellScript)
import System.Environment (getArgs)

-- Exercise the installed API used by Setup register/unregister --gen-script.
-- The generated script and its command both run without tools on PATH.
main :: IO ()
main = do
    args <- getArgs
    case args of
        [shell, workingDirectory] -> do
            let command = unlines
                    [ "test \"$1\" = \"quoted ' argument\""
                    , "test \"$2\" = \"$PWD\""
                    , "test \"$3\" = 'literal $(not-a-command)'"
                    , "test \"$TVP_CABAL_SCRIPT_VALUE\" = \"env ' value\""
                    , "IFS= read -r input"
                    , "test \"$input\" = \"input ' value\""
                    , "printf '%s\\n' ghc-cabal-script-ok"
                    ]
                invocation = (simpleProgramInvocation shell
                    [ "-O", "inherit_errexit", "-euo", "pipefail", "-c", command, "cabal-script"
                    , "quoted ' argument", workingDirectory
                    , "literal $(not-a-command)"
                    ]) {
                        progInvokeEnv = [("TVP_CABAL_SCRIPT_VALUE", Just "env ' value")],
                        progInvokeCwd = Just workingDirectory,
                        progInvokeInput = Just "input ' value"
                    }
            writeFile "cabal-generated.sh" (invocationAsShellScript invocation)
        _ -> ioError (userError "expected declared shell and working directory")
