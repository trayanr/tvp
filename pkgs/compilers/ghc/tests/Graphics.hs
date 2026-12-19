module Main where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Graphics.HGL.Draw.Region as HGL
import qualified Graphics.X11.Xlib as X

main = do
  unless (X.keysymToString (X.stringToKeysym "Return") == "Return") (error "X11 key symbols")
  empty <- X.createRegion
  isEmpty <- X.emptyRegion empty
  unless isEmpty (error "X11 empty region")
  region <- X.polygonRegion [X.Point 0 0, X.Point 0 10, X.Point 10 10, X.Point 10 0] X.evenOddRule
  inside <- X.pointInRegion region (X.Point 5 5)
  outside <- X.pointInRegion region (X.Point 20 20)
  unless (inside && not outside) (error "X11 client-side region")
  evaluate (HGL.intersectRegion (HGL.rectangleRegion (0, 0) (10, 10)) (HGL.ellipseRegion (0, 0) (10, 10)))
  putStrLn "ghc-graphics-ok"
