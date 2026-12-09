module Main where

import Checks
import qualified Directory as Legacy
import qualified System.Directory as D
import Foreign.C.Error (eNOENT)

fields :: D.Permissions -> [Bool]
fields p = [D.readable p, D.writable p, D.executable p, D.searchable p]

main :: IO ()
main = do
  expectedFile <- readFile "fixtures/expected-permissions-file"
  expectedDirectory <- readFile "fixtures/expected-permissions-directory"
  file <- D.getPermissions "fixtures/permissions-file"
  directory <- Legacy.getPermissions "fixtures/permissions-directory"
  check "permissions match independent access facts and directory classification"
    (fields file == read expectedFile && fields directory == read expectedDirectory)
  let restored = read (show file) :: Legacy.Permissions
  check "Permissions constructor/selectors and Eq/Ord/Read/Show retain identity"
    (file == restored && compare file restored == EQ
      && fields (Legacy.Permissions True False True False) == [True,False,True,False])
  D.setPermissions "fixtures/permissions-file" (Legacy.Permissions True False True False)
  D.setPermissions "fixtures/permissions-directory" (D.Permissions True False False True)
  changed <- D.getPermissions "fixtures/permissions-file"
  changedDirectory <- D.getPermissions "fixtures/permissions-directory"
  check "setPermissions changes file execute and directory search semantics"
    (D.readable changed && D.executable changed && not (D.searchable changed)
      && D.readable changedDirectory && not (D.executable changedDirectory)
      && D.searchable changedDirectory)
  rejectedErrno "getPermissions missing path retains typed metadata" eNOENT
    "getPermissions" "fixtures/absent" (D.getPermissions "fixtures/absent")
  rejectedErrno "setPermissions checks stat before reading mode or chmod" eNOENT
    "setPermissions" "fixtures/absent"
    (D.setPermissions "fixtures/absent" (D.Permissions True True False False))
  putStrLn "ghc-directory-permissions-ok"
