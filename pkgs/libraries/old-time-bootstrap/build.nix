{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  hsc2hs,
  microhs,
  oldLocale,
  preparation,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
in
{
  pname = "old-time-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    cpphs
    hsc2hs
    microhs
    oldLocale
    preparation
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/old-time-bootstrap/src";
    includeDirectory = "include/old-time-bootstrap";
    staticLibrary = "lib/old-time-bootstrap/liboldtime.a";
    dependencyPaths = "share/old-time-bootstrap/source-paths";
    nativeABI = "share/old-time-bootstrap/native-abi.json";
    inventory = "share/doc/old-time-bootstrap/source-inventory.json";
  };
  buildFeatures = {
    profile = "native-microhs-source-modules";
    publicModuleCount = 1;
    publicModule = "System.Time";
    completeClockCalendarAndTimeDiff = true;
    nativeClock = "gettimeofday";
    reentrantLocalAndUTC = true;
    nativeTimezoneFields = true;
    nativeTimeRepresentation = "signed-lp64";
    exactIntegerTimeConversions = true;
    checkedNativeRangesAndFailures = true;
    validMinusOneSeconds = true;
    oneBasedDayOfYear = true;
    epochSecondsFormatting = true;
    normalizedPicosecondBorrow = true;
    zeroCalendarDeltaPreservesClock = true;
    timezoneOffsetMinimum = -43200;
    timezoneOffsetMaximum = 50400;
    localeFormatting = true;
    nativeForeignImports = "MicroHs.makeFFI";
    standaloneSerializedForeignRuntime = false;
  };
  environment = {
    tools = [
      final.cpphs
      final.hsc2hs
      final.microhs
      tools.python
      tools.sed
      tools.grep
      tools.gawk
    ];
    libraries = [ ];
  };
  runtime = {
    compiler = tools.gcc;
    libraries = [
      final.microhs
      final.oldLocale
    ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "old-time-bootstrap.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' inventory
    '')
    {
      name = "old-time-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 --no-backup-if-mismatch -p1 < ${p}"
      ) final.patches;
    }
    (command "old-time-bootstrap.record-source-profile" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' stage native \
        ${lib.escapeShellArg (builtins.toJSON final.preparation.repairs)} 0
    '')
    (command "old-time-bootstrap.configure-native" ''
      CONFIG_SHELL=${tools.bash}/bin/bash SHELL=${tools.bash}/bin/bash \
        AWK=${tools.gawk}/bin/awk GREP=${tools.grep}/bin/grep SED=${tools.sed}/bin/sed \
        CC=${final.runtime.compiler}/bin/gcc \
        CFLAGS='-O2' CPPFLAGS='-D_GNU_SOURCE -D__MHS__=1' \
        ${tools.bash}/bin/bash ./configure --prefix="$out" --with-cc=${final.runtime.compiler}/bin/gcc
      test -s include/HsTimeConfig.h
      cp ${./helpers/native-abi.c} native-abi.c
      ${final.runtime.compiler}/bin/gcc -std=gnu11 -Wall -O2 -D_GNU_SOURCE -D__MHS__=1 \
        -Iinclude native-abi.c -o native-abi
      ./native-abi > native-abi.json
    '')
    (command "old-time-bootstrap.generate-haskell" ''
      mkdir -p generated/System prepared/System
      ${final.hsc2hs}/bin/hsc2hs \
        --cc=${final.runtime.compiler}/bin/gcc --ld=${final.runtime.compiler}/bin/gcc \
        --cflag=-I${final.microhs}/src/runtime \
        --cflag=-D_GNU_SOURCE --cflag=-D__MHS__=1 --cflag=-I"$PWD/include" \
        System/Time.hsc -o generated/System/Time.hs
      ${final.cpphs}/bin/cpphs --noline -D__MHS__=1 -Iinclude \
        generated/System/Time.hs -Oprepared/System/Time.hs
      test -s prepared/System/Time.hs
    '')
    (command "old-time-bootstrap.native-provider" ''
      ${final.runtime.compiler}/bin/gcc -Wall -O2 -D_GNU_SOURCE -D__MHS__=1 \
        -Iinclude -c cbits/timeUtils.c -o timeUtils.o
      ${tools.binutils}/bin/ar rcs liboldtime.a timeUtils.o
    '')
    (command "old-time-bootstrap.install" ''
      install -d "$out/bin" "$out/${final.sourceLayout.moduleDirectory}/System" \
        "$out/${final.sourceLayout.includeDirectory}" "$out/lib/old-time-bootstrap" \
        "$out/share/doc/old-time-bootstrap" "$out/share/licenses/old-time-bootstrap" \
        "$out/share/old-time-bootstrap"
      cp prepared/System/Time.hs "$out/${final.sourceLayout.moduleDirectory}/System/"
      cp include/HsTime.h include/HsTimeConfig.h "$out/${final.sourceLayout.includeDirectory}/"
      cp liboldtime.a "$out/${final.sourceLayout.staticLibrary}"
      cp -r reconstruction "$out/share/doc/old-time-bootstrap/source"
      cp source-inventory.json old-time.cabal "$out/share/doc/old-time-bootstrap/"
      cp native-abi.json "$out/${final.sourceLayout.nativeABI}"
      cp ${./README.md} "$out/share/doc/old-time-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/old-time-bootstrap/"
      install -d "$out/share/old-time-bootstrap/authored/System" "$out/share/old-time-bootstrap/generated/System" "$out/share/old-time-bootstrap/cbits"
      cp System/Time.hsc "$out/share/old-time-bootstrap/authored/System/"
      cp generated/System/Time.hs "$out/share/old-time-bootstrap/generated/System/"
      cp cbits/timeUtils.c "$out/share/old-time-bootstrap/cbits/"
      printf '%s\n' '${final.oldLocale}/lib/old-locale-bootstrap/src' '${final.microhs}/lib' > "$out/${final.sourceLayout.dependencyPaths}"
      ${tools.python}/bin/python3 -B - ${./helpers/mhs-old-time.sh} "$out/bin/mhs-old-time" ${tools.bash} ${tools.coreutils} ${final.microhs} ${final.oldLocale} <<'PY'
      from pathlib import Path
      import sys
      source, target, bash, coreutils, microhs, locale = sys.argv[1:]
      text = Path(source).read_text()
      for key, value in {'@COREUTILS@': coreutils, '@MICROHS@': microhs, '@OLD_LOCALE@': locale}.items():
          text = text.replace(key, value)
      assert '@COREUTILS@' not in text and '@MICROHS@' not in text and '@OLD_LOCALE@' not in text
      Path(target).write_text('#!' + bash + '/bin/bash\n' + text)
      Path(target).chmod(0o755)
      PY
    '')
    (steps.split "old-time-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
        "include"
        "share/old-time-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete classic System.Time source and native C provider for MicroHs construction";
    homepage = "https://hackage.haskell.org/package/old-time";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
