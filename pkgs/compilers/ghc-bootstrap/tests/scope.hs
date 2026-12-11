-- Andrea's first construction stage cannot stat modification times for --make.
-- Qualify that explicit boundary without introducing a separate filesystem SDK.
module Main where
import Directory (getModificationTime)
import System.IO.Error (tryIOError)

main :: IO ()
main = do
    result <- tryIOError (getModificationTime "Main.hs")
    case result of
        Left _ -> putStrLn "reference-directory-construction-scope-ok"
        Right _ -> error "reference Directory scope unexpectedly changed"
