"""Inventory authored GHC Directory inputs and stage explicitly patched sources.

This helper copies files and records provenance; it never rewrites Haskell.
The recipe applies the complete versioned source patch between these phases.
"""
import hashlib
import json
from pathlib import Path
import sys

root = Path(sys.argv[1])
version, phase = sys.argv[2:]
if version != "6.2.2" or phase not in ("inventory", "stage"):
    raise ValueError("expected GHC 6.2.2 inventory or stage phase")
paths = [
    "libraries/base/System/Directory.hs",
    "libraries/haskell98/Directory.hs",
    "libraries/base/System/Posix/Internals.hs",
    "libraries/base/System/Posix/Types.hs",
    "libraries/base/include/HsBase.h",
    "libraries/base/cbits/dirUtils.c",
    "libraries/base/LICENSE",
    "ghc/LICENSE",
]
reconstruction = root / "reconstruction"
original_root = root if phase == "inventory" else reconstruction
originals = {name: (original_root / name).read_bytes() for name in paths}
source = originals[paths[0]].decode("utf-8")
public = [
    "createDirectory", "removeDirectory", "renameDirectory",
    "getDirectoryContents", "getCurrentDirectory", "setCurrentDirectory",
    "removeFile", "renameFile", "doesFileExist", "doesDirectoryExist",
    "getPermissions", "setPermissions", "getModificationTime",
]
for name in public:
    if source.count(name + " ::") != 1:
        raise ValueError((name, "unexpected complete public API"))
if "getModificationTime :: FilePath -> IO ClockTime" not in source:
    raise ValueError("the source must return the actual classic ClockTime type")
if phase == "inventory":
    for name, data in originals.items():
        path = reconstruction / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    sys.exit(0)

source = (root / paths[0]).read_text()
ported = root / "ported"
(ported / "System").mkdir(parents=True)
(ported / "System/Directory.hs").write_text(source)
(ported / "Directory.hs").write_bytes(originals["libraries/haskell98/Directory.hs"])
inventory = {
    "upstreamPackage": "GHC bundled base System.Directory",
    "sourceBundleVersion": version,
    "profile": "microhs-native-directory-clocktime",
    "publicModules": ["System.Directory", "Directory"],
    "publicActions": public,
    "permissionsRecordFields": ["readable", "writable", "executable", "searchable"],
    "permissionsInstances": ["Eq", "Ord", "Read", "Show"],
    "privateModule": "TVP.GHC.Directory.Posix",
    "mtimeType": "System.Time.ClockTime from declared old-time",
    "mtimePrecision": "seconds (authored TOD seconds 0 contract)",
    "optionalProductionFeatures": [],
    "nativeProfile": "x86_64 GNU/Linux signed LP64",
    "directoryEntryOwnership": "native allocated copy, released with bracket",
    "sourceRepairs": [
        "explicit-MicroHs-private-native-ABI-imports",
        "modern-typed-IOError-and-Haskell98-catch-admission",
        "check-stat-before-reading-mode-in-setPermissions",
        "checked-dynamic-getcwd-with-owned-allocation",
        "preserve-native-trailing-slash-stat-semantics",
        "reject-embedded-NUL-with-operation-and-path",
        "release-owned-dirent-on-decoding-exception",
        "exact-Real-CTime-to-Integer-conversion",
    ],
    "otherCompilerBranchesPreserved": ["__GLASGOW_HASKELL__", "__HUGS__", "__NHC__"],
    "originalHashes": {name: hashlib.sha256(data).hexdigest() for name, data in originals.items()},
    "portedSystemDirectorySha256": hashlib.sha256(source.encode()).hexdigest(),
}
(root / "source-inventory.json").write_text(json.dumps(inventory, indent=2) + "\n")
