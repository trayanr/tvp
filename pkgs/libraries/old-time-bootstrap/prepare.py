"""Inventory and port the complete authored System.Time source to MicroHs.

This program edits source text only. Configure, hsc2hs, C compilation and all
installed behavior checks are separate ordinary build steps owned by CI.
"""
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
cabal = (root / "old-time.cabal").read_text()
for key, expected in (("name", "old-time"), ("version", version)):
    match = re.search(r"^" + key + r"\s*:\s*(\S+)", cabal, re.M | re.I)
    if not match or match[1] != expected:
        raise ValueError((key, expected, "unexpected archive identity"))
source_path = root / "System/Time.hsc"
original = source_path.read_text()
c_path = root / "cbits/timeUtils.c"
original_c = c_path.read_text()
original_files = sorted(p for p in root.rglob("*") if p.is_file())
inventory = {
    "upstreamPackage": "old-time",
    "version": version,
    "profile": "native-microhs-source-modules",
    "publicModules": ["System.Time"],
    "authoredModule": "System/Time.hsc",
    "nativeSource": "cbits/timeUtils.c",
    "nativeHeader": "include/HsTime.h",
    "originalHashes": {
        p.relative_to(root).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
        for p in original_files
    },
    "nativeDeclarations": "capi" if "foreign import capi" in original else "ccall",
    "nativeCalls": "hscore" if '"__hscore_gettimeofday"' in original or '"HsTime.h __hscore_gettimeofday"' in original else "libc",
    "sourceRepairs": [],
}
if sorted(p.relative_to(root).as_posix() for p in (root / "System").rglob("*.hsc")) != ["System/Time.hsc"]:
    raise ValueError("unexpected public source inventory")
for name in (
    "ClockTime(..)", "CalendarTime(..)", "TimeDiff(..)", "Month(..)", "Day(..)",
    "getClockTime", "noTimeDiff", "diffClockTimes", "addToClockTime",
    "normalizeTimeDiff", "timeDiffToString", "formatTimeDiff", "toCalendarTime",
    "toUTCTime", "toClockTime", "calendarTimeToString", "formatCalendarTime",
):
    if name not in original:
        raise ValueError((name, "missing complete public interface"))

# Preserve the exact released source, including any shipped configuration, as
# reconstruction data. None of that shipped configuration is a build input.
reconstruction = root / "reconstruction"
reconstruction.mkdir()
for path in original_files:
    target = reconstruction / path.relative_to(root)
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(path, target)
for filename in ("include/HsTimeConfig.h", "config.cache", "config.log", "config.status"):
    (root / filename).unlink(missing_ok=True)

def once(text, before, after):
    if text.count(before) != 1:
        raise ValueError((before, "unexpected source anchor", text.count(before)))
    return text.replace(before, after)

source = once(original, '#ifdef __GLASGOW_HASKELL__\n#include "HsTime.h"',
              '#if defined(__GLASGOW_HASKELL__) || defined(__MHS__)\n#include "HsTime.h"\n#include <limits.h>')
c_source = once(original_c, '#if defined(__GLASGOW_HASKELL__) || defined(__HUGS__)',
                '#if defined(__GLASGOW_HASKELL__) || defined(__HUGS__) || defined(__MHS__)')
inventory["sourceRepairs"].append("explicit-MicroHs-native-header-and-C-admission")
header_path = root / "include/HsTime.h"
header = header_path.read_text()
if "#undef PACKAGE_BUGREPORT" not in header:
    header = once(header, '#include "HsTimeConfig.h"', '''#include "HsTimeConfig.h"
// Otherwise these clash with similar definitions from other packages:
#undef PACKAGE_BUGREPORT
#undef PACKAGE_NAME
#undef PACKAGE_STRING
#undef PACKAGE_TARNAME
#undef PACKAGE_VERSION''')
    header_path.write_text(header)
    inventory["sourceRepairs"].append("official-configure-package-macro-isolation-backport")
if not re.search(r"^import System.IO.Unsafe", source, re.M):
    source = once(source, "import Foreign\n", "import Foreign\nimport System.IO.Unsafe (unsafePerformIO)\n")
    inventory["sourceRepairs"].append("explicit-unsafePerformIO-import")

# Official small semantic corrections retain the complete older source body.
if "decode 's' = show2 sec" in source:
    source = once(source,
                  "formatCalendarTime l fmt (CalendarTime year mon day hour min sec _",
                  "formatCalendarTime l fmt cal@(CalendarTime year mon day hour min sec _")
    source = once(source, "decode 's' = show2 sec", "decode 's' = let TOD esecs _ = toClockTime cal in show esecs")
    inventory["sourceRepairs"].append("official-epoch-seconds-format-backport")
if "decode 'j' = show3 yday" in source:
    source = once(source, "decode 'j' = show3 yday", "decode 'j' = show3 (yday + 1)")
    inventory["sourceRepairs"].append("official-one-based-day-of-year-backport")
if "beforeAddingMonthsAndYears" not in source:
    source = once(source,
                  "cal      = toUTCTime (TOD (c_sec + sec_diff + d_sec) d_psec)",
                  "beforeAddingMonthsAndYears = TOD (c_sec + sec_diff + d_sec) d_psec\n          cal      = toUTCTime beforeAddingMonthsAndYears")
    source = once(source, "toClockTime cal{ctMonth=month', ctYear=year'}",
                  "if year == 0 && mon == 0\n          then beforeAddingMonthsAndYears\n          else toClockTime cal{ctMonth=month', ctYear=year'}")
    inventory["sourceRepairs"].append("official-zero-calendar-delta-backport")
if "tz > 43200" in source:
    source = once(source, "tz > 43200", "tz > 50400")
    inventory["sourceRepairs"].append("official-plus-fourteen-hour-timezone-backport")
