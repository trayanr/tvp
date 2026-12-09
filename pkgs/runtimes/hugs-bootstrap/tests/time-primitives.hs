module Main where

import Hugs.Time (getClockTimePrim, toCalTimePrim, toClockTimePrim)
import qualified Hugs.Prelude as Hugs
import qualified System.IO.Error as IO
import System.IO (hPutStrLn, stderr)

check :: String -> Bool -> IO ()
check label ok = do
  hPutStrLn stderr ("hugs time primitive: " ++ label)
  if ok then return () else do
    hPutStrLn stderr ("hugs time primitive: FAILED " ++ label)
    error label

reported :: Show a => String -> IO a -> IO a
reported label action = do
  hPutStrLn stderr ("hugs time primitive: begin " ++ label)
  result <- IO.try action
  case result of
    Left e -> do
      hPutStrLn stderr ("hugs time primitive: " ++ label ++ " raised " ++ show e)
      ioError e
    Right value -> do
      hPutStrLn stderr ("hugs time primitive: " ++ label ++ " returned " ++ show value)
      return value

rejected :: String -> String -> IO Int -> IO ()
rejected label operation action = do
  result <- IO.try action
  check label (case result of
    Left e -> IO.isIllegalOperation e && Hugs.ioe_location e == operation
      && IO.ioeGetHandle e == Nothing && IO.ioeGetFileName e == Nothing
    Right _ -> False)

main :: IO ()
main = do
  check "interpreter keeps the declared signed Int32 primitive ABI"
    (toInteger (minBound :: Int) == -2147483648
      && toInteger (maxBound :: Int) == 2147483647)
  (seconds, micros) <- reported "current clock" getClockTimePrim
  check "actual current clock has representable seconds and microseconds"
    (seconds > 0 && micros >= 0 && micros < 1000000)
  minusOne <- reported "first mktime at valid minus-one seconds"
    (toClockTimePrim 69 11 31 23 59 59 0)
  check "valid mktime minus-one seconds is not an error" (minusOne == -1)
  utc <- toCalTimePrim 1 (-1)
  local <- toCalTimePrim 0 (-1)
  let valid (sec, minute, hour, day, month, year, weekDay, yearDay, dst, zone, offset) =
        sec == 59 && minute == 59 && hour == 23 && day == 31
          && month == 11 && year == 69 && weekDay == 3 && yearDay == 364
          && dst == 0 && not (null zone) && offset == 0
  check "actual UTC and controlled-local calendar fields preserve signed epoch"
    (valid utc && valid local)
  upper <- toClockTimePrim 138 0 19 3 14 7 0
  lower <- toClockTimePrim 1 11 13 20 45 52 0
  check "both native calendar endpoints survive exact conversion"
    (upper == (maxBound :: Int) && lower == (minBound :: Int))
  upperInside <- toClockTimePrim 138 0 19 3 14 7 1
  lowerInside <- toClockTimePrim 1 11 13 20 45 52 (-1)
  check "timezone adjustment is applied before the final Int bound check"
    (upperInside == maxBound - 1 && lowerInside == minBound + 1)
  rejected "2040 is rejected instead of wrapping native time_t" "Time.toClockTime"
    (toClockTimePrim 140 0 1 0 0 0 0)
  rejected "upper endpoint plus one second is rejected" "Time.toClockTime"
    (toClockTimePrim 138 0 19 3 14 8 0)
  rejected "lower endpoint minus one second is rejected" "Time.toClockTime"
    (toClockTimePrim 1 11 13 20 45 51 0)
  rejected "upper endpoint timezone overflow retains typed metadata" "Time.toClockTime"
    (toClockTimePrim 138 0 19 3 14 7 (-1))
  rejected "lower endpoint timezone overflow retains typed metadata" "Time.toClockTime"
    (toClockTimePrim 1 11 13 20 45 52 1)
  rejected "negating a raw minimum Int timezone cannot overflow C" "Time.toClockTime"
    (toClockTimePrim 70 0 1 0 0 0 (minBound :: Int))
