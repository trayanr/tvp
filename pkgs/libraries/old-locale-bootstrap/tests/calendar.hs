module Main where

import System.IO (hPutStrLn, stderr)
import System.Locale

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("old-locale calendar: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  let locale = defaultTimeLocale
  check "complete Sunday-first weekday names and abbreviations"
    (wDays locale ==
      [("Sunday", "Sun"), ("Monday", "Mon"), ("Tuesday", "Tue"),
       ("Wednesday", "Wed"), ("Thursday", "Thu"), ("Friday", "Fri"),
       ("Saturday", "Sat")])
  check "complete January-first month names and abbreviations"
    (months locale ==
      [("January", "Jan"), ("February", "Feb"), ("March", "Mar"),
       ("April", "Apr"), ("May", "May"), ("June", "Jun"),
       ("July", "Jul"), ("August", "Aug"), ("September", "Sep"),
       ("October", "Oct"), ("November", "Nov"), ("December", "Dec")])
  check "duration units retain singular and plural locale entries"
    (intervals locale ==
      [("year", "years"), ("month", "months"), ("day", "days"),
       ("hour", "hours"), ("min", "mins"), ("sec", "secs"),
       ("usec", "usecs")])
  check "default meridiem symbols remain available"
    (amPm locale == ("AM", "PM"))
  putStrLn "old-locale-calendar-ok"
