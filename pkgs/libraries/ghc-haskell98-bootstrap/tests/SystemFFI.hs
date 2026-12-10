module Main where

import CPUTime
import CString
import CTypes
import Directory
import qualified IO as Legacy
import Locale
import MarshalAlloc
import MarshalArray
import StablePtr
import Storable
import qualified System
import Time

check :: String -> Bool -> IO ()
check name ok = if ok then return () else fail name

main :: IO ()
main = do
  args <- System.getArgs
  setting <- System.getEnv "TVP_H98_FIXTURE"
  check "explicit arguments and environment" (args == ["compat-98"] && setting == "controlled")
  createDirectory "h98-fixture"
  result <- Legacy.try (Legacy.bracket
    (Legacy.openFile "h98-fixture/data" Legacy.WriteMode)
    (\h -> Legacy.hClose h >> writeFile "h98-fixture/closed" "closed")
    (\h -> Legacy.hPutStr h "compatibility" >> ioError (userError "fixture") :: IO ()))
  check "IO error propagation" (case result of Left e -> Legacy.isUserError e; Right _ -> False)
  contents <- readFile "h98-fixture/data"
  cleanup <- readFile "h98-fixture/closed"
  check "IO bracket cleanup" (contents == "compatibility" && cleanup == "closed")
  removeFile "h98-fixture/data"
  removeFile "h98-fixture/closed"
  removeDirectory "h98-fixture"
  alloca (\p -> poke p (123 :: CInt) >> peek p >>= check "C types and Storable" . (== 123))
  withCString "haskell98" (\p -> peekCString p >>= check "CString" . (== "haskell98"))
  withArray [2, 3, 5 :: CInt] (\p -> peekArray 3 p >>= check "MarshalArray" . (== [2, 3, 5]))
  stable <- newStablePtr (37 :: Int)
  value <- deRefStablePtr stable
  freeStablePtr stable
  check "StablePtr" (value == 37)
  cpu <- getCPUTime
  check "CPUTime" (cpu >= 0 && cpuTimePrecision > 0)
  let locale = defaultTimeLocale { wDays = replicate 7 ("weekday", "wd")
                                 , months = replicate 12 ("month", "mo") }
      calendar = CalendarTime 2000 January 2 3 4 5 0 Sunday 1 "UTC" 0 False
      utc = toUTCTime (toClockTime calendar)
  check "caller-owned Locale" (formatCalendarTime locale "%A/%B/%Y" calendar == "weekday/month/2000")
  check "Time round trip" (ctYear utc == 2000 && ctMonth utc == January && ctDay utc == 2
                           && ctHour utc == 3 && ctMin utc == 4 && ctSec utc == 5 && ctTZ utc == 0)
  putStrLn "ghc-haskell98-system-ffi-ok"
