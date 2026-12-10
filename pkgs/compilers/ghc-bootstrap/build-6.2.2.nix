{
  tvp,
  lib,
  base,
  src,
  version,
  microhs,
  cpphs,
  array,
  containers,
  directory,
  oldTime,
  oldLocale,
  happy,
  alex,
  genprimopcode,
  referenceSource,
  referenceRevision,
  referenceHash,
  referencePatches,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  providers = [
    final.array
    final.containers
    final.directory
    final.oldTime
    final.oldLocale
  ];
  sourceRoot = provider: "${provider}/${provider.specification.sourceLayout.moduleDirectory}";
  moduleFlags = lib.concatMapStringsSep " " (p: "-i${sourceRoot p}") providers;
in
{
  pname = "ghc-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    microhs
    cpphs
    array
    containers
    directory
    oldTime
    oldLocale
    happy
    alex
    genprimopcode
    referenceSource
    referenceRevision
    referenceHash
    referencePatches
    patches
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    moduleDirectory = "lib/ghc-bootstrap/compiler";
    nativeLibrary = "lib/ghc-bootstrap/libghchost.a";
    supportDirectory = "lib/ghc-bootstrap";
    inventory = "share/doc/ghc-bootstrap/source-inventory.json";
  };
  buildFeatures = {
    profile = "microhs-hosted-construction-via-c";
    target = "x86_64-linux-lp64";
    compilerIdentity = "GHC-6.2.2";
    hostCompiler = "MicroHs-0.17.0.0";
    bootstrapProcedure = "andreabedini/ghc-bootstrap:ghc622/stage1";
    referenceCompatibility = "upstream-patches-static-interfaces-and-provider-facades";
    bootInterfaces = "pinned-upstream-static-hs-boot";
    importRewriting = false;
    literateSourceTool = "original-GHC-unlit";
    wrappingHostInt = true;
    externalBinaryHaskellSeed = false;
    authoredParsersRegenerated = true;
    targetFacts = "original-configure-and-independent-C-probes";
    interfaceReaderWriter = true;
    viaCBackend = true;
    unregistered = true;
    nativeCodeGenerator = false;
    ghci = false;
    templateHaskell = false;
    targetRuntimeAndLibraries = false;
    nativeGhcFixedPoint = false;
    hostRuntimeControls = "reject-unsupported-GHC-RTS-flags";
    hostCostCentreProfiling = false;
    documentationSources = true;
  };
  environment = {
    tools = [
      final.microhs
      final.cpphs
      final.happy
      final.alex
      final.genprimopcode
      tools.python
      tools.perl
      tools.gnumake
      tools.sed
      tools.grep
      tools.findutils
      tools.diffutils
      tools.patch
      tools.gnutar
      tools.gzip
    ];
    libraries = [ ];
  };
  runtime = {
    compiler = tools.gcc;
    libraries = [ final.microhs ] ++ providers;
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision referenceHash;
    url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/${final.referenceRevision}";
    author = "Andrea Bedini";
    role = "GHC 6.2.2 bootstrap patches, static interfaces, facades and documentation";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-bootstrap.authored-source-inventory" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' --phase inventory
    '')
    (command "ghc-bootstrap.reference-sources" ''
      mkdir bootstrap-reference
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      ${tools.python}/bin/python3 -B ${./reference.py} . \
        --revision '${final.referenceRevision}' --archive-sha256 '${final.referenceHash}' \
        ${lib.concatMapStringsSep " " (name: "--patch ${lib.escapeShellArg name}") final.referencePatches}
      for patch in ${lib.concatMapStringsSep " " lib.escapeShellArg final.referencePatches}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 --no-backup-if-mismatch -p1 < "bootstrap-reference/ghc622/patches/$patch"
      done
    '')
    {
      name = "ghc-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        patch: "${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${patch}"
      ) final.patches;
    }
    (command "ghc-bootstrap.static-compatibility" ''
      mkdir compiler-compatibility
      cp bootstrap-reference/ghc622/hsboot/*.hs-boot compiler-compatibility/
      for module in Array Char Directory Ix List Maybe Monad Ratio; do
        cp "bootstrap-reference/ghc622/shims-h98/$module.hs" compiler-compatibility/
      done
      for module in IO System Time; do
        cp "bootstrap-reference/ghc622/shims/$module.hs" compiler-compatibility/
      done
    '')
    (command "ghc-bootstrap.stage-authored-inputs" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . '${final.version}' --phase stage
    '')
    (command "ghc-bootstrap.real-target-configuration" ''
      ${tools.python}/bin/python3 -B ${./target-config.py} . \
        --cc ${tools.gcc}/bin/gcc --make ${tools.gnumake}/bin/make --shell ${tools.bash}/bin/bash \
        --host-compiler ${final.microhs}/bin/mhs --host-version 0.17.0.0 --prefix "$out" \
        --perl ${tools.perl}/bin/perl --cpp ${tools.gcc}/bin/cpp --cp ${tools.coreutils}/bin/cp \
        --diff ${tools.diffutils}/bin/diff --happy ${final.happy}/bin/happy --alex ${final.alex}/bin/alex \
        --profile unregistered
    '')
    (command "ghc-bootstrap.native-host-helpers" ''
      ${tools.gcc}/bin/gcc -std=gnu89 -O2 -Ighc/includes \
        -c compiler-native/rawSystem.c -o compiler-native/rawSystem.o
      ${tools.binutils}/bin/ar rcs compiler-native/libghchost.a compiler-native/rawSystem.o
      ${tools.gcc}/bin/gcc -std=gnu89 -O2 ghc/utils/unlit/unlit.c -o compiler-native/unlit
    '')
    (command "ghc-bootstrap.regenerate-compiler" ''
      ${tools.python}/bin/python3 -B ${./generate.py} . --cpphs ${final.cpphs}/bin/cpphs \
        --cpp ${tools.gcc}/bin/cpp --happy ${final.happy}/bin/happy --alex ${final.alex}/bin/alex \
        --genprimopcode ${final.genprimopcode}/bin/genprimopcode \
        --unlit "$PWD/compiler-native/unlit"
    '')
    (command "ghc-bootstrap.hosted-compiler" ''
      (cd compiler-prepared
        MHSCPPHS=${final.cpphs}/bin/cpphs ${final.microhs}/bin/mhs -z -a -i -i../compiler-compatibility -i. \
          ${moduleFlags} -i${final.microhs}/lib Main -o../ghc-hosted.c)
      ${tools.gcc}/bin/gcc -std=gnu11 -O2 -fwrapv -D_GNU_SOURCE \
        -I${final.microhs}/src/runtime -I${final.microhs}/src/runtime/unix \
        -I${final.directory}/include/ghc-directory-bootstrap \
        -I${final.oldTime}/include/old-time-bootstrap \
        -include ${./helpers/host-ffi.h} \
        -include ${final.directory}/include/ghc-directory-bootstrap/tvp_ghc_directory.h \
        -include ${final.oldTime}/include/old-time-bootstrap/HsTime.h \
        ${final.microhs}/src/runtime/main.c ${final.microhs}/src/runtime/eval.c ghc-hosted.c \
        compiler-native/libghchost.a \
        ${final.directory}/lib/ghc-directory-bootstrap/libghcdirectory.a \
        ${final.oldTime}/lib/old-time-bootstrap/liboldtime.a -lm -o ghc-hosted
    '')
    (command "ghc-bootstrap.install" ''
      install -Dm755 ghc-hosted "$out/libexec/ghc-bootstrap/ghc-hosted"
      install -Dm755 compiler-native/unlit "$out/lib/ghc-bootstrap/unlit"
      install -d "$out/${final.sourceLayout.moduleDirectory}" "$out/share/doc/ghc-bootstrap" \
        "$out/share/licenses/ghc-bootstrap" "$out/include/ghc-bootstrap" "$out/share/ghc-bootstrap/generated"
      cp -r compiler-prepared/. "$out/${final.sourceLayout.moduleDirectory}/"
      cp -r compiler-compatibility/. "$out/${final.sourceLayout.moduleDirectory}/"
      cp -r ghc/includes/. "$out/include/ghc-bootstrap/"
      cp compiler-native/libghchost.a "$out/${final.sourceLayout.nativeLibrary}"
      cp ${./helpers/host-ffi.h} "$out/include/ghc-bootstrap/tvp-host-ffi.h"
      cp ghc/driver/ghc-usage.txt ghc/driver/ghci-usage.txt "$out/lib/ghc-bootstrap/"
      cp ghc-hosted.c "$out/share/ghc-bootstrap/generated/"
      cp source-inventory.json compiler-source-manifest.json "$out/share/doc/ghc-bootstrap/"
      cp -r reconstruction "$out/share/doc/ghc-bootstrap/source"
      cp ${./README.md} "$out/share/doc/ghc-bootstrap/TVP.md"
      cp bootstrap-reference/README.md "$out/share/doc/ghc-bootstrap/REFERENCE.md"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc-bootstrap/Andrea-Bedini-BSD-3-Clause"
      cp bootstrap-reference/ghc622/README.md "$out/share/doc/ghc-bootstrap/REFERENCE-GHC622.md"
      cp bootstrap-reference/provenance.json "$out/share/doc/ghc-bootstrap/reference-provenance.json"
      cp ghc/LICENSE "$out/share/licenses/ghc-bootstrap/GHC-LICENSE"
      cp libraries/base/LICENSE "$out/share/licenses/ghc-bootstrap/base-LICENSE"
      ${tools.python}/bin/python3 -B ${./install.py} . "$out" \
        --bash ${tools.bash}/bin/bash --perl ${tools.perl}/bin/perl --coreutils ${tools.coreutils} \
        --microhs ${final.microhs} --cpphs ${final.cpphs} \
        --directory ${final.directory} --old-time ${final.oldTime} --old-locale ${final.oldLocale} \
        --array ${final.array} --containers ${final.containers}
    '')
    (steps.split "ghc-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText { paths = [ "share/doc/ghc-bootstrap/source-inventory.json" ]; })
    (outputs.strip {
      paths = [
        "libexec"
        "lib/ghc-bootstrap/unlit"
      ];
    })
    (outputs.rpaths {
      paths = [
        "libexec"
        "lib/ghc-bootstrap/unlit"
      ];
      libraries = [ ];
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
        "libexec"
      ];
    })
  ];
  meta = {
    description = "GHC 6.2.2 source compiler hosted by MicroHs for via-C construction";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc-bootstrap";
  };
}
