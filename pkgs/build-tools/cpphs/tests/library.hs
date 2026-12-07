-- Consumer for TVP's installed library/source interface.
module Main where

import Language.Preprocessor.Cpphs
import qualified Language.Preprocessor.Unlit as Unlit
import qualified Language.Preprocessor.Cpphs.HashDefine as Hash

check :: Bool -> IO ()
check True = return ()
check False = error "cpphs library smoke failed"

main :: IO ()
main =
  case parseOptions ["-DSWITCH=1", "--noline"] of
    Left err -> error err
    Right opts -> do
      let input = "#define LOCAL 4\n#if SWITCH\nanswer = LOCAL\n#endif\n"
      direct <- runCpphs opts "Api.hs" input
      pass1 <- runCpphsPass1 opts "Api.hs" input
      split <- runCpphsPass2 (boolopts opts) (defines opts) "Api.hs" pass1
      (output, symbols) <- runCpphsReturningSymTab opts "Api.hs" input
      check (direct == split && direct == output)
      check (direct == "\n\nanswer = 4\n\n")
      check (lookup "LOCAL" symbols == Just "4")
      check (lookup "SWITCH" symbols == Just "1")
      check (not (locations (boolopts opts)))
      case Hash.parseHashDefine True ["define", " ", "TVP", " ", "42"] of
        Just definition -> check (Hash.simplifyHashDefines [definition] == [("TVP", "42")])
        Nothing -> error "cpphs HashDefine parser rejected an object macro"
      let macro = Hash.MacroExpansion "TVP" ["x"]
                    [(Hash.Text, "("), (Hash.Arg, "x"), (Hash.Text, ")")] 0
      check (Hash.expandMacro macro ["42"] False == "(42)")
      let pos = newlines 2 (newfile "Api.hs")
      check (filename pos == "Api.hs" && lineno pos == 3)
      let tokens = tokenise False False False True
                     [(pos, "answer' = \"SWITCH\" -- SWITCH")]
      check ([name | Ident _ name <- tokens] == ["answer'"])
      case parseOptions ["--invalid-for-api-smoke"] of
        Left err -> check (err == "--invalid-for-api-smoke")
        Right _ -> error "cpphs accepted invalid API option"
      check (Unlit.unlit "Api.lhs" "Prose.\n\n> value = 4\n"
             == "\n\n  value = 4\n\n")
      unicode <- runCpphs opts "Utf8.hs" "value = \"caf\233\"\n"
      check (unicode == "value = \"caf\233\"\n")
      dates <- runCpphs opts "Date.hs" "__DATE__\n__TIME__\n"
      putStr dates
      putStrLn "cpphs-library-ok"
