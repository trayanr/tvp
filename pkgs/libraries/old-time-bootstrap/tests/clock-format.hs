module Main where

import System.IO (hPutStrLn, stderr)
import System.Locale
import System.Time

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("old-time clock-format: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  let calendar = CalendarTime 2000 February 29 13 5 7 123456789012 Tuesday 59 "UTC" 0 False
      locale = defaultTimeLocale
  check "default calendar formatting consumes every civil date and time field"
    (formatCalendarTime locale "%A|%a|%B|%b|%h|%Y|%y|%C|%m|%d|%e|%H|%I|%M|%S|%p|%j|%w|%u|%Z" calendar
      == "Tuesday|Tue|February|Feb|Feb|2000|00|20|02|29|29|13|01|05|07|PM|060|2|2|UTC")
  check "calendar, date, time and week templates remain supported"
    (calendarTimeToString calendar == "Tue Feb 29 13:05:07 UTC 2000"
      && formatCalendarTime locale "%c|%x|%X|%r|%R|%T|%U|%W|%V" calendar
        == "Tue Feb 29 13:05:07 UTC 2000|02/29/00|13:05:07|01:05:07 PM|13:05|13:05:07|09|09|09")
  check "ordinal-day and epoch-seconds formats use their actual public meaning"
    (formatCalendarTime locale "%j|%s" (toUTCTime (TOD 0 0)) == "001|0"
      && formatCalendarTime locale "%j|%s" (toUTCTime (TOD (-1) 0)) == "365|-1"
      && formatCalendarTime locale "%s" calendar == "951829507")
  check "ISO and RFC locale helpers compose with the real calendar formatter"
    (formatCalendarTime locale (iso8601DateFormat (Just "%H:%M:%S")) calendar
        == "2000-02-29T13:05:07"
      && formatCalendarTime locale rfc822DateFormat calendar
        == "Tue, 29 Feb 2000 13:05:07 UTC"
      && formatCalendarTime locale "100%% %Q%n%t" calendar == "100% Q\n\t")
  -- A complete explicit locale fixture, independent of OS locale data.
  let custom = locale
        { wDays = replicate 7 ("test-day", "td")
        , months = replicate 12 ("test-month", "tm")
        , amPm = ("test-before", "test-after")
        , dateTimeFmt = "%Y@%m@%d/%H.%M"
        , dateFmt = "%d.%m.%Y"
        , timeFmt = "%H.%M.%S"
        , time12Fmt = "%I.%M %p"
        , intervals = [("year-unit", "year-units"), ("month-unit", "month-units"), ("day-unit", "day-units"),
                       ("hour-unit", "hour-units"), ("minute-unit", "minute-units"), ("second-unit", "second-units"),
                       ("microsecond-unit", "microsecond-units")]
        }
  check "explicit locale tables and recursive formatting templates are used"
    (formatCalendarTime custom "%A %a %B %b %p|%c|%x|%X|%r" calendar
      == "test-day td test-month tm test-after|2000@02@29/13.05|29.02.2000|13.05.07|01.05 test-after")
  -- U+03BB checks Unicode preservation without requiring an installed locale.
  let unicode = custom {wDays = replicate 7 ("\955-day", "\955")}
  check "explicit Unicode locale values survive formatting"
    (formatCalendarTime unicode "%A|%a" calendar == "\955-day|\955")
  let difference = TimeDiff 1 2 3 4 5 6 789
  check "duration formatting uses every actual locale interval and singular/plural choice"
    (timeDiffToString difference == "1 year, 2 months, 3 days, 4 hours, 5 mins, 6 secs"
      && formatTimeDiff custom "%c" difference
        == "1 year-unit, 2 month-units, 3 day-units, 4 hour-units, 5 minute-units, 6 second-units"
      && timeDiffToString noTimeDiff == ""
      && timeDiffToString noTimeDiff{tdYear = -1} == "-1 year"
      && formatTimeDiff locale "%Y|%d|%H:%M:%S|%R|%T|%p" difference
        == "1|03|04:05:06|04:05|04:05:06|AM")
  TOD seconds picoseconds <- getClockTime
  check "clock picoseconds retain a normalized subsecond value"
    (picoseconds >= 0 && picoseconds < 1000000000000)
  -- The installed shell check brackets this real clock read with independent
  -- Coreutils date observations rather than assuming a fixed build time.
  putStrLn (show seconds ++ " " ++ show picoseconds)
