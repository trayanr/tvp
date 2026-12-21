module Main where

import Control.Exception (bracket)
import Control.Monad (unless)
import System.Environment (getArgs)
import System.Process (callProcess, readProcess)
import System.Semaphore
  ( clientSemaphoreName
  , destroyServerSemaphore
  , freshSemaphore
  , getSemaphoreValue
  , semaphoreIdentifier
  , serverClientSemaphore
  , withSemaphoreToken
  )

main :: IO ()
main = do
  [ghc] <- getArgs
  writeFile "A.hs" "module A (a) where\na :: Int\na = 15\n"
  writeFile "B.hs" "module B (b) where\nb :: Int\nb = 27\n"
  writeFile "Main.hs" $ unlines
    [ "module Main where"
    , "import A (a)"
    , "import B (b)"
    , "main :: IO ()"
    , "main = print (a + b)"
    ]
  bracket createServer destroyServerSemaphore $ \server -> do
    let semaphore = serverClientSemaphore server
        identifier = semaphoreIdentifier (clientSemaphoreName semaphore)
    -- Reserve the child compiler's implicit token. It can borrow the other
    -- token to compile the independent modules in parallel.
    withSemaphoreToken semaphore $ \_ ->
      callProcess ghc
        [ "-v0", "--make", "-Werror=semaphore-open-failure"
        , "-jsem", identifier, "Main.hs", "-o", "client"
        ]
    available <- getSemaphoreValue server
    unless (available == 2) $
      fail ("Expected both jobserver tokens back, got " ++ show available)
  answer <- readProcess "./client" [] ""
  unless (answer == "42\n") $ fail ("Unexpected compiler output: " ++ show answer)
  putStrLn "ghc-jobserver-ok"
  where
    createServer = freshSemaphore "tvp-ghc" 2 >>= either (fail . show) pure
