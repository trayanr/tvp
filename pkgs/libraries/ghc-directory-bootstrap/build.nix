{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  cpphs,
  hsc2hs,
  oldTime,
  oldLocale,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "ghc-directory-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    cpphs
    hsc2hs
    oldTime
    oldLocale
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    moduleDirectory = "lib/ghc-directory-bootstrap/src";
    privateModule = "TVP.GHC.Directory.Posix";
    includeDirectory = "include/ghc-directory-bootstrap";
    staticLibrary = "lib/ghc-directory-bootstrap/libghcdirectory.a";
    dependencyPaths = "share/ghc-directory-bootstrap/source-paths";
    nativeABI = "share/ghc-directory-bootstrap/native-abi.json";
    inventory = "share/doc/ghc-directory-bootstrap/source-inventory.json";
  };
  buildFeatures = {
    profile = "microhs-native-directory-clocktime";
    publicModules = [
      "System.Directory"
      "Directory"
    ];
    publicActionCount = 13;
    permissionsRecordFields = [
      "readable"
      "writable"
      "executable"
      "searchable"
    ];
    permissionsInstances = [
      "Eq"
      "Ord"
      "Read"
      "Show"
    ];
    completeAuthoredDirectory = true;
    modificationTimeType = "old-time.System.Time.ClockTime";
    modificationTimePrecision = "seconds";
    signedTimeRepresentation = "native-lp64";
    statFollowsSymlinks = true;
    renameFileUsesLstat = true;
    statBasedExistence = true;
    directoryEntryOwnership = "allocated-copy-with-bracketed-free";
    dynamicCurrentDirectory = true;
    nativePathAndErrnoMetadata = true;
    nativeForeignImports = "MicroHs.makeFFI";
    standaloneSerializedForeignRuntime = false;
    target = "x86_64-gnu-linux";
  };
  environment = {
    tools = [
      final.cpphs
      final.hsc2hs
      final.microhs
      tools.python
    ];
    libraries = [ ];
  };
  runtime = {
    compiler = tools.gcc;
    libraries = [
      final.microhs
      final.oldTime
      final.oldLocale
    ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-directory-bootstrap.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' inventory
    '')
    {
      name = "ghc-directory-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${p}"
      ) final.patches;
    }
    (command "ghc-directory-bootstrap.stage-patched-source" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' stage
      mkdir -p native ported/TVP/GHC/Directory
      cp ${./helpers/tvp_ghc_directory.h} native/tvp_ghc_directory.h
      cp ${./helpers/native.c} native/native.c
      cp ${./helpers/native-abi.c} native/native-abi.c
      cp ${./helpers/Posix.hsc} ported/TVP/GHC/Directory/Posix.hsc
    '')
    (command "ghc-directory-bootstrap.generate-native-abi" ''
      mkdir -p generated/TVP/GHC/Directory prepared/TVP/GHC/Directory prepared/System
      ${final.hsc2hs}/bin/hsc2hs \
        --cc=${final.runtime.compiler}/bin/gcc --ld=${final.runtime.compiler}/bin/gcc \
        --cflag=-I${final.microhs}/src/runtime --cflag=-D_GNU_SOURCE \
        --cflag=-I"$PWD/native" \
        ported/TVP/GHC/Directory/Posix.hsc -o generated/TVP/GHC/Directory/Posix.hs
      ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 \
        generated/TVP/GHC/Directory/Posix.hs -Oprepared/TVP/GHC/Directory/Posix.hs
      ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 \
        ported/System/Directory.hs -Oprepared/System/Directory.hs
      cp ported/Directory.hs prepared/Directory.hs
      test -s prepared/System/Directory.hs
      test -s prepared/Directory.hs
      test -s prepared/TVP/GHC/Directory/Posix.hs
    '')
    (command "ghc-directory-bootstrap.native-provider" ''
      ${final.runtime.compiler}/bin/gcc -std=gnu11 -Wall -O2 -D_GNU_SOURCE \
        -Inative -c native/native.c -o native/native.o
      ${tools.binutils}/bin/ar rcs native/libghcdirectory.a native/native.o
      ${final.runtime.compiler}/bin/gcc -std=gnu11 -Wall -O2 -D_GNU_SOURCE \
        -Inative native/native-abi.c -o native/native-abi
      native/native-abi > native/native-abi.json
    '')
    (command "ghc-directory-bootstrap.install" ''
      install -d "$out/bin" "$out/${final.sourceLayout.moduleDirectory}" \
        "$out/${final.sourceLayout.includeDirectory}" "$out/lib/ghc-directory-bootstrap" \
        "$out/share/doc/ghc-directory-bootstrap" "$out/share/licenses/ghc-directory-bootstrap" \
        "$out/share/ghc-directory-bootstrap/authored" "$out/share/ghc-directory-bootstrap/generated" \
        "$out/share/ghc-directory-bootstrap/cbits"
      cp -r prepared/. "$out/${final.sourceLayout.moduleDirectory}/"
      cp native/tvp_ghc_directory.h "$out/${final.sourceLayout.includeDirectory}/"
      cp native/libghcdirectory.a "$out/${final.sourceLayout.staticLibrary}"
      cp native/native-abi.json "$out/${final.sourceLayout.nativeABI}"
      cp -r ported/. "$out/share/ghc-directory-bootstrap/authored/"
      cp -r generated/. "$out/share/ghc-directory-bootstrap/generated/"
      cp native/native.c native/native-abi.c "$out/share/ghc-directory-bootstrap/cbits/"
      cp -r reconstruction "$out/share/doc/ghc-directory-bootstrap/source"
      cp source-inventory.json "$out/share/doc/ghc-directory-bootstrap/"
      cp ${./README.md} "$out/share/doc/ghc-directory-bootstrap/TVP.md"
      cp libraries/base/LICENSE "$out/share/licenses/ghc-directory-bootstrap/base-LICENSE"
      cp ghc/LICENSE "$out/share/licenses/ghc-directory-bootstrap/GHC-LICENSE"
      printf '%s\n' '${final.oldTime}/lib/old-time-bootstrap/src' \
        '${final.oldLocale}/lib/old-locale-bootstrap/src' '${final.microhs}/lib' \
        > "$out/${final.sourceLayout.dependencyPaths}"
      ${tools.python}/bin/python3 -B - ${./helpers/mhs-ghc-directory.sh} "$out/bin/mhs-ghc-directory" ${tools.bash} ${tools.coreutils} ${final.microhs} ${final.oldTime} ${final.oldLocale} <<'PY'
      from pathlib import Path
      import sys
      source, target, bash, coreutils, microhs, old_time, old_locale = sys.argv[1:]
      text = Path(source).read_text()
      for key, value in {'@COREUTILS@': coreutils, '@MICROHS@': microhs,
                         '@OLD_TIME@': old_time, '@OLD_LOCALE@': old_locale}.items():
          text = text.replace(key, value)
      assert all(key not in text for key in ('@COREUTILS@', '@MICROHS@', '@OLD_TIME@', '@OLD_LOCALE@'))
      Path(target).write_text('#!' + bash + '/bin/bash\n' + text)
      Path(target).chmod(0o755)
      PY
    '')
    (steps.split "ghc-directory-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
        "include"
        "share/ghc-directory-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete GHC 6.2.2 Directory source and native ClockTime filesystem interface for MicroHs construction";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
