module Main where

import qualified GHC.Foreign as Encoding
import GHC.IO.Encoding (utf8)
import System.Console.Haskeline (defaultSettings, getInputLine, runInputT)
import System.Console.Terminfo (getCapability, setupTerm, tiGetNum)

main = do
  terminal <- setupTerm "dumb"
  if getCapability terminal (tiGetNum "cols") /= Just 80
    then error "declared ncurses dumb terminfo entry"
    else return ()
  let value = "native-\x03bb"
  roundTrip <- Encoding.withCStringLen utf8 value (Encoding.peekCStringLen utf8)
  if roundTrip /= value
    then error "installed base UTF8 encoding round trip"
    else return ()
  line <- runInputT defaultSettings (getInputLine "")
  if line == Just "native-42" then putStrLn "ghc-helpers-ok"
    else error "installed Haskeline nonterminal input"
