"""Inventory the original locale source; preserve its release-specific API."""
import hashlib
import json
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
version, separator, safe_policy = sys.argv[2:]
cabal = (root / "old-locale.cabal").read_text()
for key, expected in (("name", "old-locale"), ("version", version)):
    match = re.search(r"^" + key + r"\s*:\s*(\S+)", cabal, re.M | re.I)
    if not match or match[1] != expected:
        raise ValueError((key, expected, "unexpected archive identity"))

modules = sorted(p.relative_to(root).as_posix() for p in (root / "System").rglob("*.hs"))
if modules != ["System/Locale.hs"] or re.search(r"^\s*flag\s+", cabal, re.M | re.I):
    raise ValueError("unexpected public module or optional feature inventory")
source = (root / modules[0]).read_text()
for name in ("TimeLocale(..)", "defaultTimeLocale", "iso8601DateFormat", "rfc822DateFormat"):
    if name not in source:
        raise ValueError((name, "missing public interface"))
if "} deriving (Eq, Ord, Show)" not in source:
    raise ValueError("unexpected locale instances")
fields = ["wDays", "months", "intervals", "amPm", "dateTimeFmt", "dateFmt", "timeFmt", "time12Fmt"]
if any(not re.search(r"\b" + name + r"\s*(?:,|::|=)", source) for name in fields):
    raise ValueError("missing locale record field")
if separator not in (" ", "T") or "Just fmt -> '" + separator + "' : fmt" not in source:
    raise ValueError("unexpected historical ISO date/time separator")

prefixes = {
    "none": "",
    "ghc": "{-# LANGUAGE CPP #-}\n#if __GLASGOW_HASKELL__ >= 701\n{-# LANGUAGE Safe #-}\n#endif\n",
    "ghc-cabal-base": "{-# LANGUAGE CPP #-}\n#if __GLASGOW_HASKELL__ >= 701 && MIN_VERSION_base(4,4,1)\n{-# LANGUAGE Safe #-}\n#endif\n",
}
if safe_policy not in prefixes or not source.startswith(prefixes[safe_policy]):
    raise ValueError("unexpected compiler policy")
if safe_policy == "none" and source.startswith("{-# LANGUAGE CPP #-}"):
    raise ValueError("unexpected CPP policy")
inventory = {
    "upstreamPackage": "old-locale",
    "version": version,
    "profile": "microhs-source-modules",
    "publicModules": ["System.Locale"],
    "sourceModules": modules,
    "recordFields": fields,
    "instances": ["Eq", "Ord", "Show"],
    "iso8601TimeSeparator": separator,
    "upstreamSafeHaskellPolicy": safe_policy,
    "optionalFeatures": [],
    "foreignInterfaces": [],
    "originalSourceSha256": hashlib.sha256((root / modules[0]).read_bytes()).hexdigest(),
    "archivedCabalSha256": hashlib.sha256((root / "old-locale.cabal").read_bytes()).hexdigest(),
}
(root / "modules.list").write_text("System/Locale.hs\n")
(root / "source-inventory.json").write_text(json.dumps(inventory, indent=2) + "\n")
