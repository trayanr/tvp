module Main where

import Data.List (isInfixOf)
import System.IO (hPutStrLn, stderr)
import System.Locale

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("old-locale records: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  -- Explicit caller-owned test data; no process or system locale is consulted.
  let locale = TimeLocale
        [("test-day", "td")]
        [("test-month", "tm")]
        [("test-unit", "test-units")]
        ("test-before", "test-after")
        "%Y-%m-%d %H:%M:%S"
        "%Y-%m-%d"
        "%H:%M"
        "%I:%M %p"
      equivalent = TimeLocale
        { wDays = [("test-day", "td")]
        , months = [("test-month", "tm")]
        , intervals = [("test-unit", "test-units")]
        , amPm = ("test-before", "test-after")
        , dateTimeFmt = "%Y-%m-%d %H:%M:%S"
        , dateFmt = "%Y-%m-%d"
        , timeFmt = "%H:%M"
        , time12Fmt = "%I:%M %p"
        }
      changed = locale {dateFmt = "%d.%m.%Y", amPm = ("updated-before", "updated-after")}
      restored = changed {dateFmt = dateFmt locale, amPm = amPm locale}
  check "positional and record constructors expose the same complete locale"
    (locale == equivalent && compare locale equivalent == EQ)
  check "caller-provided names and all eight selectors preserve their values"
    (wDays locale == [("test-day", "td")]
      && months locale == [("test-month", "tm")]
      && intervals locale == [("test-unit", "test-units")]
      && amPm locale == ("test-before", "test-after")
      && dateTimeFmt locale == "%Y-%m-%d %H:%M:%S"
      && dateFmt locale == "%Y-%m-%d"
      && timeFmt locale == "%H:%M"
      && time12Fmt locale == "%I:%M %p")
  check "record updates change selected conventions and retain other fields"
    (changed /= locale
      && dateFmt changed == "%d.%m.%Y"
      && amPm changed == ("updated-before", "updated-after")
      && wDays changed == wDays locale
      && months changed == months locale
      && intervals changed == intervals locale
      && dateTimeFmt changed == dateTimeFmt locale
      && timeFmt changed == timeFmt locale
      && time12Fmt changed == time12Fmt locale
      && restored == locale)
  check "derived ordering is available to consumers of locale records"
    (compare (locale {wDays = []}) locale == LT
      && compare locale (locale {wDays = []}) == GT)
  let rendered = show locale
  check "derived Show includes the record and caller-provided field values"
    ("TimeLocale" `isInfixOf` rendered
      && "wDays" `isInfixOf` rendered
      && "time12Fmt" `isInfixOf` rendered
      && show (wDays locale) `isInfixOf` rendered
      && show (time12Fmt locale) `isInfixOf` rendered)
  putStrLn "old-locale-records-ok"
