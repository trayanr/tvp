# Complete GHC6.12.3 procedure adapted from Andrea Bedini's ghc612/default.nix
# and common/regen-parsers.sh at 5ae701d7bc208637aee225dfd11d606718cf218c.
# Attribution/license: bootstrap/haskell. This era owns configure/ghc.mk/install.
{
  tvp,
  lib,
  base,
  src,
  version,
  bootGhc,
  happy,
  alex,
  gmp,
  ncurses,
  bfd,
  referenceSource,
  referenceRevision,
  sourcePatches ? [
    ./patches/6.12.3/0001-modern-gnu-toolchain.patch
    ./patches/6.12.3/0002-declared-process-shell.patch
    ./patches/6.12.3/0003-complete-original-build.patch
    ./patches/6.12.3/0004-debug-runtime-stack-register.patch
    ./patches/6.12.3/0005-declared-bfd-debugging.patch
    ./patches/6.12.3/0006-shared-provider-linkage.patch
    ./patches/6.12.3/0007-fork-child-task-synchronization.patch
    ./patches/6.12.3/0008-profiled-compiler-prerequisites.patch
    ./patches/6.12.3/0009-integer-simple-shared-symbols.patch
    ./patches/6.12.3/0010-eventlog-thread-id-and-gc-start.patch
    ./patches/6.12.3/0011-cmm-way-suffixes.patch
  ],
  profile ? "registered",
  integerLibrary ? "integer-gmp",
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  profiledCompiler = final.profile == "profiled-compiler";
  usesGmp = final.integerLibrary == "integer-gmp";
  yesNo = value: if value then "YES" else "NO";
  # PIC/non-PIE belong to the owning driver branches: dyn ways must retain PIC.
  cflags = "-std=gnu89 -fwrapv -fno-strict-aliasing -D_GNU_SOURCE -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
  hcflags = "-optc-std=gnu89 -optc-fwrapv -optc-fno-strict-aliasing -optc-D_GNU_SOURCE -optc-Wno-error=implicit-function-declaration -optc-Wno-error=implicit-int -optc-Wno-error=int-conversion -optc-Wno-error=incompatible-pointer-types";
  includeFlags = lib.concatMapStringsSep " " (p: "-I${p}/include") final.environment.libraries;
  libraryFlags = lib.concatMapStringsSep " " (
    p: "-L${p}/lib -Wl,-rpath,${p}/lib"
  ) final.runtime.libraries;
  runtimePath = lib.concatStringsSep ":" (
    map (p: "${p}/bin") [
      final.runtime.shell
      final.runtime.coreutils
      final.runtime.compiler
      final.runtime.binutils
      final.runtime.perl
      final.runtime.gawk
      final.runtime.grep
      final.runtime.sed
      final.runtime.diffutils
    ]
  );
in
assert builtins.elem profile [
  "registered"
  "profiled-compiler"
];
assert builtins.elem integerLibrary [
  "integer-gmp"
  "integer-simple"
];
{
  pname = "ghc";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    bootGhc
    happy
    alex
    gmp
    ncurses
    bfd
    referenceSource
    referenceRevision
    sourcePatches
    profile
    integerLibrary
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.12.3";
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-6.12.3";
    nativeExecutable = "lib/ghc-6.12.3/ghc";
    nativePackageManager = "lib/ghc-6.12.3/ghc-pkg";
    packageDatabase = "lib/ghc-6.12.3/package.conf.d";
    headerDirectory = "lib/ghc-6.12.3/include";
    hsc2hs = "bin/hsc2hs";
    hsc2hsTemplate = "lib/ghc-6.12.3/template-hsc.h";
    haddock = "bin/haddock";
    haddockDataDirectory = "lib/ghc-6.12.3";
    hpc = "bin/hpc";
    buildLogs = "share/doc/ghc/build-logs";
    sourceComparisonDirectory = "share/doc/ghc/source-comparison";
  };
  buildFeatures = {
    inherit (final) profile integerLibrary;
    registered = true;
    unregisterised = false;
    originalConfigureInstallation = true;
    nativeCompilerStages = 2;
    viaCBackend = true;
    nativeCodeGenerator = true;
    ghci = !profiledCompiler;
    interpreter = !profiledCompiler;
    debugger = !profiledCompiler;
    templateHaskell = !profiledCompiler;
    interpreterRestriction = "Profiled compiler only: ByteCodeItbls.lhs:322-396 constructs normal info tables without the StgProfInfo fields required by includes/rts/storage/InfoTables.h under PROFILING; Linker.lhs:274-278 requires normal objects. GHCi, Template Haskell execution and the interactive debugger remain in the default registered compiler.";
    smp = true;
    splitObjects = true;
    unix = true;
    haskeline = true;
    terminalLibrary = final.ncurses.specification.installedInterface.libName;
    installedHelperLibraries = true;
    hiddenHelperLibraries = [ "ghc-binary" ];
    profiling = true;
    threadedProfiling = true;
    threadedProfilingSmp = false;
    threadedProfilingRestriction = "RtsFlags.c:960-977 explicitly restricts PROFILING to -N1. Ordinary threaded programs retain multiple capabilities; profiled programs and the profiled compiler retain -threaded at -N1.";
    debug = true;
    ticky = true;
    tickyRestriction = "StaticFlagParser.hs:118-120 makes -ticky imply -debug in this era; debug RTS ways supply the counters, rather than GHC6.10's separate t/debug_t ways.";
    libraryWays = [
      "v"
      "p"
      "dyn"
    ];
    runtimeWays = [
      "v"
      "p"
      "dyn"
      "l"
      "debug"
      "debug_p"
      "thr"
      "thr_p"
      "thr_l"
      "thr_debug"
      "thr_debug_p"
      "debug_dyn"
      "thr_dyn"
      "thr_debug_dyn"
    ];
    rtsWays = final.buildFeatures.runtimeWays;
    compilerProfiling = profiledCompiler;
    compilerThreading = true;
    dynamicHaskellLibraries = true;
    sharedLibraries = true;
    eventlog = true;
    eventLogging = true;
    dynamicInterpreterRestriction = "Linker.lhs:530-541 rejects loading dyn objects into the statically linked GHCi; users retain normal GHCi object loading and -dynamic executables/libraries.";
    parallelArrays = true;
    dataParallelHaskell = true;
    dphBackends = [
      "sequential"
      "parallel"
    ];
    bundledLibffi = "3.0.8";
    bfdDebugging = true;
    haddock = true;
    haddockVersion = "2.6.1";
    libraryDocumentation = true;
    sourceColouring = false;
    sourceColouringRestriction = "HsColour source-rendered Haddock requires native HsColour, tracked on #582; ordinary Haddock and library HTML remain enabled.";
    papi = false;
    papiRestriction = "GhcRtsWithPapi requires the native PAPI provider tracked on #581.";
    gtk2FrontPanel = false;
    gtk2FrontPanelRestriction = "GhcRtsWithFrontPanel needs the GTK2/Glade ABI, tracked on #579.";
    renderedDocumentation = false;
    renderedDocumentationRestriction = "DocBook HTML/PS/PDF needs native DocBook DTD/XSL and TeX/dblatex providers (#514/#515/#516); authored manuals are installed, and Haddock library HTML is enabled separately.";
    externalBinaryHaskellSeed = false;
    enabledPackages = [
      "ghc-prim"
      final.integerLibrary
      "base"
      "filepath"
      "array"
      "bytestring"
      "containers"
      "unix"
      "old-locale"
      "old-time"
      "time"
      "directory"
      "process"
      "random"
      "extensible-exceptions"
      "haskell98"
      "hpc"
      "pretty"
      "syb"
      "template-haskell"
      "Cabal"
      "ghc-binary"
      "bin-package-db"
      "mtl"
      "utf8-string"
      "terminfo"
      "haskeline"
      "dph-base"
      "dph-prim-interface"
      "dph-prim-seq"
      "dph-prim-par"
      "dph-seq"
      "dph-par"
      "ghc"
      "rts"
      "ffi"
    ];
    compatibilityPackages = [ "base-3.0.3.2" ];
    outstandingPackages = [ ];
    generatedSources = [
      "compiler/cmm/CmmLex.hs"
      "compiler/cmm/CmmParse.hs"
      "compiler/parser/Lexer.hs"
      "compiler/parser/Parser.hs"
      "compiler/parser/ParserCore.hs"
      "utils/genprimopcode/Lexer.hs"
      "utils/genprimopcode/Parser.hs"
      "utils/hpc/HpcParser.hs"
      "utils/haddock/src/Haddock/Interface/Parse.hs"
      "utils/haddock/src/Haddock/Interface/Lex.hs"
    ];
  };
  installedInterface = {
    compilerLibrary = true;
    developmentInterfaces = true;
    inherit (final.buildFeatures) enabledPackages;
    packageRuntimeLibraries = {
      rts = [ final.bfd ] ++ final.bfd.development.libraries;
      terminfo = [ final.ncurses ];
    }
    // lib.optionalAttrs usesGmp { integer-gmp = [ final.gmp ]; };
  };
  environment = {
    tools = [
      final.bootGhc
      final.happy
      final.alex
      tools.perl
      tools.gnumake
      tools.gawk
      tools.gnutar
      tools.gzip
      tools.bzip2
      tools.patch
      tools.grep
      tools.sed
      tools.findutils
      tools.diffutils
      tools.binutils
    ];
    libraries = [
      final.gmp
      final.ncurses
      final.bfd
    ]
    ++ final.bfd.development.libraries;
  };
  runtime = {
    compiler = tools.gcc;
    binutils = tools.binutils;
    perl = tools.perl;
    coreutils = tools.coreutils;
    gawk = tools.gawk;
    grep = tools.grep;
    sed = tools.sed;
    diffutils = tools.diffutils;
    shell = tools.bash;
    libraries =
      (lib.optional usesGmp final.gmp)
      ++ [
        final.ncurses
        final.bfd
      ]
      ++ final.bfd.development.libraries;
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision;
    author = "Andrea Bedini";
    role = "GHC6.12 original configure/ghc.mk/install and authored parser regeneration procedure";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      test -s compiler/parser/Parser.y.pp.source
      test -s libraries/integer-simple/integer-simple.cabal
      test -s libraries/dph/dph-common/dph-common.cabal
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir bootstrap-reference shipped compiler-tmp build-logs
      export TMPDIR="$PWD/compiler-tmp"
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc612/default.nix bootstrap-reference/common/regen-parsers.sh \
        bootstrap-reference/common/cmp-regenerated.sh bootstrap-reference/LICENSE > reference-inputs.sha256
      for patch in ${lib.concatMapStringsSep " " (p: "${p}") final.sourcePatches}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      ${tools.sed}/bin/sed -i 's|@TVP_BASH@|${final.runtime.shell}/bin/bash|g' \
        libraries/process/System/Process/Internals.hs libraries/unix/cbits/execvpe.c \
        libraries/Cabal/Distribution/Simple/Program/Script.hs
      if ${tools.grep}/bin/grep -F '@TVP_BASH@' libraries/process/System/Process/Internals.hs \
        libraries/unix/cbits/execvpe.c libraries/Cabal/Distribution/Simple/Program/Script.hs; then exit 1; fi
      SHIPPED="$PWD/shipped" ${final.runtime.shell}/bin/bash bootstrap-reference/common/regen-parsers.sh
      # The reference helper does not scan Haddock; restore its grammars too.
      for grammar in utils/haddock/src/Haddock/Interface/Parse.y utils/haddock/src/Haddock/Interface/Lex.x; do
        generated="''${grammar%.*}.hs"
        mkdir -p "shipped/''${generated%/*}"
        mv "$generated" "shipped/$generated"
        mv "$grammar.source" "$grammar"
      done
      test "$(find shipped -type f | wc -l)" = 10
      for generated in ${lib.concatStringsSep " " final.buildFeatures.generatedSources}; do
        test -s "shipped/$generated"
        test ! -f "$generated"
      done
      find compiler libraries utils rts includes -type f \
        \( -name '*.o' -o -name '*.hi' -o -name '*.p_o' -o -name '*.p_hi' -o -name '*.dyn_o' -o -name '*.dyn_hi' -o -name '*.a' -o -name '*.hc' \) -delete
      find . -type f \( -name config.cache -o -name config.status -o -name package-data.mk -o -name inplace-pkg-config -o -name setup-config \) -delete
      # integer-gmp's Cabal configure must rediscover the declared GMP provider.
      # The source release also carries a pre-generated gmp/config.mk.
      rm -f compiler/main/Config.hs compiler/primop-*.hs-incl includes/DerivedConstants.h \
        includes/GHCConstants.h includes/ghcautoconf.h includes/ghcplatform.h rts/AutoApply*.cmm \
        libraries/integer-gmp/gmp/config.mk
      find compiler libraries utils -type f -name '*.hsc' | sort > hsc-inputs.txt
      while IFS= read -r hsc; do
        stem=''${hsc%.hsc}
        rm -f "$stem.hs" "''${stem}_hsc.c" "''${stem}_hsc.h"
      done < hsc-inputs.txt
      find compiler libraries utils -type f \( -name '*.y' -o -name '*.ly' -o -name '*.y.pp' \) | sort > grammar-inputs.txt
      find compiler libraries utils -type f -name '*.x' | sort > lexer-inputs.txt
      find . -type f ! -path './shipped/*' ! -path './bootstrap-reference/*' -print0 | while IFS= read -r -d "" file; do
        first=$(head -c 128 "$file" | tr -d '\000' | head -n1)
        case "$first" in
          '#!/bin/sh'*|'#! /bin/sh'*) ${tools.sed}/bin/sed -i '1c\#!${final.runtime.shell}/bin/bash' "$file" ;;
          '#!'*perl*) ${tools.sed}/bin/sed -i '1c\#!${final.runtime.perl}/bin/perl' "$file" ;;
        esac
      done
      ${tools.sed}/bin/sed -i 's|`/bin/sh $srcdir/config.sub|`${final.runtime.shell}/bin/bash $srcdir/config.sub|g' configure.ac configure
      sha256sum configure.ac configure aclocal.m4 Makefile ghc.mk compiler/ghc.mk ghc/ghc.mk \
        libffi/ghc.mk rts/ghc.mk driver/mangler/ghc-asm.lprl driver/split/ghc-split.lprl \
        compiler/main/DynFlags.hs compiler/main/DriverPipeline.hs includes/Rts.h \
        libraries/process/System/Process/Internals.hs libraries/unix/include/execvpe.h \
        libraries/unix/cbits/execvpe.c rts/package.conf.in rules/build-package-way.mk > configured-inputs.sha256
    '')
    (command "ghc.build-configuration" ''
      cat > mk/build.mk <<'BUILD'
      GhcUnregisterised = NO
      GhcWithNativeCodeGen = YES
      GhcWithInterpreter = ${yesNo (!profiledCompiler)}
      GhciWithDebugger = ${yesNo (!profiledCompiler)}
      GhcWithSMP = YES
      GhcThreaded = YES
      GhcProfiled = ${yesNo profiledCompiler}
      INTEGER_LIBRARY = ${final.integerLibrary}
      SplitObjs = YES
      GhcLibWays = ${lib.concatStringsSep " " final.buildFeatures.libraryWays}
      GhcRTSWays = ${
        lib.concatStringsSep " " (
          builtins.filter (
            way: !(builtins.elem way final.buildFeatures.libraryWays)
          ) final.buildFeatures.runtimeWays
        )
      }
      BuildSharedLibs = YES
      GhcLibHcOpts = -O2 -XGenerics ${hcflags}
      GhcStage1HcOpts = -O ${hcflags}
      GhcStage2HcOpts = -O2 ${hcflags}
      SRC_CC_OPTS += ${cflags}
      SRC_HC_OPTS += -XBangPatterns ${hcflags} +RTS -K50M -RTS
      SRC_LD_OPTS += ${libraryFlags}
      rts_dist_debug_dyn_LD_OPTS += -lbfd -lsframe -liberty -lz -lzstd
      rts_dist_thr_debug_dyn_LD_OPTS += -lbfd -lsframe -liberty -lz -lzstd
      SRC_HSC2HS_OPTS += --cflag=-std=gnu89 --cflag=-fwrapv --cflag=-fno-strict-aliasing --cflag=-D_GNU_SOURCE
      libraries/terminfo_CONFIGURE_OPTS += --configure-option=--with-curses-includes=${final.ncurses}/include --configure-option=--with-curses-libraries=${final.ncurses}/lib
      GhcRtsWithPapi = NO
      GhcRtsWithFrontPanel = NO
      HADDOCK_DOCS = YES
      HSCOLOUR_SRCS = NO
      BUILD_DOCBOOK_HTML = NO
      BUILD_DOCBOOK_PS = NO
      BUILD_DOCBOOK_PDF = NO
      LATEX_DOCS = NO
      XMLDocWays =
      .SHELLFLAGS = -e -o pipefail -c
      SHELL = ${final.runtime.shell}/bin/bash
      BASH = ${final.runtime.shell}/bin/bash
      PERL = ${final.runtime.perl}/bin/perl
      BUILD
    '')
    (command "ghc.configure" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      export CONFIG_SHELL=${final.runtime.shell}/bin/bash SHELL=${final.runtime.shell}/bin/bash
      export CC=${final.runtime.compiler}/bin/gcc
      export HappyCmd=${final.happy}/bin/happy AlexCmd=${final.alex}/bin/alex
      export CFLAGS='-O ${cflags}'
      export CPPFLAGS="${includeFlags}''${CPPFLAGS:+ $CPPFLAGS}"
      export LDFLAGS="${libraryFlags}''${LDFLAGS:+ $LDFLAGS}"
      export LIBS='-lsframe -lz -lzstd'
      ${final.runtime.shell}/bin/bash ./configure --prefix="$out" \
        --with-ghc=${final.bootGhc}/bin/ghc --with-gcc=${final.runtime.compiler}/bin/gcc \
        --host=x86_64-unknown-linux --build=x86_64-unknown-linux --target=x86_64-unknown-linux \
        --with-gmp-includes=${final.gmp}/include --with-gmp-libraries=${final.gmp}/lib
      # Platform assignments moved to project.mk in the ghc.mk source era.
      # GMP discovery belongs to integer-gmp's later Cabal configure phase.
      ${tools.grep}/bin/grep -E '^HostArch_CPP[[:space:]]*=[[:space:]]*x86_64$' mk/project.mk
      ${tools.grep}/bin/grep -F -x 'GMP_INCLUDE_DIRS = ${final.gmp}/include' mk/config.mk
      ${tools.grep}/bin/grep -F -x 'GMP_LIB_DIRS = ${final.gmp}/lib' mk/config.mk
      ${tools.grep}/bin/grep -E '^LD_X[[:space:]]*=[[:space:]]*-x$' mk/config.mk
      ${tools.grep}/bin/grep -E '^#define HAVE_LIBBFD 1$' mk/config.h
      ${tools.grep}/bin/grep -E '^#define HAVE_LIBIBERTY 1$' mk/config.h
      ${tools.grep}/bin/grep -E '^#define HAVE_BFD_H 1$' mk/config.h
      ${tools.grep}/bin/grep -E '^HAPPY[[:space:]]*=[[:space:]]*${final.happy}/bin/happy$' mk/config.mk
      ${tools.grep}/bin/grep -E '^ALEX[[:space:]]*=[[:space:]]*${final.alex}/bin/alex$' mk/config.mk
      sha256sum mk/config.mk mk/config.h mk/project.mk mk/build.mk >> configured-inputs.sha256
    '')
    (command "ghc.original-build" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      export CONFIG_SHELL=${final.runtime.shell}/bin/bash SHELL=${final.runtime.shell}/bin/bash
      checked() {
        name=$1; shift
        set +e
        "$@" 2>&1 | tee "build-logs/$name.log"
        status=("''${PIPESTATUS[@]}")
        set -e
        test "''${status[0]}" = 0
        test "''${status[1]}" = 0
        if ${tools.grep}/bin/grep -nE '\*\*\* (\[|No rule)' "build-logs/$name.log"; then exit 1; fi
      }
      # Original top-level phases own ordering; recursive ghc.mk/module rules
      # and bundled libffi inherit GNU Make's Nix-sized jobserver budget.
      checked build ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" all
      ${lib.optionalString usesGmp ''
        ${tools.grep}/bin/grep -E '^[[:space:]]*HaveLibGmp[[:space:]]*=[[:space:]]*YES$' libraries/integer-gmp/gmp/config.mk
        ${tools.grep}/bin/grep -F -x 'GMP_INCLUDE_DIRS = ${final.gmp}/include' libraries/integer-gmp/gmp/config.mk
        ${tools.grep}/bin/grep -F -x 'GMP_LIB_DIRS = ${final.gmp}/lib' libraries/integer-gmp/gmp/config.mk
        sha256sum libraries/integer-gmp/gmp/config.mk >> configured-inputs.sha256
      ''}
      checked install ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" install
      test -x "$out/${final.sourceLayout.nativeExecutable}"
      test -x "$out/${final.sourceLayout.nativePackageManager}"
      test -s "$out/${final.sourceLayout.packageDatabase}/package.cache"
      test -s "$out/${final.sourceLayout.hsc2hsTemplate}"
      test -s "$out/${final.sourceLayout.haddockDataDirectory}/html/haddock.css"
      for way in ${lib.concatStringsSep " " final.buildFeatures.runtimeWays}; do
        case "$way" in
          v) suffix=.a ;;
          *dyn) prefix=''${way%_dyn}; test "$way" != dyn || prefix=; suffix="''${prefix:+_$prefix}-ghc${version}.so" ;;
          *) suffix="_$way.a" ;;
        esac
        test -s "$out/${final.sourceLayout.topDirectory}/libHSrts$suffix"
      done
      for name in ${lib.concatStringsSep " " final.buildFeatures.enabledPackages}; do
        "$out/bin/ghc-pkg" --simple-output list "$name" | ${tools.grep}/bin/grep -E "(^| )$name-[0-9]" >&2
      done
      "$out/bin/ghc-pkg" --simple-output list base-3.0.3.2 | ${tools.grep}/bin/grep -F base-3.0.3.2 >&2
      install -d "$out/share/doc/ghc" "$out/share/licenses/ghc" \
        "$out/${final.sourceLayout.sourceComparisonDirectory}/shipped" \
        "$out/${final.sourceLayout.sourceComparisonDirectory}/regenerated"
      cp source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 \
        grammar-inputs.txt lexer-inputs.txt hsc-inputs.txt "$out/share/doc/ghc/"
      : > generated-inputs.sha256
      normalize_generated() {
        ${tools.grep}/bin/grep -v -E -e '^[[:space:]]*$' \
          -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
          -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
      }
      for generated in ${lib.concatStringsSep " " final.buildFeatures.generatedSources}; do
        case "$generated" in
          compiler/*) component=compiler ;;
          utils/hpc/*) component=utils/hpc ;;
          utils/genprimopcode/*) component=utils/genprimopcode ;;
          utils/haddock/*) component=utils/haddock ;;
          *) exit 1 ;;
        esac
        basename=''${generated##*/}
        find "$component" -type f -path "*/build/*" -name "$basename" | sort > generated-candidates.txt
        if test ! -s generated-candidates.txt; then
          find "$component" -type f -name "$basename" | sort > generated-candidates.txt
        fi
        test -s generated-candidates.txt
        actual=$(head -n1 generated-candidates.txt)
        normalize_generated "$actual" > generated-reference.normalized
        while IFS= read -r candidate; do
          normalize_generated "$candidate" > generated-candidate.normalized
          cmp generated-reference.normalized generated-candidate.normalized
        done < generated-candidates.txt
        sha256sum "$actual" >> generated-inputs.sha256
        install -Dm644 "shipped/$generated" "$out/${final.sourceLayout.sourceComparisonDirectory}/shipped/$generated"
        install -Dm644 "$actual" "$out/${final.sourceLayout.sourceComparisonDirectory}/regenerated/$generated"
      done
      cp generated-inputs.sha256 "$out/share/doc/ghc/"
      cp -r build-logs "$out/share/doc/ghc/"
      cp mk/config.mk mk/build.mk "$out/share/doc/ghc/"
      cp bootstrap-reference/ghc612/default.nix "$out/share/doc/ghc/REFERENCE-ghc612.nix"
      cp -r docs "$out/share/doc/ghc/authored-manuals"
      cp LICENSE "$out/share/licenses/ghc/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc/Andrea-Bedini-BSD-3-Clause"
      find libraries -name LICENSE -type f | while IFS= read -r file; do
        install -Dm644 "$file" "$out/share/licenses/ghc/$file"
      done
      # Binary cache is rebuilt from the relocated text registrations.
      rm "$out/${final.sourceLayout.packageDatabase}/package.cache"
      test -z "$(find "$out/${final.sourceLayout.packageDatabase}" -type f ! -name '*.conf' -print)"
    '')
    (steps.split "ghc.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "bin/ghc-6.12.3"
        "bin/ghci-6.12.3"
        "bin/ghc-pkg-6.12.3"
        "bin/hsc2hs"
        "bin/runghc"
        "bin/haddock"
        "lib/ghc-6.12.3/package.conf.d"
        "share/doc/ghc/config.mk"
        "share/doc/ghc/build-logs"
      ];
    })
    (outputs.rpaths {
      paths = [
        "bin"
        "lib"
      ];
      libraries = final.runtime.libraries;
      elfKinds = [ "runtime" ];
    })
    (steps.command
      {
        cwd = ".";
        environment = {
          tools = [
            tools.coreutils
            tools.sed
            tools.grep
          ];
          libraries = final.runtime.libraries;
        };
      }
      "ghc.runtime-drivers"
      ''
        for script in "$out/bin/"*; do
          test -f "$script" && test ! -L "$script" || continue
          first=$(head -c 128 "$script" | tr -d '\000' | head -n1)
          case "$first" in
            '#!${final.runtime.shell}/bin/bash'*) language=bash ;;
            '#!${final.runtime.perl}/bin/perl'*) language=perl ;;
            *) continue ;;
          esac
          {
            head -n1 "$script"
            case "$language" in
              bash) printf 'export PATH="%s:%s"\n' "$out/bin" '${runtimePath}' ;;
              perl) printf '$ENV{PATH} = "%s:%s";\n' "$out/bin" '${runtimePath}' ;;
            esac
            tail -n+2 "$script"
          } > "$script.bound"
          chmod --reference="$script" "$script.bound"
          mv "$script.bound" "$script"
        done
        ${tools.grep}/bin/grep -F -- 'exec "$executablename" -B"$topdir" -l"$topdir"' "$out/bin/haddock"
        ${tools.grep}/bin/grep -F -- 'tflag="--template=$topdir/template-hsc.h"' "$out/bin/hsc2hs"
        db="$out/${final.sourceLayout.packageDatabase}"
        pkg="$out/${final.sourceLayout.packageManager}"
        "$pkg" --global --global-conf="$db" recache
        ${lib.concatStringsSep "\n" (
          lib.mapAttrsToList (name: libraries: ''
            "$pkg" --global --global-conf="$db" describe ${name} > ${name}.original
            test "$(${tools.grep}/bin/grep -c '^ld-options:' ${name}.original)" = 1
            test "$(${tools.grep}/bin/grep -c '^library-dirs:' ${name}.original)" = 1
            ${tools.sed}/bin/sed -e 's|^library-dirs:[[:space:]]*|library-dirs: ${
              lib.concatMapStrings (p: ''"${p}/lib" '') libraries
            }|' -e 's|^ld-options:[[:space:]]*|ld-options: ${
              lib.concatMapStrings (p: ''"-Wl,-rpath,${p}/lib" '') libraries
            }|' \
              ${name}.original > ${name}.bound
            "$pkg" --global --global-conf="$db" update ${name}.bound
          '') final.installedInterface.packageRuntimeLibraries
        )}
        "$pkg" --global --global-conf="$db" hide ghc-binary
        "$pkg" --global --global-conf="$db" check
        if ${tools.grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
          printf '%s\n' 'GHC output retains an internal artifact prefix.' >&2
          exit 1
        fi
      ''
    )
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
      elfKinds = [ "runtime" ];
    })
  ];
  meta = {
    description = "Native registered GHC6.12.3 with shared libraries, GHCi, DPH, Haddock, event logging and profiling/integer ABI selections";
    homepage = "https://downloads.haskell.org/~ghc/6.12.3/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
