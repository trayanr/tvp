module Main where

import Control.Exception (SomeException, evaluate, try)
import Data.Ix (index, inRange, range, rangeSize)
import System.Environment (getArgs)
import System.IO (hPutStrLn, stderr)
import System.IO.Error (tryIOError)
import System.Time

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("old-time calendar: " ++ name)
  if ok then return () else error name

rejectCalendar :: String -> IO a -> IO ()
rejectCalendar name action = do
  result <- tryIOError action
  check name (case result of Left _ -> True; Right _ -> False)

rejectClock :: String -> ClockTime -> IO ()
rejectClock name value = do
  result <- try (evaluate value) :: IO (Either SomeException ClockTime)
  check name (case result of Left _ -> True; Right _ -> False)

main :: IO ()
main = do
  arguments <- getArgs
  offset <- case arguments of
    [value] -> return (read value :: Int)
    _ -> error "expected the process's POSIX TZ offset in seconds"
  let psec = 123456789012
      epoch = CalendarTime 1970 January 1 0 0 0 psec Thursday 0 "UTC" 0 False
      before = CalendarTime 1969 December 31 23 59 59 psec Wednesday 364 "UTC" 0 False
      leap = CalendarTime 2000 February 29 0 0 0 psec Tuesday 59 "UTC" 0 False
      future = CalendarTime 2038 January 19 3 14 8 psec Tuesday 18 "UTC" 0 False
      samples = [(0, epoch), (-1, before), (951782400, leap), (2147483648, future)]
  -- Exercise mktime before any other calendar operation initializes the zone.
  check "first calendar conversion preserves valid minus-one seconds"
    (toClockTime before == TOD (-1) psec)
  mapM_ (\(seconds, expected) -> do
    let clock = TOD seconds psec
    check ("UTC fields and picoseconds for epoch seconds " ++ show seconds)
      (toUTCTime clock == expected)
    check ("UTC calendar roundtrip for epoch seconds " ++ show seconds)
      (toClockTime expected == clock)
    local <- toCalendarTime clock
    check ("native local offset and roundtrip for epoch seconds " ++ show seconds)
      (ctTZ local == offset && not (ctIsDST local)
        && ctPicosec local == psec && toClockTime local == clock)
    check ("ClockTime Show uses the actual local calendar for " ++ show seconds)
      (show clock == calendarTimeToString local)) samples
  localEpoch <- toCalendarTime (TOD 0 0)
  let localHour = if offset < 0 then 24 + offset `div` 3600 else offset `div` 3600
      localDate = if offset < 0 then (1969, December, 31) else (1970, January, 1)
  check "POSIX TZ affects local civil time without moving the clock"
    ((ctYear localEpoch, ctMonth localEpoch, ctDay localEpoch) == localDate
      && ctHour localEpoch == localHour
      && ctMin localEpoch == 0 && ctSec localEpoch == 0)
  let wide = TOD 9007199254740993 987654321012
      wideCalendar = toUTCTime wide
  check "time_t seconds above Double precision roundtrip exactly"
    (ctYear wideCalendar > 100000000 && ctTZ wideCalendar == 0
      && ctPicosec wideCalendar == 987654321012
      && toClockTime wideCalendar == wide)
  rejectCalendar "positive Integer outside signed native time_t is an IO error"
    (evaluate (toUTCTime (TOD 9223372036854775808 0)))
  rejectCalendar "negative Integer outside signed native time_t is an IO error"
    (toCalendarTime (TOD (-9223372036854775809) 0))
  rejectCalendar "native calendar overflow is rejected before reading struct tm"
    (toCalendarTime (TOD 9223372036854775807 0))
  rejectCalendar "calendar year above the actual native C-int field is an IO error"
    (evaluate (toClockTime epoch{ctYear = 2147485548}))
  rejectCalendar "calendar year below the actual native C-int field is an IO error"
    (evaluate (toClockTime epoch{ctYear = -2147481749}))
  rejectClock "negative calendar picoseconds are rejected"
    (toClockTime epoch{ctPicosec = -1})
  rejectClock "calendar picoseconds at one second are rejected"
    (toClockTime epoch{ctPicosec = 1000000000000})
  rejectClock "timezone above the supported positive bound is rejected"
    (toClockTime epoch{ctTZ = 50401})
  rejectClock "timezone below the supported negative bound is rejected"
    (toClockTime epoch{ctTZ = -43201})
  check "Month and Day expose their complete Enum, Bounded, Ix and Read/Show APIs"
    ((minBound :: Month) == January && (maxBound :: Month) == December
      && range (January, December) == [January .. December]
      && index (January, December) September == 8
      && not (inRange (June, December) May)
      && (minBound :: Day) == Sunday && (maxBound :: Day) == Saturday
      && rangeSize (Sunday, Saturday) == 7
      && map (read . show) [Sunday .. Saturday] == [Sunday .. Saturday])
  putStrLn "old-time-calendar-ok"
