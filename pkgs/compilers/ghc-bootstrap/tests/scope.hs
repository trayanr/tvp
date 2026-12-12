-- Andrea's first construction stage cannot stat modification times for --make.
-- Qualify that explicit boundary without introducing a separate filesystem SDK.
module Main where
import Directory (getModificationTime)
import System.IO.Error (tryIOError)
import IO (hIsEOF, hSeek, hFileSize)
import System.IO (hIsEOF, hSeek, hFileSize, openFile, hClose, hGetChar, IOMode(ReadMode), SeekMode(AbsoluteSeek))

main :: IO ()
main = do
    writeFile "host-io" "42"
    handle <- openFile "host-io" ReadMode
    size <- hFileSize handle
    before <- hIsEOF handle
    hSeek handle AbsoluteSeek 1
    value <- hGetChar handle
    after <- hIsEOF handle
    hClose handle
    if size == 2 && not before && value == '2' && after then return ()
      else error "shared IO/System.IO EOF, seek and file-size provider failed"
    result <- tryIOError (getModificationTime "Main.hs")
    case result of
        Left _ -> putStrLn "reference-directory-construction-scope-ok"
        Right _ -> error "reference Directory scope unexpectedly changed"
