module Main where

import GHC.ExecutionStack (getStackTrace)
import System.Environment (getArgs)

main = do
  [expected] <- getArgs
  frames <- getStackTrace
  case (expected, frames) of
    ("without-libdw", Nothing) -> putStrLn "ghc-stacktrace-ok"
    ("with-libdw", Just (_:_)) -> putStrLn "ghc-stacktrace-ok"
    _ -> error "installed GHC.ExecutionStack disagrees with libdw feature"