source = once(source, "(c_psec + psec) `quotRem` 1000000000000",
              "(c_psec + psec) `divMod` 1000000000000")
inventory["sourceRepairs"].append("normalize-negative-picosecond-borrow")

# Real C time values must never round through Double. toRational retains the
# existing Real signature and exact values for the actual integral C types.
old_count = source.count("round . realToFrac") + source.count("round (realToFrac ct :: Double)")
if old_count == 0:
    raise ValueError("unexpected C time conversion implementation")
source = source.replace("round . realToFrac", "round . toRational")
source = source.replace("round (realToFrac ct :: Double)", "round (toRational ct)")
source = source.replace("  -- CTime, CClock, CUShort etc are in Real but not Fractional,\n  -- so we must convert to Double before we can round it",
                        "  -- Preserve exact C integer values through Rational, including beyond 2^53.")
inventory["sourceRepairs"].append("exact-C-time-Real-conversion")

# The selected GNU/Linux LP64 ABI is probed independently before hsc2hs runs.
# Range-check ClockTime's unbounded seconds before constructing native CTime.
if source.count("with (fromIntegral secs :: CTime)") != 2:
    raise ValueError("unexpected native calendar conversion count")
source = source.replace("with (fromIntegral secs :: CTime)", "withNativeClockTime secs")
helper = '''
-- MicroHs's native CTime is signed Int-backed. The package's actual ABI probe
-- verifies the selected time_t representation before exposing these modules.
withNativeClockTime :: Integer -> (Ptr CTime -> IO a) -> IO a
withNativeClockTime seconds action =
  if seconds < toInteger (minBound :: Int) || seconds > toInteger (maxBound :: Int)
  then ioError (userError "System.Time: seconds outside native time_t range")
  else with (fromInteger seconds :: CTime) action

checkedNativeMktime :: Ptr CTm -> IO CTime
checkedNativeMktime p = do
  -- GNU libc leaves the weekday unchanged on failure, while a successful
  -- conversion to valid -1 seconds can still leave errno set by tzset.
  (#poke struct tm,tm_wday) p (-1 :: CInt)
  resetErrno
  result <- mktime p
  err <- getErrno
  weekday <- (#peek struct tm,tm_wday) p :: IO CInt
  if result == -1 && weekday == -1
    then ioError (errnoToIOError "toClockTime" (if err == eOK then eRANGE else err) Nothing Nothing)
    else return result

checkNativeCalendarFields :: [Integer] -> IO ()
checkNativeCalendarFields values =
  if any (\\x -> x < (#const INT_MIN) || x > (#const INT_MAX)) values
  then ioError (userError "System.Time: calendar field outside native C int range")
  else return ()

'''
anchor = "#if !HAVE_LOCALTIME_R || !HAVE_GMTIME_R\nclockToCalendarTime_static"
source = once(source, anchor, helper + anchor)
source, changed = re.subn(r"(?m)^(_?throwAwayReturnPointer) fun x y = fun x y >> return \(\)",
                         r'''\1 fun x y = do
  result <- fun x y
  if result == nullPtr then throwErrno "clockToCalendarTime" else return ()''', source)
if changed != 1:
    raise ValueError("unexpected calendar return-pointer adapter")
source, changed = re.subn(r"p_tm <- fun p_timer[^\n]*", 'p_tm <- throwErrnoIfNull "clockToCalendarTime" (fun p_timer)', source)
if changed != 1:
    raise ValueError("unexpected static calendar call")
source, changed = re.subn(r't <- throwIf \(== -1\) \(\\_ -> "Time.toClockTime: invalid input"\)\s*\(mktime p_tm\)',
                         "t <- checkedNativeMktime p_tm", source)
if changed != 1:
    raise ValueError("unexpected native mktime call")
# Validate all values narrowed to CInt before writing the libc struct.
source, changed = re.subn(r"(      unsafePerformIO \$ do\n)(      allocaBytes \(#const sizeof\(struct tm\)\))",
                         r"\1      checkNativeCalendarFields [toInteger year - 1900, toInteger mday, toInteger hour, toInteger minute, toInteger sec]\n\2", source)
if changed == 0:
    # The first release calls the minute variable min.
    source, changed = re.subn(r"(      unsafePerformIO \$ do\n)(      allocaBytes \(#const sizeof\(struct tm\)\))",
                             r"\1      checkNativeCalendarFields [toInteger year - 1900, toInteger mday, toInteger hour, toInteger min, toInteger sec]\n\2", source)
if changed != 1:
    raise ValueError("unexpected native calendar allocation")
if "toClockTime (CalendarTime year mon mday hour min sec psec" in source:
    source = source.replace("toInteger hour, toInteger minute, toInteger sec", "toInteger hour, toInteger min, toInteger sec")
source = source.replace("tzname' <- peekCString zone'", "tzname' <- if zone' == nullPtr then return \"\" else peekCString zone'")
source = source.replace("tzname <- peekCString zone", "tzname <- if zone == nullPtr then return \"\" else peekCString zone")
inventory["sourceRepairs"].extend([
    "native-clock-seconds-and-calendar-field-range-checks",
    "checked-calendar-return-pointers",
    "mktime-status-distinguished-from-valid-minus-one-seconds",
])

source_path.write_text(source)
c_path.write_text(c_source)
inventory["preparedModuleSha256"] = hashlib.sha256(source.encode()).hexdigest()
inventory["preparedNativeSourceSha256"] = hashlib.sha256(c_source.encode()).hexdigest()
inventory["preparedNativeHeaderSha256"] = hashlib.sha256(header.encode()).hexdigest()
(root / "source-inventory.json").write_text(json.dumps(inventory, indent=2) + "\n")
