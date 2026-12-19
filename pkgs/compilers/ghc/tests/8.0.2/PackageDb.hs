module Main where

import qualified Data.Binary as Binary
import qualified Data.ByteString.Char8 as Bytes
import Data.Version (Version(..))
import GHC.PackageDb

newtype Field = Field Bytes.ByteString deriving (Eq, Show)

instance BinaryStringRep Field where
  fromStringRep = Field
  toStringRep (Field bytes) = bytes

type Package = InstalledPackageInfo Field Field Field Field

main = do
  let answer = [20, 22] :: [Integer]
      field = Field . Bytes.pack
      package = (emptyInstalledPackageInfo :: Package) {
        unitId = field "native-unit",
        sourcePackageId = field "native-8.0.2",
        packageName = field "native",
        packageVersion = Version [8, 0, 2] [],
        exposedModules = [ExposedModule (field "Native") Nothing],
        exposed = True
      }
  -- GHC8 replaces bin-package-db with two views in ghc-boot: the typed
  -- compiler package record and ghc-pkg's independently serialized payload.
  writePackageDb "package.db" [package] answer
  packages <- readPackageDbForGhc "package.db" :: IO [Package]
  payload <- readPackageDbForGhcPkg "package.db" :: IO [Integer]
  if packages == [package] && payload == answer
      && Binary.decode (Binary.encode answer) == answer
    then putStrLn "ghc-package-db-ok"
    else error "installed ghc-boot/binary package database views"
