# Adapted from Andrea Bedini's ghc622/nix/native.nix and stage2.nix;
# bootstrap/haskell/COPYING.ghc-bootstrap retains the BSD-3-Clause license.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  targetBase,
  haskell98,
  rts,
  gmp,
  happy,
  alex,
  genprimopcode,
  cpphs,
  referenceSource,
  referenceRevision,
  referenceHash,
  bootstrapStage ? 3,
  documentation ? ./stage3/README.md,
}:
final:
assert builtins.elem bootstrapStage [
  3
  4
  5
];
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  compilerModules = "${final.ghc}/${final.ghc.specification.sourceLayout.compilerModuleDirectory}";
  h98Top = "${final.haskell98}/${final.haskell98.specification.sourceLayout.topDirectory}";
  rtsHeaders = "${final.rts}/${final.rts.specification.sourceLayout.headerDirectory}";
  baseHeaders = "${final.targetBase}/${final.targetBase.specification.sourceLayout.headerDirectory}";
  cflags = "-std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=602 -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
  bootstrap = import ../ghc/bootstrap-6.2.2-steps.nix {
    inherit
      tools
      h98Top
      rtsHeaders
      baseHeaders
      cflags
      ;
    inherit (final)
      targetBase
      haskell98
      rts
      gmp
      ;
    compiler = "${final.ghc}/bin/ghc";
    cc = "${final.runtime.compiler}/bin/gcc";
  };
