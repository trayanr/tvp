"""Select the complete Hugs source profile after shared semantic preparation."""
import hashlib
import json
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
path = root / "System/Time.hsc"
source = path.read_text()
inventory_path = root / "source-inventory.json"
inventory = json.loads(inventory_path.read_text())
start = source.index("#ifdef __HUGS__\ntoClockTime")
end = source.index("#else /* ! __HUGS__ */", start)
branch = source[start:end]
before = "  unsafePerformIO $ do\n"
if branch.count(before) != 1:
    raise ValueError("unexpected Hugs calendar conversion anchor")
branch = branch.replace(before, '''  if psec < 0 || psec > 999999999999
  then error "Time.toClockTime: picoseconds out of range"
  else if tz < -43200 || tz > 50400
  then error "Time.toClockTime: timezone offset out of range"
  else unsafePerformIO $ do
''')
source = source[:start] + branch + source[end:]
# CApiFFI declarations are outside the Hugs source branch; Trustworthy is a
# GHC analysis policy rather than an interpreter feature. Preserve both in the
# original reconstruction sources while selecting this genuine Hugs backend.
source, pragma_count = re.subn(r"(?m)^\{-# LANGUAGE (?:CApiFFI|Trustworthy) #-\}\n", "", source)
path.write_text(source)
inventory["profile"] = "hugs-source-modules-int32"
inventory["activeBackend"] = "Hugs.Time primitives"
inventory["sharedSourcePreparationRepairs"] = inventory["sourceRepairs"]
inventory["sourceRepairs"] = [
    item for item in inventory["sourceRepairs"]
    if item.startswith("official-") or item in ("normalize-negative-picosecond-borrow", "explicit-unsafePerformIO-import")
] + ["Hugs-calendar-picosecond-and-timezone-validation", "omit-inapplicable-GHC-policy-pragmas"]
inventory["inactiveNativeSourcePortPreserved"] = True
inventory["removedInapplicablePragmaCount"] = pragma_count
inventory["preparedModuleSha256"] = hashlib.sha256(source.encode()).hexdigest()
inventory["hugsIntBits"] = 32
inventory["clockMinimumSeconds"] = "-2147483648"
inventory["clockMaximumSeconds"] = "2147483647"
inventory_path.write_text(json.dumps(inventory, indent=2) + "\n")
profile = {
    "profile": "hugs-source-modules-int32",
    "provider": "hugs-bootstrap_2006_09",
    "publicModule": "System.Time",
    "intBits": 32,
    "clockMinimumSeconds": "-2147483648",
    "clockMaximumSeconds": "2147483647",
    "abiContract": "Hugs.Time Int primitives; installed checks verify actual bounds and behavior",
    "calendarTimeFields": 12,
    "timeDiffFields": 7,
}
(root / "hugs-profile.json").write_text(json.dumps(profile, indent=2) + "\n")
