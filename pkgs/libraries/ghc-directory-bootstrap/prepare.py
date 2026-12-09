"""Preserve and port the complete authored GHC 6.2.2 Directory source.

This program edits source text and records inventories only. C compilation,
hsc2hs/cpphs and installed behavior checks are separate ordinary CI steps.
"""
import hashlib
import json
from pathlib import Path
import sys

root = Path(sys.argv[1])
version = sys.argv[2]
if version != "6.2.2":
    raise ValueError("this source procedure is qualified for the GHC 6.2.2 bundle")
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
originals = {name: (root / name).read_bytes() for name in paths}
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
reconstruction = root / "reconstruction"
for name, data in originals.items():
    path = reconstruction / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def once(before, after):
    global source
    if source.count(before) != 1:
        raise ValueError((before, "unexpected source anchor", source.count(before)))
    source = source.replace(before, after)


def body_indent(declaration):
    if source.count(declaration) != 1:
        raise ValueError((declaration, "unexpected function declaration"))
    first = source.split(declaration, 1)[1].splitlines()[0]
    indent = first[:len(first) - len(first.lstrip(" \t"))]
    if not indent or not first.strip() or first.lstrip().startswith("#"):
        raise ValueError((declaration, "unexpected first body statement"))
    return indent


once("import System.Posix.Types\nimport System.Posix.Internals", """#ifdef __MHS__
import TVP.GHC.Directory.Posix
#else
import System.Posix.Types
import System.Posix.Internals
#endif""")

# Keep the actual original algorithms and all native compiler branches. The
# hosted branch uses modern IOError construction rather than a fake GHC macro.
for operation, description, path in [
    ("renameDirectory", "not a directory", "opath"),
    ("renameFile", "is a directory", "opath"),
]:
    start = source.index('\tthen ioException (IOError Nothing InappropriateType "' + operation + '"')
    end = source.index("\n\telse do", start)
    original = source[start:end]
    replacement = ('\tthen\n#ifdef __MHS__\n'
                   '          directoryTypeError "' + operation + '" "' + description + '" ' + path + '\n'
                   '#else\n          ' + original.removeprefix("\tthen ") + '\n#endif')
    once(original, replacement)

once("      c_stat p_name p_stat\n      mode <- st_mode p_stat", """#ifdef __MHS__
      throwErrnoIfMinus1Retry_ "setPermissions" (c_stat p_name p_stat)
#else
      c_stat p_name p_stat
#endif
      mode <- st_mode p_stat""")

# Validate whole Haskell paths before CString conversion can truncate at NUL.
# Preserve the exact offending filename and operation in typed IO errors.
for operation, parameter in [
    ("getPermissions", "name"), ("setPermissions", "name"),
    ("createDirectory", "path"), ("removeDirectory", "path"),
    ("removeFile", "path"), ("getDirectoryContents", "path"),
    ("setCurrentDirectory", "path"),
]:
    if operation == "setPermissions":
        declaration = "setPermissions name (Permissions r w e s) = do\n"
    else:
        declaration = operation + " " + parameter + " = do\n"
    validation = ('#ifdef __MHS__\n' + body_indent(declaration)
                  + 'validateDirectoryPath "' + operation + '" ' + parameter + ' (return ())\n')
    validation += '#endif\n'
    once(declaration, declaration + validation)
for operation in ("renameDirectory", "renameFile"):
    declaration = operation + " opath npath =\n"
    indent = body_indent(declaration)
    once(declaration, declaration + '#ifdef __MHS__\n'
         + indent + 'validateDirectoryPath "' + operation + '" opath $\n'
         + indent + 'validateDirectoryPath "' + operation + '" npath $\n'
         '#endif\n')
for helper in ("withFileStatus", "withFileOrSymlinkStatus"):
    declaration = helper + " loc name f = do\n"
    once(declaration, declaration + '#ifdef __MHS__\n'
         + body_indent(declaration) + 'validateDirectoryPath loc name (return ())\n#endif\n')

# Add filename metadata around the existing action without changing its do
# layout. A same-column "$" prefix inside a do block would insert a semicolon.
for operation, parameter, indent, call in [
    ("createDirectory", "path", "      ", 'throwErrnoIfMinus1Retry_ "createDirectory" $'),
    ("setPermissions", "name", "    ", 'throwErrnoIfMinus1_ "setPermissions" $ do'),
]:
    original = indent + call
    once(original, '#ifdef __MHS__\n' + indent
         + 'modifyIOError (`ioeSetFileName` ' + parameter + ') $ ' + call
         + '\n#else\n' + original + '\n#endif')

# Each directory entry has a native owned copy. Free it even if decoding raises;
# the original outer bracket still closes the directory on every exit path.
once('\t \t    entry   <- (d_name dEnt >>= peekCString)\n\t\t    freeDirEnt dEnt', """#ifdef __MHS__
\t\t    entry <- bracket (return dEnt) freeDirEnt (\\entry -> d_name entry >>= peekCString)
#else
\t\t    entry   <- (d_name dEnt >>= peekCString)
\t\t    freeDirEnt dEnt
#endif""")

# Preserve the complete original getcwd implementation for other compilers.
start = source.index("getCurrentDirectory = do\n")
end = source.index('\n{- |If the operating system', start)
original = source[start:end]
once(original, "#ifdef __MHS__\ngetCurrentDirectory = currentDirectoryMhs\n#else\n" + original + "\n#endif\n")

once('    return (TOD (toInteger (mtime :: CTime)) 0)', """#ifdef __MHS__
    -- MicroHs CTime is Real, not Integral. Rational preserves every signed bit.
    return (TOD (round (toRational (mtime :: CTime))) 0)
#else
    return (TOD (toInteger (mtime :: CTime)) 0)
#endif""")
start = source.index("fileNameEndClean name = \n")
end = source.index('\nforeign import ccall unsafe "__hscore_long_path_size"', start)
original = source[start:end]
once(original, "#ifdef __MHS__\nfileNameEndClean = id\n#else\n" + original + "\n#endif\n")
start = source.index('foreign import ccall unsafe "__hscore_long_path_size"')
end = source.rindex("\n#endif")
original = source[start:end]
once(original, "#ifndef __MHS__\n" + original + "\n#endif\n")

helpers = r'''
#ifdef __MHS__
-- Haskell98 catch is specifically an IOError catch; preserve that scope.
catch :: IO a -> (IOError -> IO a) -> IO a
catch = catchIOError

directoryTypeError :: String -> String -> FilePath -> IO a
directoryTypeError operation description name =
  ioError (ioeSetErrorString (mkIOError InappropriateType operation Nothing (Just name)) description)

validateDirectoryPath :: String -> FilePath -> IO a -> IO a
validateDirectoryPath operation name action =
  if '\0' `elem` name
  then ioError (errnoToIOError operation eINVAL Nothing (Just name))
  else action

currentDirectoryMhs :: IO FilePath
currentDirectoryMhs = go (max 1 long_path_size)
  where
    go bytes = allocaBytes bytes $ \buffer -> do
      result <- c_getcwd buffer (fromIntegral bytes)
      if result /= nullPtr then peekCString result else do
        err <- getErrno
        if err == eRANGE && bytes <= (maxBound :: Int) `div` 2
        then go (bytes * 2)
        else ioError (errnoToIOError "getCurrentDirectory" err Nothing Nothing)
#endif
'''
anchor = "\n-----------------------------------------------------------------------------\n-- Permissions\n"
once(anchor, helpers + anchor)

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