in
{
  pname = "ghc-self-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    targetBase
    haskell98
    rts
    gmp
    happy
    alex
    genprimopcode
    cpphs
    referenceSource
    referenceRevision
    referenceHash
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    executable = "bin/ghc";
    nativeExecutable = "libexec/ghc-self-bootstrap/ghc";
    topDirectory = "lib/ghc-self-bootstrap";
    compilerModuleDirectory = "lib/ghc-self-bootstrap/compiler";
    moduleOrder = "share/doc/ghc-self-bootstrap/module-order.tsv";
    sourceInventory = "share/doc/ghc-self-bootstrap/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "native-self-rebuild-vanilla-unregisterised-construction";
    inherit bootstrapStage;
    nativeSelfRebuild = true;
    target = "x86_64-linux-lp64";
    bootstrapProcedure = "andreabedini/ghc-bootstrap:ghc622/native-stage${toString bootstrapStage}";
    compiledModules = 220;
    originalNativeCompilerSources = true;
    authoredParsersRegenerated = true;
    packedGhcLexer = true;
    primitiveMetadataIncludes = 10;
    nativeExecutable = true;
    interfaceReaderWriter = true;
    viaCBackend = true;
    nativeRuntimeAndLibraries = true;
    nativeCompilerStackBytes = 50000000;
    gmpCompatibility = "6.1.2-pre-lazy-zero-limbs";
    nativeGhcFixedPoint = false;
    originalConfigureInstallation = false;
    nativeCodeGenerator = false;
    ghci = false;
    templateHaskell = false;
    profilingWay = false;
    threadedWay = false;
    debugWay = false;
    tickyWay = false;
    pvmParallelWay = false;
    granSimWay = false;
    haddockDocumentation = false;
    externalBinaryHaskellSeed = false;
  };
  environment = {
    tools = [
      final.ghc
      final.happy
      final.alex
      final.genprimopcode
      final.cpphs
      tools.gnumake
      tools.gnutar
      tools.gzip
      tools.binutils
      tools.diffutils
      tools.grep
      tools.sed
      tools.findutils
    ];
    libraries = [
      final.targetBase
      final.haskell98
      final.rts
      final.gmp
    ];
  };
  runtime = {
    compiler = tools.gcc;
    libraries = [
      final.targetBase
      final.haskell98
      final.rts
      final.gmp
    ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision referenceHash;
    author = "Andrea Bedini";
    role = "GHC6.2.2 native self-rebuild procedure, parser adaptation and source-owned order";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-self-bootstrap.authored-inputs" ''
      test "$(cat ghc/VERSION)" = 'The Glasgow Haskell Compiler, version 6.2.2'
      find ghc/compiler -type f -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      sha256sum ghc/LICENSE >> source-inputs.sha256
      mkdir bootstrap-reference
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc622/nix/native.nix \
        bootstrap-reference/ghc622/nix/stage2.nix \
        bootstrap-reference/build/order-6.2.2.txt \
        bootstrap-reference/ghc622/tools/fix-generated-parsers.sh \
        bootstrap-reference/LICENSE > reference-inputs.sha256
      find ghc/compiler -type f \( -name '*.hi' -o -name '*.hc' -o -name '*.o' \) -delete
      rm -f ghc/compiler/main/Config.hs ghc/compiler/main/ParsePkgConf.hs \
        ghc/compiler/parser/Parser.hs ghc/compiler/parser/ParserCore.hs \
        ghc/compiler/parser/Lexer.hs ghc/compiler/prelude/primops.txt \
        ghc/compiler/primop-*.hs-incl
      cp -r ${rtsHeaders}/. ghc/includes/
      chmod -R u+w ghc/includes
      sha256sum ghc/includes/config.h ghc/includes/DerivedConstants.h \
        ghc/includes/NativeDefs.h ghc/includes/gmp.h > configured-inputs.sha256
      ${tools.diffutils}/bin/cmp ${final.gmp}/include/gmp.h ghc/includes/gmp.h
    '')
    (command "ghc-self-bootstrap.regenerate-inputs" ''
      # Reuse the native provider's measured original Config field set.
      # Rebind the declared tool and installed layout, retaining real target
      # facts while rebuilding all compiler modules from the source bundle.
      cp ${compilerModules}/main/Config.hs bootstrap-Config.hs
      ${tools.sed}/bin/sed \
        -e 's/^cBooterVersion[[:space:]]*=.*/cBooterVersion = "6.2.2"/' \
        -e 's@^cGCC[[:space:]]*=.*@cGCC = "${final.runtime.compiler}/bin/gcc"@' \
        -e 's/^cPROJECT_DIR[[:space:]]*=.*/cPROJECT_DIR = ""/' \
        -e 's/^cGHC_DRIVER_DIR_REL[[:space:]]*=.*/cGHC_DRIVER_DIR_REL = ""/' \
        -e 's/^cGHC_TOUCHY_DIR_REL[[:space:]]*=.*/cGHC_TOUCHY_DIR_REL = ""/' \
        -e 's/^cGHC_UNLIT_DIR_REL[[:space:]]*=.*/cGHC_UNLIT_DIR_REL = ""/' \
        -e 's/^cGHC_MANGLER_DIR_REL[[:space:]]*=.*/cGHC_MANGLER_DIR_REL = ""/' \
        -e 's/^cGHC_SPLIT_DIR_REL[[:space:]]*=.*/cGHC_SPLIT_DIR_REL = ""/' \
        -e 's/^cGHC_SYSMAN_PGM[[:space:]]*=.*/cGHC_SYSMAN_PGM = ""/' \
        -e 's/^cGHC_SYSMAN_DIR_REL[[:space:]]*=.*/cGHC_SYSMAN_DIR_REL = ""/' \
        bootstrap-Config.hs > ghc/compiler/main/Config.hs
      ${tools.grep}/bin/grep -Fx 'cBooterVersion = "6.2.2"' ghc/compiler/main/Config.hs
      ${tools.grep}/bin/grep -Fx 'cGhcUnregisterised = "YES"' ghc/compiler/main/Config.hs
      ${tools.grep}/bin/grep -Fx 'cGhcWithNativeCodeGen = "NO"' ghc/compiler/main/Config.hs
      for grammar in main/ParsePkgConf parser/ParserCore parser/Parser; do
        ${final.happy}/bin/happy -o"ghc/compiler/$grammar.hs" "ghc/compiler/$grammar.y"
        ${tools.bash}/bin/bash bootstrap-reference/ghc622/tools/fix-generated-parsers.sh "ghc/compiler/$grammar.hs"
      done
      ${final.alex}/bin/alex --ghc --outfile=ghc/compiler/parser/Lexer.hs ghc/compiler/parser/Lexer.x
      ${final.cpphs}/bin/cpphs --noline --strip -DNO_REGS=1 -DUSE_MINIINTERPRETER=1 \
        -Ighc/includes ghc/compiler/prelude/primops.txt.pp -Oghc/compiler/prelude/primops.txt
      for pair in data-decl:data-decl primop-tag:tag primop-list:list \
        has-side-effects:has-side-effects out-of-line:out-of-line \
        commutable:commutable needs-wrapper:needs-wrapper can-fail:can-fail \
        strictness:strictness primop-primop-info:primop-info; do
        ${final.genprimopcode}/bin/genprimopcode --"''${pair%%:*}" \
          < ghc/compiler/prelude/primops.txt > "ghc/compiler/primop-''${pair##*:}.hs-incl"
      done
      sha256sum ghc/compiler/main/Config.hs ghc/compiler/main/ParsePkgConf.hs \
        ghc/compiler/parser/ParserCore.hs ghc/compiler/parser/Parser.hs \
        ghc/compiler/parser/Lexer.hs ghc/compiler/prelude/primops.txt \
        ghc/compiler/primop-*.hs-incl > generated-inputs.sha256
    '')
    (command "ghc-self-bootstrap.source-order" bootstrap.sourceOrder)
    (command "ghc-self-bootstrap.compile-modules" bootstrap.compileModules)
    (command "ghc-self-bootstrap.native-compiler" bootstrap.nativeCompiler)
    (command "ghc-self-bootstrap.install" ''
      install -Dm755 ghc-native "$out/${final.sourceLayout.nativeExecutable}"
      install -d "$out/${final.sourceLayout.topDirectory}/libraries" \
        "$out/share/doc/ghc-self-bootstrap" "$out/share/licenses/ghc-self-bootstrap"
      cp -r ghc/compiler "$out/${final.sourceLayout.compilerModuleDirectory}"
      cp ${h98Top}/package.conf "$out/${final.sourceLayout.topDirectory}/package.conf"
      for name in includes rts unlit ghc-usage.txt ghci-usage.txt; do
        ln -s "${h98Top}/$name" "$out/${final.sourceLayout.topDirectory}/$name"
      done
      for name in base haskell98; do
        ln -s "${h98Top}/libraries/$name" "$out/${final.sourceLayout.topDirectory}/libraries/$name"
      done
      cp module-order.tsv source-modules.tsv compiler-directories.txt compiler-objects.list \
        source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 generated-inputs.sha256 \
        bootstrap-Config.hs compiler-modules.mk native-build.mk "$out/share/doc/ghc-self-bootstrap/"
      cp ${documentation} "$out/share/doc/ghc-self-bootstrap/TVP.md"
      cp bootstrap-reference/ghc622/nix/native.nix "$out/share/doc/ghc-self-bootstrap/REFERENCE-native.nix"
      cp bootstrap-reference/ghc622/nix/stage2.nix "$out/share/doc/ghc-self-bootstrap/REFERENCE-stage2.nix"
      cp bootstrap-reference/ghc622/tools/fix-generated-parsers.sh "$out/share/doc/ghc-self-bootstrap/"
      cp ghc/LICENSE "$out/share/licenses/ghc-self-bootstrap/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc-self-bootstrap/Andrea-Bedini-BSD-3-Clause"
    '')
    (steps.split "ghc-self-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (steps.command
      {
        environment = final.environment;
        cwd = ".";
      }
      "ghc-self-bootstrap.installed-driver"
      ''
        install -d "$out/bin"
        cat > "$out/${final.sourceLayout.executable}" <<EOF
        #!${tools.bash}/bin/bash
        export PATH="${tools.coreutils}/bin\''${PATH:+:\$PATH}"
        exec "$out/${final.sourceLayout.nativeExecutable}" "-B$out/${final.sourceLayout.topDirectory}" "\$@"
        EOF
        chmod +x "$out/${final.sourceLayout.executable}"
      ''
    )
    (outputs.rpaths {
      paths = [ "libexec" ];
      libraries = [ final.gmp ];
    })
    (outputs.checkPaths {
      elfKinds = [ "runtime" ];
      paths = [
        "bin"
        "lib"
        "libexec"
      ];
    })
  ];
  meta = {
    description = "Original GHC6.2.2 compiler rebuilt by the qualified native GHC6.2.2 compiler";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
