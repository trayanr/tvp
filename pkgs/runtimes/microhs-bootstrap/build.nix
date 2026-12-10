{
  tvp,
  lib,
  base,
  src,
  version,
  hugs,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  make = ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash CC=${final.runtime.compiler}/bin/gcc CCWARNS=-Wall CCOPTS=-O3 HUGS=${final.hugs}/bin/runhugs'';
in
{
  pname = "microhs-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    hugs
    patches
    ;
  inherit (tools) bash coreutils;
  buildFeatures = {
    profile = "compiler-bootstrap";
    integerBackend = "imath";
    target = "unix";
    sourceGenerations = 2;
    cpp = true;
    hsc2hs = true;
    nativeRuntimeDefaults = true;
    processTemporaryDirectoryProvider = "MicroHs.Internal.TemporaryDirectory";
    runtimeBlockIO = {
      rawBytesOnTextAndBinaryHandles = true;
      signedCheckedCounts = true;
      readUntilCountOrEOF = true;
      checkedWritesAndFinalization = true;
      preserveLookahead = true;
      checkedNonconsumingEOF = true;
      nativeAndSerialized = true;
    };
    runtimeSignals = {
      module = "MicroHs.Runtime.Signal";
      signals = [
        "SIGINT"
        "SIGQUIT"
      ];
      handlers = [
        "Default"
        "Ignore"
        "Catch"
        "CatchOnce"
      ];
      callbackDispatch = "scheduled-Haskell-thread";
      wakeup = "nonblocking-close-on-exec-self-pipe";
      nativeAndSerialized = true;
      fullPosixSignalsABI = false;
    };
  };
  environment = {
    tools = [
      final.hugs
      tools.gnumake
      tools.sed
      tools.python
    ];
    libraries = [ ];
  };
  runtime = {
    compiler = tools.gcc;
    preprocessors = final.hugs;
    libraries = [ ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    {
      name = "microhs-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (command "microhs-bootstrap.prepare" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . ${final.runtime.compiler} ${final.runtime.preprocessors}
    '')
    (command "microhs-bootstrap.machine-and-config" ''
      ${make} machdep mhs.conf
    '')
    (command "microhs-bootstrap.from-hugs" ''
      # The interpreter's enlarged evaluator stack also needs a C process stack.
      # This is one compiler invocation; Make still takes Nix's worker budget.
      ulimit -s unlimited || ulimit -s 4000000
      export LANG=C.UTF-8
      ${make} generated/hmhs.c bin/hmhs
    '')
    (command "microhs-bootstrap.native-generation" ''
      MHSDIR="$PWD" bin/hmhs -a -i -imhs -isrc -ilib MicroHs.Main -ogenerated/mhs.c
      ${make} bin/mhs
      ${final.runtime.compiler}/bin/gcc -Wall -O3 -Isrc/runtime -Isrc/runtime/unix \
        src/runtime/main.c src/runtime/eval.c src/runtime/comb.c -lm -o bin/mhseval
    '')
    (command "microhs-bootstrap.install" ''
      install -d "$out/bin" "$out/generated" "$out/share/doc/microhs-bootstrap"
      install -m755 bin/mhs bin/mhseval "$out/bin/"
      cp -r lib mhs src cpphscompat "$out/"
      cp mhs.conf "$out/"
      cp generated/mhs.c "$out/generated/gen2.c"
      cp README.md doc/MicroHs.md "$out/share/doc/microhs-bootstrap/"
      install -Dm644 LICENSE "$out/share/licenses/microhs-bootstrap/LICENSE"
      # Source files retain bundled imath, compression and library notices.
      test -f "$out/src/runtime/eval.c"
      test -f "$out/lib/Prelude.hs"
    '')
    (steps.split "microhs-bootstrap.finalize")
    (outputs.copyArtifacts { })
    {
      name = "microhs-bootstrap.relocate";
      tools = [ tools.python ];
      run = ''${tools.python}/bin/python3 -B ${../../build-tools/owned-split-output.py} "$out" "$TVP_ARTIFACT_ROOT" '{}' ${../../../lib/installed-tree.py}'';
    }
    (outputs.strip { paths = [ "bin" ]; })
    (outputs.rpaths {
      paths = [ "bin" ];
      libraries = final.runtime.libraries;
    })
    (outputs.checkPaths { paths = [ "bin" ]; })
  ];
  meta = {
    description = "MicroHs compiler bootstrapped from Hugs and Haskell source";
    homepage = "https://github.com/augustss/MicroHs";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "mhs";
  };
}
