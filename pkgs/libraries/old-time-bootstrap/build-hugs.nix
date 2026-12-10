{
  tvp,
  lib,
  base,
  src,
  version,
  cpphs,
  hugs,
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
    hugs
    oldLocale
    preparation
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/old-time-bootstrap/src";
    dependencyPaths = "share/old-time-bootstrap/source-paths";
    profileManifest = "share/old-time-bootstrap/hugs-profile.json";
    inventory = "share/doc/old-time-bootstrap/source-inventory.json";
  };
  buildFeatures = {
    profile = "hugs-source-modules-int32";
    publicModuleCount = 1;
    publicModule = "System.Time";
    completeClockCalendarAndTimeDiff = true;
    intBits = 32;
    clockRange = {
      minimumSeconds = "-2147483648";
      maximumSeconds = "2147483647";
      reason = "The available Hugs.Time primitive ABI returns signed C int values; old-time already checks the same Int range before calendar conversion.";
    };
    nativeClock = "Hugs.Time.getClockTimePrim";
    calendarBackend = "Hugs.Time.toCalTimePrim/toClockTimePrim";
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
  };
  environment = {
    tools = [
      final.cpphs
      tools.python
    ];
    libraries = [ ];
  };
  runtime.libraries = [
    final.hugs
    final.oldLocale
  ];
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
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' stage hugs \
        ${lib.escapeShellArg (builtins.toJSON final.preparation.repairs)} ${toString final.preparation.hugsPragmaCount}
    '')
    (command "old-time-bootstrap.hugs-preprocess" ''
      mkdir -p prepared/System
      # This profile uses the interpreter's actual Hugs.Time primitive ABI.
      # Its source branch contains no hsc2hs/native-C foreign declarations.
      ${final.cpphs}/bin/cpphs --noline -D__HUGS__=1 \
        System/Time.hsc -Oprepared/System/Time.hs
      test -s prepared/System/Time.hs
    '')
    (command "old-time-bootstrap.hugs-install" ''
      install -d "$out/bin" "$out/${final.sourceLayout.moduleDirectory}/System" \
        "$out/share/doc/old-time-bootstrap" "$out/share/licenses/old-time-bootstrap" \
        "$out/share/old-time-bootstrap/authored/System"
      cp prepared/System/Time.hs "$out/${final.sourceLayout.moduleDirectory}/System/"
      cp System/Time.hsc "$out/share/old-time-bootstrap/authored/System/"
      cp -r reconstruction "$out/share/doc/old-time-bootstrap/source"
      cp source-inventory.json old-time.cabal "$out/share/doc/old-time-bootstrap/"
      cp hugs-profile.json "$out/${final.sourceLayout.profileManifest}"
      cp ${./README.md} "$out/share/doc/old-time-bootstrap/TVP.md"
      cp LICENSE "$out/share/licenses/old-time-bootstrap/"
      printf '%s\n' '${final.oldLocale}/lib/old-locale-bootstrap/src' '${final.hugs}/lib/hugs/packages/*' > "$out/${final.sourceLayout.dependencyPaths}"
      ${tools.python}/bin/python3 -B - ${./helpers/runhugs-old-time.sh} "$out/bin/runhugs-old-time" ${tools.bash} ${tools.coreutils} ${final.hugs} ${final.oldLocale} <<'PY'
      from pathlib import Path
      import sys
      source, target, bash, coreutils, hugs, locale = sys.argv[1:]
      text = Path(source).read_text()
      for key, value in {'@COREUTILS@': coreutils, '@HUGS@': hugs, '@OLD_LOCALE@': locale}.items():
          text = text.replace(key, value)
      assert all(key not in text for key in ('@COREUTILS@', '@HUGS@', '@OLD_LOCALE@'))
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
        "share/old-time-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete classic System.Time source with the Hugs signed-Int32 primitive profile";
    homepage = "https://hackage.haskell.org/package/old-time";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
