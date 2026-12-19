module Main where

import qualified Codec.Binary.UTF8.String as UTF8
import System.Console.Haskeline (defaultSettings, getInputLine, runInputT)
import System.Console.Terminfo (getCapability, setupTerm, tiGetNum)

main = do
  terminal <- setupTerm "dumb"
  if getCapability terminal (tiGetNum "cols") /= Just 80
    then error "declared ncurses dumb terminfo entry"
    else return ()
  let value = "native-\x03bb"
  if UTF8.decode (UTF8.encode value) /= value
    then error "installed UTF8-string round trip"
    else return ()
  line <- runInputT defaultSettings (getInputLine "")
  if line == Just "native-42" then putStrLn "ghc-helpers-ok"
    else error "installed Haskeline nonterminal input"
