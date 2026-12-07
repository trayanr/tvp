module TimeChecks(timeChecks) where
import Data.Time.Clock (UTCTime(..))
import qualified Data.Time.Format as Time
import qualified TimeCompat

timeChecks :: Bool
timeChecks = all check cases
  && Time.formatTime Time.defaultTimeLocale "%% %Y" (UTCTime 0) == "% 1970"
  where
    check (seconds, date, time) =
      Time.formatTime Time.defaultTimeLocale "\"%d %b %Y\"" (UTCTime seconds) == date
      && Time.formatTime TimeCompat.defaultTimeLocale "\"%H:%M:%S\"" (UTCTime seconds) == time
    cases =
      [ (-1, "\"31 Dec 1969\"", "\"23:59:59\"")
      , (0, "\"01 Jan 1970\"", "\"00:00:00\"")
      , (-2203932304, "\"28 Feb 1900\"", "\"12:34:56\"")
      , (-2203891200, "\"01 Mar 1900\"", "\"00:00:00\"")
      , (951868799, "\"29 Feb 2000\"", "\"23:59:59\"")
      , (951868800, "\"01 Mar 2000\"", "\"00:00:00\"")
      , (1796691723, "\"08 Dec 2026\"", "\"01:02:03\"")
      , (4107542400, "\"01 Mar 2100\"", "\"00:00:00\"")
      , (13574606400, "\"29 Feb 2400\"", "\"12:00:00\"")
      ]
