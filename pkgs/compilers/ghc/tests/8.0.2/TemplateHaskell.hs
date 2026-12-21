module Main where

import Language.Haskell.TH (integerL, litE, runIO)
import System.Posix.Process (getProcessID)
import TemplateHaskellProvider (makeHomeAnswer)

$(makeHomeAnswer)

answer :: Integer
-- Loading Unix during annotation/TH evaluation must use its actual native
-- providers, including when shm_open/dlopen live in the declared libc.
answer = $(do process <- runIO getProcessID
              if process > 0 then litE (integerL 42)
                else fail "Unix getProcessID during Template Haskell")

main = if answer == homeAnswer then print answer
         else error "Template Haskell native home provider"
