module Main where

import Checks
import Control.Exception (bracket)
import Data.List (sort)
import qualified Directory as Legacy
import qualified System.Directory as D
import Foreign.C.Error (eISDIR)
import qualified System.IO.Error as IO
import qualified System.Process as Process

main :: IO ()
main = do
  captured <- Process.readProcess "cat" [] "ghc-directory-process-input\n"
  check "MicroHs readProcess composes with the complete classic Directory provider"
    (captured == "ghc-directory-process-input\n")
  regular <- D.doesFileExist "fixtures/regular"
  unreadable <- D.doesFileExist "fixtures/unreadable"
  fifo <- D.doesFileExist "fixtures/named-pipe"
  directory <- D.doesDirectoryExist "fixtures/directory"
  directoryAsFile <- D.doesFileExist "fixtures/directory"
  linkDirectory <- D.doesDirectoryExist "fixtures/link-directory"
  danglingFile <- D.doesFileExist "fixtures/dangling"
  danglingDirectory <- D.doesDirectoryExist "fixtures/dangling"
  absent <- D.doesFileExist "fixtures/absent"
  check "existence uses stat without opening FIFO or requiring file readability"
    (regular && unreadable && fifo && directory && not directoryAsFile
      && linkDirectory && not danglingFile && not danglingDirectory && not absent)
  allEntries <- D.getDirectoryContents "fixtures"
  check "directory traversal retains hidden, UTF-8 and native backslash names"
    (all (\name -> elem name allEntries) [".", "..", ".hidden", "sp ace'λ", "backslash\\", "named-pipe"])
  D.createDirectory "fixtures/created-directory"
  entries <- Legacy.getDirectoryContents "fixtures/created-directory"
  check "complete directory contents retain dot entries" (sort entries == [".",".."])
  D.renameDirectory "fixtures/created-directory" "fixtures/renamed-directory"
  old <- D.doesDirectoryExist "fixtures/created-directory"
  new <- D.doesDirectoryExist "fixtures/renamed-directory"
  check "directory rename changes the actual path" (not old && new)
  D.removeDirectory "fixtures/renamed-directory"
  D.renameFile "fixtures/rename-source" "fixtures/rename-target"
  contents <- readFile "fixtures/rename-target"
  check "file rename preserves content" (contents == "payload\n")
  D.removeFile "fixtures/rename-target"
  rejectedErrno "removeFile cannot remove an empty directory" eISDIR
    "removeFile" "fixtures/directory" (D.removeFile "fixtures/directory")
  D.renameFile "fixtures/link-directory" "fixtures/link-directory-renamed"
  target <- D.doesDirectoryExist "fixtures/directory"
  moved <- D.doesDirectoryExist "fixtures/link-directory-renamed"
  check "renameFile uses lstat and moves the symlink, retaining its target"
    (target && moved)
  rejectedType "renameFile rejects a directory" IO.InappropriateType
    "renameFile" "fixtures/directory"
    (D.renameFile "fixtures/directory" "fixtures/not-created")
  rejectedType "renameDirectory rejects a regular file" IO.InappropriateType
    "renameDirectory" "fixtures/regular"
    (D.renameDirectory "fixtures/regular" "fixtures/not-created-directory")
  bracket D.getCurrentDirectory D.setCurrentDirectory $ \origin -> do
    D.setCurrentDirectory "fixtures/directory"
    actual <- Legacy.getCurrentDirectory
    check "get/setCurrentDirectory observe the actual native directory"
      (actual == origin ++ "/fixtures/directory")
  restored <- D.doesFileExist "fixtures/regular"
  check "current-directory bracket restores context" restored
  putStrLn "ghc-directory-paths-ok"
