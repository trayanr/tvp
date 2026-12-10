"""Inventory released inputs and record explicitly patched source profiles.

This helper copies files and writes provenance; source changes are versioned
patches selected by the recipe. Compiler/configure/generator execution is CI work.
"""
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

root = Path(sys.argv[1])
version, phase = sys.argv[2:4]
if phase == "inventory":
    cabal = (root / "old-time.cabal").read_text()
    for key, expected in (("name", "old-time"), ("version", version)):
        match = re.search(r"^" + key + r"\s*:\s*(\S+)", cabal, re.M | re.I)
        if not match or match[1] != expected:
            raise ValueError((key, expected, "unexpected archive identity"))
    original = (root / "System/Time.hsc").read_text()
    original_files = sorted(p for p in root.rglob("*") if p.is_file())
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
    inventory = {
        "upstreamPackage": "old-time", "version": version,
        "profile": "native-microhs-source-modules", "publicModules": ["System.Time"],
        "authoredModule": "System/Time.hsc", "nativeSource": "cbits/timeUtils.c",
        "nativeHeader": "include/HsTime.h",
        "originalHashes": {p.relative_to(root).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
                           for p in original_files},
        "nativeDeclarations": "capi" if "foreign import capi" in original else "ccall",
        "nativeCalls": "hscore" if '"__hscore_gettimeofday"' in original or '"HsTime.h __hscore_gettimeofday"' in original else "libc",
        "sourceRepairs": [],
    }
    reconstruction = root / "reconstruction"
    reconstruction.mkdir()
    for path in original_files:
        target = reconstruction / path.relative_to(root)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, target)
    for filename in ("include/HsTimeConfig.h", "config.cache", "config.log", "config.status"):
        (root / filename).unlink(missing_ok=True)
elif phase == "stage":
    profile, repairs, pragma_count = sys.argv[4:]
    inventory = json.loads((root / "source-inventory.json").read_text())
    if inventory["version"] != version or profile not in ("native", "hugs"):
        raise ValueError("unexpected source profile")
    inventory["sourceRepairs"] = json.loads(repairs)
    for key, path in [("preparedModuleSha256", "System/Time.hsc"),
                      ("preparedNativeSourceSha256", "cbits/timeUtils.c"),
                      ("preparedNativeHeaderSha256", "include/HsTime.h")]:
        inventory[key] = hashlib.sha256((root / path).read_bytes()).hexdigest()
    if profile == "hugs":
        inventory["profile"] = "hugs-source-modules-int32"
        inventory["activeBackend"] = "Hugs.Time primitives"
        inventory["sharedSourcePreparationRepairs"] = inventory["sourceRepairs"]
        inventory["sourceRepairs"] = [item for item in inventory["sourceRepairs"]
            if item.startswith("official-") or item in ("normalize-negative-picosecond-borrow", "explicit-unsafePerformIO-import")
        ] + ["Hugs-calendar-picosecond-and-timezone-validation", "omit-inapplicable-GHC-policy-pragmas"]
        inventory["inactiveNativeSourcePortPreserved"] = True
        inventory["removedInapplicablePragmaCount"] = int(pragma_count)
        inventory["hugsIntBits"] = 32
        inventory["clockMinimumSeconds"] = "-2147483648"
        inventory["clockMaximumSeconds"] = "2147483647"
        manifest = {
            "profile": "hugs-source-modules-int32", "provider": "hugs-bootstrap_2006_09",
            "publicModule": "System.Time", "intBits": 32,
            "clockMinimumSeconds": "-2147483648", "clockMaximumSeconds": "2147483647",
            "abiContract": "Hugs.Time Int primitives; installed checks verify actual bounds and behavior",
            "calendarTimeFields": 12, "timeDiffFields": 7,
        }
        (root / "hugs-profile.json").write_text(json.dumps(manifest, indent=2) + "\n")
else:
    raise ValueError("expected inventory or stage phase")
(root / "source-inventory.json").write_text(json.dumps(inventory, indent=2) + "\n")
