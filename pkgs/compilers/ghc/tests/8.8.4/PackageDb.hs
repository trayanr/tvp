{-# LANGUAGE GADTs #-}
{-# LANGUAGE MultiParamTypeClasses #-}
module Main where

import qualified Data.Binary as Binary
import qualified Data.ByteString.Char8 as Bytes
import Data.Version (Version(..))
import GHC.PackageDb

newtype Field = Field Bytes.ByteString deriving (Eq, Show)
newtype Unit = Unit (DbUnitId Field Field Unit Field Module) deriving (Eq, Show)
newtype Module = Module (DbModule Field Field Unit Field Module) deriving (Eq, Show)

instance BinaryStringRep Field where
  fromStringRep = Field
  toStringRep (Field bytes) = bytes

instance DbUnitIdModuleRep Field Field Unit Field Module where
  fromDbModule = Module
  toDbModule (Module value) = value
  fromDbUnitId = Unit
  toDbUnitId (Unit value) = value

type Package = InstalledPackageInfo Field Field Field Field Unit Field Module

main = do
  let answer = [20, 22] :: [Integer]
      field = Field . Bytes.pack
      installed = Unit (DbInstalledUnitId (field "dependency-unit"))
      reexported = Module (DbModule installed (field "Dependency"))
      instantiated = Unit (DbUnitId (field "native-component") [(field "Hole", reexported)])
      package = (emptyInstalledPackageInfo :: Package) {
        unitId = field "native-unit",
        componentId = field "native-component",
        instantiatedWith = [(field "Hole", Module (DbModule instantiated (field "Filled")))],
        sourcePackageId = field "native-8.8.4",
        packageName = field "native",
        packageVersion = Version [8, 8, 4] [],
        libraryDirs = ["native-static"],
        libraryDynDirs = ["native-dynamic"],
        exposedModules = [(field "Native", Nothing), (field "Reexported", Just reexported)],
        exposed = True
      }
  -- 8.8's database represents component/unit IDs and instantiated/reexported
  -- modules explicitly, with a separate read mode for ghc-pkg's payload.
  writePackageDb "package.db" [package] answer
  packages <- readPackageDbForGhc "package.db" :: IO [Package]
  (payload, mode) <- readPackageDbForGhcPkg "package.db" DbOpenReadOnly
  case mode of
    DbOpenReadOnly
      | packages == [package] && payload == answer
          && Binary.decode (Binary.encode answer) == answer ->
              putStrLn "ghc-package-db-ok"
    _ -> error "installed ghc-boot/binary package database views"
