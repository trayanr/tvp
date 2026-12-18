{-# LANGUAGE TemplateHaskell #-}
module TemplateHaskellProvider (makeHomeAnswer) where

import Language.Haskell.TH (Dec, Q)

-- A separate module makes --make load a native home object for this splice.
makeHomeAnswer :: Q [Dec]
makeHomeAnswer = [d| homeAnswer = 42 :: Integer |]
