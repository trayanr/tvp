# Adapted from Andrea Bedini's ghc622/nix/stage2.nix at the pinned reference;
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
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  hostModules = "${final.ghc}/${final.ghc.specification.sourceLayout.moduleDirectory}";
  h98Top = "${final.haskell98}/${final.haskell98.specification.sourceLayout.topDirectory}";
  rtsHeaders = "${final.rts}/${final.rts.specification.sourceLayout.headerDirectory}";
  baseHeaders = "${final.targetBase}/${final.targetBase.specification.sourceLayout.headerDirectory}";
  cflags = "-std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=602 -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
in
{
  pname = "ghc-native-bootstrap";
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
    nativeExecutable = "libexec/ghc-native-bootstrap/ghc";
    topDirectory = "lib/ghc-native-bootstrap";
    compilerModuleDirectory = "lib/ghc-native-bootstrap/compiler";
    moduleOrder = "share/doc/ghc-native-bootstrap/module-order.tsv";
    sourceInventory = "share/doc/ghc-native-bootstrap/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "native-vanilla-unregisterised-construction";
    bootstrapStage = 2;
    target = "x86_64-linux-lp64";
    bootstrapProcedure = "andreabedini/ghc-bootstrap:ghc622/stage2";
    compiledModules = 220;
    originalNativeCompilerSources = true;
    authoredParsersRegenerated = true;
    packedGhcLexer = true;
    primitiveMetadataIncludes = 10;
    nativeExecutable = true;
    interfaceReaderWriter = true;
    viaCBackend = true;
    nativeRuntimeAndLibraries = true;
    hostedCompilerStackEntries = 50000000;
    hostedCompilerMaxJobs = 8;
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
      tools.patch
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
      final.ghc
      final.targetBase
      final.haskell98
      final.rts
      final.gmp
    ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision referenceHash;
    author = "Andrea Bedini";
    role = "GHC6.2.2 native compiler source procedure, parser adaptation and source-owned order";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-native-bootstrap.authored-inputs" ''
      test "$(cat ghc/VERSION)" = 'The Glasgow Haskell Compiler, version 6.2.2'
      find ghc/compiler -type f -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      sha256sum ghc/LICENSE >> source-inputs.sha256
      mkdir bootstrap-reference
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc622/nix/stage2.nix \
        bootstrap-reference/build/order-6.2.2.txt \
        bootstrap-reference/ghc622/tools/fix-generated-parsers.sh \
        bootstrap-reference/ghc622/stage2/fixups/parser/Ctype.lhs.patch \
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
      # This exact upstream fix only makes Latin1 comments readable by the
      # UTF-8 hosted compiler; native compiler expressions remain original.
      (cd ghc/compiler
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 \
          < ../../bootstrap-reference/ghc622/stage2/fixups/parser/Ctype.lhs.patch)
    '')
    (command "ghc-native-bootstrap.regenerate-inputs" ''
      # Config is the already-measured original Makefile field set, not the
      # MicroHs-adapted compiler source tree. Rebind the actual booter and
      # installed driver layout, retaining real target and declared tool facts.
      cp ${hostModules}/Config.hs host-Config.hs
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
        host-Config.hs > ghc/compiler/main/Config.hs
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
    (command "ghc-native-bootstrap.source-order" ''
      # The original no-GHCi/no-NCG compiler directories. Keep complete source
      # inventory and original authored SOURCE boot interfaces in these dirs.
      printf '%s\n' utils basicTypes types hsSyn prelude rename typecheck deSugar coreSyn \
        specialise simplCore stranal stgSyn simplStg codeGen absCSyn main \
        profiling parser cprAnalysis compMan ndpFlatten > compiler-directories.txt
      : > source-modules.tsv
      while IFS= read -r directory; do
        for source in ghc/compiler/"$directory"/*.hs ghc/compiler/"$directory"/*.lhs; do
          test -f "$source" || continue
          name=''${source##*/}; name=''${name%.hs}; name=''${name%.lhs}
          case "$name" in HsGeneric|DsMeta|TcSplice|Convert) continue ;; esac
          printf '%s\t%s\n' "$name" "''${source#ghc/compiler/}" >> source-modules.tsv
        done
      done < compiler-directories.txt
      test "$(wc -l < source-modules.tsv)" = 220
      cut -f1 source-modules.tsv | sort > source-module-names.txt
      test "$(sort -u source-module-names.txt | wc -l)" = 220
      # The pinned broad order has235 names. Native source selection removes
      # bytecode/GHCi modules; Config is generated, and HsVersions.h adds the
      # otherwise-hidden Constants -> FastString dependency.
      test "$(wc -l < bootstrap-reference/build/order-6.2.2.txt)" = 235
      printf '%s\n' Config PrimPacked FastString Constants > module-order.names
      while IFS= read -r name; do
        case "$name" in Config|PrimPacked|FastString|Constants) continue ;; esac
        if ${tools.grep}/bin/grep -Fxq "$name" source-module-names.txt; then
          printf '%s\n' "$name" >> module-order.names
        fi
      done < bootstrap-reference/build/order-6.2.2.txt
      test "$(wc -l < module-order.names)" = 220
      sort module-order.names > ordered-module-names.txt
      ${tools.diffutils}/bin/cmp source-module-names.txt ordered-module-names.txt
      : > module-order.tsv
      while IFS= read -r name; do
        ${tools.grep}/bin/grep -E "^$name"$'\t' source-modules.tsv >> module-order.tsv
      done < module-order.names
    '')
    (command "ghc-native-bootstrap.compile-modules" ''
      mkdir compiler-logs compiler-tmp
      cat > compile-module.sh <<'EOF'
      set -euo pipefail
      module=$1
      source=$2
      module_started=$SECONDS
      top=${h98Top}
      stem=''${source%.*}
      export TMPDIR="$PWD/../../compiler-tmp/$module"
      mkdir -p "$TMPDIR"
      log="../../compiler-logs/$module.log"
      idirs=()
      while IFS= read -r directory; do idirs+=("-i$directory"); done < ../../compiler-directories.txt
      opt=-O
      extra=()
      case "$source" in
        parser/Parser.hs) opt=-Onot; extra+=(-fno-warn-incomplete-patterns -fvia-C) ;;
        main/ParsePkgConf.hs) extra+=(-fno-warn-incomplete-patterns) ;;
        utils/Binary.hs) extra+=(-funbox-strict-fields) ;;
        parser/Lexer.hs) extra+=(-funbox-strict-fields) ;;
        prelude/PrimOp.lhs) extra+=(-no-recomp) ;;
        prelude/PrelRules.lhs|utils/Panic.lhs) extra+=(-fvia-C) ;;
        compMan/CompManager.lhs|main/CmdLineOpts.lhs|main/DriverFlags.hs|main/DriverMkDepend.hs|main/DriverPipeline.hs|main/DriverState.hs|main/DriverUtil.hs|main/Finder.lhs|main/SysTools.lhs) extra+=(-fno-cse) ;;
      esac
      if ! ${final.ghc}/bin/ghc-bootstrap +RTS -K50M -RTS -B"$top" -v1 -C -cpp -fglasgow-exts \
        -I. -IcodeGen -InativeGen -Iparser -DOMIT_NATIVE_CODEGEN \
        '-#include' '"hschooks.h"' -recomp "''${idirs[@]}" "$opt" "''${extra[@]}" \
        -o "$stem.hc" -ohi "$stem.hi" "$source" > "$log" 2>&1; then
        cat "$log" >&2
        exit 1
      fi
      test -s "$stem.hi"
      test -s "$stem.hc"
      if ! ${final.ghc}/bin/ghc-bootstrap +RTS -K50M -RTS -B"$top" --show-iface "$stem.hi" >> "$log" 2>&1; then
        cat "$log" >&2
        exit 1
      fi
      printf 'native GHC %s: interface and emitted C produced (%ss elapsed)\n' \
        "$module" "$((SECONDS - module_started))"
      EOF
      (
        cd ghc/compiler
        idirs=()
        while IFS= read -r directory; do idirs+=("-i$directory"); done < ../../compiler-directories.txt
        sources=()
        printf 'SHELL := %s\n.DELETE_ON_ERROR:\n.PHONY: all\nall:' '${tools.bash}/bin/bash' > ../../compiler-modules.mk
        while IFS=$'\t' read -r module source; do
          sources+=("$source")
          stem=''${source%.*}
          printf ' %s.hi' "$stem" >> ../../compiler-modules.mk
        done < ../../module-order.tsv
        printf '\n\n' >> ../../compiler-modules.mk
        while IFS=$'\t' read -r module source; do
          # Make releases the interface prerequisite only after compilation
          # and --show-iface have both succeeded, not when the file appears.
          printf '%s.hi: %s\n\t%s ../../compile-module.sh %s %s\n\n' \
            "''${source%.*}" "$source" '${tools.bash}/bin/bash' "$module" "$source" >> ../../compiler-modules.mk
        done < ../../module-order.tsv
        # Use the original driver's CPP-aware imports and SOURCE boot rules;
        # -osuf hi makes its dependency targets the interfaces Make builds.
        export TMPDIR="$PWD/../../compiler-tmp/dependencies"
        mkdir -p "$TMPDIR"
        ${final.ghc}/bin/ghc-bootstrap +RTS -K50M -RTS -B${h98Top} -M -osuf hi -cpp -fglasgow-exts \
          -I. -IcodeGen -InativeGen -Iparser -DOMIT_NATIVE_CODEGEN "''${idirs[@]}" \
          -optdep-f -optdep../../compiler-modules.mk "''${sources[@]}"
        jobs=$NIX_BUILD_CORES
        if (( jobs == 0 || jobs > ${toString final.buildFeatures.hostedCompilerMaxJobs} )); then
          jobs=${toString final.buildFeatures.hostedCompilerMaxJobs}
        fi
        ${tools.gnumake}/bin/make -rR -f ../../compiler-modules.mk -j"$jobs" all
      )
    '')
    (command "ghc-native-bootstrap.native-compiler" ''
      mkdir compiler-objects
      printf 'all: ghc-native\n\n' > native-build.mk
      : > compiler-objects.list
      while IFS=$'\t' read -r module source; do
        hc="ghc/compiler/''${source%.*}.hc"
        object="compiler-objects/$module.o"
        printf '%s\n' "$object" >> compiler-objects.list
        printf '%s: %s\n\t%s %s -I%s -Ighc/compiler/parser -Ighc/compiler -I%s -include %s/Stg.h -c -x c $< -o $@\n\n' \
          "$object" "$hc" '${final.runtime.compiler}/bin/gcc' '${cflags}' \
          '${rtsHeaders}' '${baseHeaders}' '${rtsHeaders}' >> native-build.mk
      done < module-order.tsv
      for pair in hschooks:parser/hschooks.c rawSystem:cbits/rawSystem.c; do
        object="compiler-objects/c_''${pair%%:*}.o"
        printf '%s\n' "$object" >> compiler-objects.list
        printf '%s: ghc/compiler/%s\n\t%s %s -I%s -Ighc/compiler/parser -Ighc/compiler -I%s -c $< -o $@\n\n' \
          "$object" "''${pair#*:}" '${final.runtime.compiler}/bin/gcc' '${cflags}' \
          '${rtsHeaders}' '${baseHeaders}' >> native-build.mk
      done
      printf 'ghc-native:' >> native-build.mk
      while IFS= read -r object; do printf ' %s' "$object" >> native-build.mk; done < compiler-objects.list
      printf '\n\t%s -no-pie -o $@ $^' '${final.runtime.compiler}/bin/gcc' >> native-build.mk
      while IFS= read -r root; do printf ' %s' "$root" >> native-build.mk; done < ${final.targetBase}/${final.targetBase.specification.sourceLayout.linkOptions}
      printf ' -Wl,--start-group %s %s %s %s -Wl,--end-group -L%s/lib -Wl,-rpath,%s/lib -lgmp -lm -ldl\n' \
        '${final.haskell98}/${final.haskell98.specification.sourceLayout.archive}' \
        '${final.targetBase}/${final.targetBase.specification.sourceLayout.archive}' \
        '${final.targetBase}/${final.targetBase.specification.sourceLayout.cbitsArchive}' \
        '${final.rts}/${final.rts.specification.sourceLayout.archive}' '${final.gmp}' '${final.gmp}' >> native-build.mk
      ${tools.gnumake}/bin/make -f native-build.mk -j"$NIX_BUILD_CORES" all
      test "$(wc -l < compiler-objects.list)" = 222
      test -s ghc-native
    '')
    (command "ghc-native-bootstrap.install" ''
      install -Dm755 ghc-native "$out/${final.sourceLayout.nativeExecutable}"
      install -d "$out/${final.sourceLayout.topDirectory}/libraries" \
        "$out/share/doc/ghc-native-bootstrap" "$out/share/licenses/ghc-native-bootstrap"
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
        host-Config.hs compiler-modules.mk native-build.mk "$out/share/doc/ghc-native-bootstrap/"
      cp ${./README.md} "$out/share/doc/ghc-native-bootstrap/TVP.md"
      cp bootstrap-reference/ghc622/nix/stage2.nix "$out/share/doc/ghc-native-bootstrap/REFERENCE-stage2.nix"
      cp bootstrap-reference/ghc622/tools/fix-generated-parsers.sh \
        bootstrap-reference/ghc622/stage2/fixups/parser/Ctype.lhs.patch "$out/share/doc/ghc-native-bootstrap/"
      cp ghc/LICENSE "$out/share/licenses/ghc-native-bootstrap/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc-native-bootstrap/Andrea-Bedini-BSD-3-Clause"
    '')
    (steps.split "ghc-native-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (steps.command
      {
        environment = final.environment;
        cwd = ".";
      }
      "ghc-native-bootstrap.installed-driver"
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
    description = "Original GHC6.2.2 compiler compiled to a native vanilla unregisterised construction executable";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
