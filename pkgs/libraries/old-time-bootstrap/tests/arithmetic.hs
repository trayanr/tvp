module Main where

import System.IO (hPutStrLn, stderr)
import System.Time

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("old-time arithmetic: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  let zero = TimeDiff 0 0 0 0 0 0 0
      delta = TimeDiff 0 0 1 2 3 4 5
      clock = TOD 951782400 7
  check "null difference and every public difference selector remain available"
    (noTimeDiff == zero && tdYear delta == 0 && tdMonth delta == 0
      && tdDay delta == 1 && tdHour delta == 2 && tdMin delta == 3
      && tdSec delta == 4 && tdPicosec delta == 5)
  check "second-only addition preserves the real clock in non-UTC processes"
    (addToClockTime delta clock == TOD 951876184 12
      && addToClockTime noTimeDiff clock == clock
      && addToClockTime noTimeDiff{tdSec = -3} (TOD 10 500) == TOD 7 500)
  check "positive picoseconds carry into seconds"
    (addToClockTime noTimeDiff{tdPicosec = 1} (TOD 10 999999999999) == TOD 11 0)
  check "negative picoseconds borrow into a normalized preceding second"
    (addToClockTime noTimeDiff{tdPicosec = -1} (TOD 1 0) == TOD 0 999999999999)
  let earlier = TOD 10 100
      later = TOD 20 300
      difference = diffClockTimes later earlier
  check "clock differences retain seconds and picoseconds and invert addition"
    (difference == noTimeDiff{tdSec = 10, tdPicosec = 200}
      && addToClockTime difference earlier == later
      && diffClockTimes earlier later == noTimeDiff{tdSec = -10, tdPicosec = -200})
  check "ClockTime comparisons use both unbounded integer fields"
    (TOD 10 1 < TOD 10 2 && TOD 10 999999999999 < TOD 11 0
      && TOD (-1) 0 < TOD 0 0
      && TOD 9007199254740992 0 < TOD 9007199254740993 0)
  let unbounded = TOD 10000000000000000000000000000000000000000 17
  check "zero-month/year arithmetic does not force an unnecessary calendar conversion"
    (addToClockTime noTimeDiff unbounded == unbounded
      && addToClockTime noTimeDiff{tdSec = 1} unbounded
        == TOD 10000000000000000000000000000000000000001 17)
  check "normalization carries seconds through civil units and retains picoseconds"
    (normalizeTimeDiff (TimeDiff 1 2 3 4 120 90 42)
      == TimeDiff 1 2 3 6 1 30 42
      && normalizeTimeDiff noTimeDiff{tdSec = 90061}
        == TimeDiff 0 0 1 1 1 1 0)
  let january = CalendarTime 2000 January 15 12 0 0 123 Saturday 14 "UTC" 0 False
      february = CalendarTime 2001 February 15 12 0 0 123 Thursday 45 "UTC" 0 False
      december = CalendarTime 1999 December 15 12 0 0 123 Wednesday 348 "UTC" 0 False
  check "month and year adjustments keep the authored calendar operation"
    (addToClockTime noTimeDiff{tdMonth = 13} (toClockTime january) == toClockTime february
      && addToClockTime noTimeDiff{tdMonth = -1} (toClockTime january) == toClockTime december)
  let changed = delta{tdYear = 2, tdMonth = 3, tdPicosec = 99}
      custom = january{ctTZName = "test-zone", ctPicosec = 789}
  check "TimeDiff and CalendarTime records preserve Eq/Ord/Read/Show and updates"
    (read (show changed) == changed && changed /= delta && compare delta changed == LT
      && tdDay changed == tdDay delta && tdPicosec changed == 99
      && read (show custom) == custom && custom /= january
      && ctTZName custom == "test-zone" && ctPicosec custom == 789)
  putStrLn "old-time-arithmetic-ok"
