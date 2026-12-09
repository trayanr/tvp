module Main where

import Checks
import qualified Directory as Legacy
import qualified System.Directory as D
import Foreign.C.Error (eNOENT, eNOTDIR, eLOOP, eINVAL)
import System.Time (ClockTime(..))

exact :: FilePath -> Integer -> IO ()
exact path seconds = do
  actual <- D.getModificationTime path
  legacy <- Legacy.getModificationTime path
  check ("actual signed timestamp and legacy type identity: " ++ path)
    (actual == TOD seconds 0 && legacy == actual)

main :: IO ()
main = do
  exact "fixtures/minus-one" (-1)
  exact "fixtures/hard-minus-one" (-1)
  exact "fixtures/epoch" 0
  exact "fixtures/future" 2147483648
  exact "fixtures/link-future" 2147483648
  exact "fixtures/timed-directory" 2147483648
  exact "fixtures/sp ace'λ" 1234567890
  exact "fixtures/backslash\\" 1234567890
  rejectedErrno "missing timestamp retains errno/path/location" eNOENT
    "getModificationTime" "fixtures/absent"
    (D.getModificationTime "fixtures/absent")
  rejectedErrno "dangling symlink timestamp follows stat" eNOENT
    "getModificationTime" "fixtures/dangling"
    (D.getModificationTime "fixtures/dangling")
  rejectedErrno "regular file trailing slash retains native ENOTDIR" eNOTDIR
    "getModificationTime" "fixtures/regular/"
    (D.getModificationTime "fixtures/regular/")
  rejectedErrno "symlink loop retains actual ELOOP" eLOOP
    "getModificationTime" "fixtures/loop"
    (D.getModificationTime "fixtures/loop")
  rejectedErrno "embedded NUL cannot truncate to an existing path" eINVAL
    "getModificationTime" "fixtures/regular\0suffix"
    (D.getModificationTime "fixtures/regular\0suffix")
  putStrLn "ghc-directory-timestamps-ok"
