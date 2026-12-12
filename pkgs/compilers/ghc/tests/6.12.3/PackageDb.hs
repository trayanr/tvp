module Main where

import qualified Data.Binary as Binary
import Distribution.InstalledPackageInfo (InstalledPackageInfo_, emptyInstalledPackageInfo)
import Distribution.InstalledPackageInfo.Binary (readBinPackageDB, writeBinPackageDB)

main = do
  let answer = [20, 22] :: [Integer]
  -- The installed database serializer takes module names as Strings;
  -- Cabal's ModuleName wrapper has no Binary instance in this source era.
  writeBinPackageDB "package.db" ([emptyInstalledPackageInfo] :: [InstalledPackageInfo_ String])
  packages <- readBinPackageDB "package.db" :: IO [InstalledPackageInfo_ String]
  if Binary.decode (Binary.encode answer) == answer && length packages == 1
    then putStrLn "ghc-package-db-ok"
    else error "installed ghc-binary/bin-package-db interfaces"
