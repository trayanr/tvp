module Main where

import System.Environment (getArgs)
import System.IO (hPutStrLn, stderr)
import System.Locale

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("old-locale formats: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  arguments <- getArgs
  separator <- case arguments of
    [value] | value == " " || value == "T" -> return value
    _ -> error "expected the release's declared ISO date/time separator"
  check "ISO date-only format omits the optional time separator"
    (iso8601DateFormat Nothing == "%Y-%m-%d")
  check "ISO explicit empty time retains the release's separator"
    (iso8601DateFormat (Just "") == "%Y-%m-%d" ++ separator)
  check "ISO time template preserves the upstream historical boundary"
    (iso8601DateFormat (Just "%H:%M:%S")
      == "%Y-%m-%d" ++ separator ++ "%H:%M:%S")
  check "ISO caller-supplied zone template is retained without interpretation"
    (iso8601DateFormat (Just "%H:%M:%S%z")
      == "%Y-%m-%d" ++ separator ++ "%H:%M:%S%z")
  check "RFC822 template remains the exported upstream convention"
    (rfc822DateFormat == "%a, %_d %b %Y %H:%M:%S %Z")
  check "all default date and time templates remain available"
    (dateTimeFmt defaultTimeLocale == "%a %b %e %H:%M:%S %Z %Y"
      && dateFmt defaultTimeLocale == "%m/%d/%y"
      && timeFmt defaultTimeLocale == "%H:%M:%S"
      && time12Fmt defaultTimeLocale == "%I:%M:%S %p")
  putStrLn "old-locale-formats-ok"
