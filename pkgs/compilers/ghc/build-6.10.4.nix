# Complete GHC6.10.4 procedure adapted from Andrea Bedini's ghc610/default.nix
# and common/regen-parsers.sh at 5ae701d7bc208637aee225dfd11d606718cf218c.
# Attribution/license: bootstrap/haskell. This era owns its configure/Cabal/
# stage1/stage2/install procedure; it does not import the GHC6.6 builder.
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
  extralibsSource,
  referenceSource,
  referenceRevision,
  sourcePatches ? [
    ./patches/6.10.4/0001-modern-gnu-toolchain.patch
    ./patches/6.10.4/0002-declared-process-shell.patch
    ./patches/6.10.4/0003-complete-original-build.patch
    ./patches/6.10.4/0004-debug-runtime-stack-register.patch
    ./patches/6.10.4/0005-propagate-recursive-make-errors.patch
    ./patches/6.10.4/0006-selector-evacuation-6.12.3-backport.patch
  ],
  profile ? "registered",
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  profiledCompiler = final.profile == "profiled-compiler";
  yesNo = value: if value then "YES" else "NO";
  cflags = "-std=gnu89 -fwrapv -fno-strict-aliasing -fno-pie -D_GNU_SOURCE -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
  hcflags = "-optc-std=gnu89 -optc-fwrapv -optc-fno-strict-aliasing -optc-fno-pie -optc-D_GNU_SOURCE -optc-Wno-error=implicit-function-declaration -optc-Wno-error=implicit-int -optc-Wno-error=int-conversion -optc-Wno-error=incompatible-pointer-types -optl-no-pie";
  includeFlags = lib.concatStringsSep " " (map (p: "-I${p}/include") final.environment.libraries);
  libraryFlags = lib.concatStringsSep " " (
    map (p: "-L${p}/lib -Wl,-rpath,${p}/lib") final.runtime.libraries
  );
  runtimePath = lib.concatStringsSep ":" (
    map (p: "${p}/bin") [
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
  libraryDirectories = [
    "ghc-prim"
    "integer-gmp"
    "base"
    "syb"
    "base3-compat"
    "array"
    "packedstring"
    "containers"
    "bytestring"
    "old-locale"
    "old-time"
    "filepath"
    "unix"
    "directory"
    "process"
    "pretty"
    "hpc"
    "template-haskell"
    "Cabal"
    "random"
    "haskell98"
    "ghc-mtl"
    "extensible-exceptions"
    "utf8-string"
    "terminfo"
    "haskeline"
    "regex-base"
    "regex-posix"
    "regex-compat"
    "parsec"
    "haskell-src"
    "html"
    "network"
    "QuickCheck"
    "HUnit"
    "mtl"
    "time"
    "stm"
    "xhtml"
    "parallel"
    "dph/dph-base"
    "dph/dph-prim-interface"
    "dph/dph-prim-seq"
    "dph/dph-prim-par"
  ];
in
assert builtins.elem profile [
  "registered"
  "profiled-compiler"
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
    extralibsSource
    referenceSource
    referenceRevision
    sourcePatches
    profile
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.10.4";
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-6.10.4";
    nativeExecutable = "lib/ghc-6.10.4/ghc";
    nativePackageManager = "lib/ghc-6.10.4/ghc-pkg";
    packageDatabase = "lib/ghc-6.10.4/package.conf";
    headerDirectory = "lib/ghc-6.10.4/include";
    hsc2hs = "bin/hsc2hs";
    hsc2hsTemplate = "lib/ghc-6.10.4/hsc2hs-0.67/template-hsc.h";
    haddock = "bin/haddock";
    haddockDataDirectory = "lib/ghc-6.10.4";
    hpc = "bin/hpc";
    buildLogs = "share/doc/ghc/build-logs";
    sourceComparisonDirectory = "share/doc/ghc/source-comparison";
  };
  buildFeatures = {
    inherit (final) profile;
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
    interpreterRestriction = "Only profiled-compiler lacks GHCi, Template Haskell execution and debugger: ByteCodeItbls.lhs:322-396 constructs only normal StgInfoTable fields, while includes/InfoTables.h:288-290 adds StgProfInfo in the profiling RTS. Linker.lhs:274-278 explicitly requires normal object code and linkPackage selects unsuffixed libraries, so the profiled host RTS cannot safely load those closures. Default registered retains all interpreter interfaces.";
    smp = true;
    splitObjects = true;
    unix = true;
    network = true;
    terminalLibrary = final.ncurses.specification.installedInterface.libName;
    haskeline = true;
    installedHelperLibraries = true;
    hiddenHelperLibraries = [ "ghc-mtl" ];
    helperLibraryScope = "All four dist-install libraries use GHC_STAGE1 (6.10 target ABI), separate from the GHC6.6 dist-bootstrapping Cabal/filepath/hpc dependencies. ghc-mtl duplicates public mtl module names and remains hidden unless explicitly selected.";
    profiling = true;
    threadedProfiling = true;
    threadedProfilingSmp = false;
    threadedProfilingRestriction = "GHC6.10.4 RtsFlags.c:1146-1150 explicitly rejects more than one capability under PROFILING. Both compiler selections retain threaded profiling at -N1; ordinary threaded programs retain -N2 support. Multi-capability profiling needs an upstream RTS port; exact scope remains on #491.";
    debug = true;
    ticky = true;
    tickyRestriction = "GHC6.10 supports entry/call counters and t/debug_t RTS ways. CgTicky's allocation-specific routines remain upstream no-op/ToDo stubs; allocation counter implementation is not claimed.";
    libraryWays = [ "p" ];
    runtimeWays = [
      "p"
      "thr"
      "thr_p"
      "debug"
      "debug_p"
      "thr_debug"
      "thr_debug_p"
      "t"
      "debug_t"
    ];
    rtsWays = final.buildFeatures.runtimeWays;
    compilerProfiling = profiledCompiler;
    compilerThreading = !profiledCompiler;
    compilerProfilingRestriction = "The original compiler Makefile rejects GhcProfiled=YES with GhcThreaded=YES; select profiled-compiler for the nonthreaded profiled compiler. Both profiles retain profiling and threaded profiling consumer libraries/RTS.";
    dynamicHaskellLibraries = false;
    dynamicHaskellLibrariesRestriction = "GHC6.10.4 configure.ac explicitly labels shared Haskell libraries EXPERIMENTAL, non-working. Static libraries, GHCi object loading and shared external C providers remain enabled.";
    parallelArrays = true;
    dataParallelHaskell = true;
    dphBackends = [
      "sequential"
      "parallel"
    ];
    bundledLibffi = "3.0.8";
    haddock = true;
    haddockVersion = "2.4.2";
    libraryDocumentation = true;
    sourceColouring = false;
    sourceColouringRestriction = "Source-coloured Haddock requires the missing native HsColour prerequisite; ordinary bundled Haddock and library HTML are enabled. Missing HsColour is tracked on #582.";
    papi = false;
    papiRestriction = "GhcRtsWithPapi requires a declared native PAPI provider; packaging prerequisite is tracked on #581.";
    gtk2FrontPanel = false;
    gtk2FrontPanelRestriction = "The RTS front panel requires GTK2 headers/libraries and its Glade-generated interface; GTK3/4 do not supply this ABI. Native GTK2 prerequisite is tracked on #579.";
    renderedDocumentation = false;
    renderedDocumentationRestriction = "DocBook HTML/PS/PDF manuals require declared DocBook DTD/XSL and TeX/dblatex tools; keep authored manuals installed while these native prerequisites are outstanding. Haddock library HTML is enabled separately; native rendering prerequisites remain on #514/#515/#516.";
    granSim = false;
    granSimRestriction = "This era's GranSim source still references an absent MarkRoot collector definition; it is not a qualified runnable configuration.";
    pvmParallel = false;
    pvmRestriction = "The user guide describes GPH as separately distributed for older GHC; legacy driver requests an absent concurrent package and undeclared PVM3/gpvm3.";
    externalBinaryHaskellSeed = false;
    enabledPackages = [
      "ghc-prim"
      "integer"
      "base"
      "syb"
      "array"
      "packedstring"
      "containers"
      "bytestring"
      "old-locale"
      "old-time"
      "filepath"
      "unix"
      "directory"
      "process"
      "pretty"
      "hpc"
      "template-haskell"
      "Cabal"
      "random"
      "haskell98"
      "ghc-mtl"
      "extensible-exceptions"
      "utf8-string"
      "terminfo"
      "haskeline"
      "regex-base"
      "regex-posix"
      "regex-compat"
      "parsec"
      "haskell-src"
      "html"
      "network"
      "QuickCheck"
      "HUnit"
      "mtl"
      "time"
      "stm"
      "xhtml"
      "parallel"
      "dph-base"
      "dph-prim-interface"
      "dph-prim-seq"
      "dph-prim-par"
      "dph-seq"
      "dph-par"
      "ghc"
      "rts"
    ];
    compatibilityPackages = [ "base-3.0.3.1" ];
    outstandingPackages = [ ];
    generatedSources = [
      "compiler/cmm/CmmLex.hs"
      "compiler/cmm/CmmParse.hs"
      "compiler/main/ParsePkgConf.hs"
      "compiler/parser/HaddockLex.hs"
      "compiler/parser/HaddockParse.hs"
      "compiler/parser/Lexer.hs"
      "compiler/parser/Parser.hs"
      "compiler/parser/ParserCore.hs"
      "utils/hpc/HpcParser.hs"
      "utils/genprimopcode/Lexer.hs"
      "utils/genprimopcode/Parser.hs"
      "libraries/haskell-src/Language/Haskell/Parser.hs"
    ];
  };
  installedInterface = {
    compilerLibrary = true;
    developmentInterfaces = true;
    inherit (final.buildFeatures) enabledPackages;
    packageRuntimeLibraries = {
      rts = [ final.gmp ];
      terminfo = [ final.ncurses ];
    };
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
    ];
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
    libraries = [
      final.gmp
      final.ncurses
    ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision;
    author = "Andrea Bedini";
    role = "GHC6.10 original configure/Cabal/stage1/stage2/install and authored parser regeneration procedure";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      tar -xjf ${final.extralibsSource} --strip-components=1
      test -s compiler/parser/Parser.y.pp.source
      test -s libraries/dph/dph/dph.cabal
      : > packages
      for directory in ${lib.concatStringsSep " " libraryDirectories}; do
        test -d "libraries/$directory"
        # The release bundles omit the darcs manifest. This source-presence
        # manifest retains upstream check-packages, with every library required.
        printf 'libraries/%s TVP release-bundle\n' "$directory" >> packages
      done
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir bootstrap-reference shipped compiler-tmp build-logs
      export TMPDIR="$PWD/compiler-tmp"
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc610/default.nix \
        bootstrap-reference/common/regen-parsers.sh bootstrap-reference/common/cmp-regenerated.sh \
        bootstrap-reference/LICENSE > reference-inputs.sha256
      for patch in ${lib.concatMapStringsSep " " (p: "${p}") final.sourcePatches}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      test "$(${tools.grep}/bin/grep -c -F '@TVP_BASH@' libraries/process/System/Process/Internals.hs)" = 1
      ${tools.sed}/bin/sed -i 's|@TVP_BASH@|${final.runtime.shell}/bin/bash|g' \
        libraries/process/System/Process/Internals.hs libraries/unix/cbits/execvpe.c
      ${tools.sed}/bin/sed -i \
        -e 's|@TVP_AR@|${final.runtime.binutils}/bin/ar|g' \
        -e 's|@TVP_RANLIB@|${final.runtime.binutils}/bin/ranlib|g' libffi/Makefile
      if ${tools.grep}/bin/grep -F -e '@TVP_BASH@' -e '@TVP_AR@' -e '@TVP_RANLIB@' \
        libraries/process/System/Process/Internals.hs libraries/unix/cbits/execvpe.c libffi/Makefile; then exit 1; fi
      SHIPPED="$PWD/shipped" ${final.runtime.shell}/bin/bash bootstrap-reference/common/regen-parsers.sh
      # The reference scans core components only. The official extras also
      # ships an authored haskell-src grammar under the .source convention.
      mkdir -p shipped/libraries/haskell-src/Language/Haskell
      mv libraries/haskell-src/Language/Haskell/Parser.hs shipped/libraries/haskell-src/Language/Haskell/Parser.hs
      mv libraries/haskell-src/Language/Haskell/Parser.ly.source libraries/haskell-src/Language/Haskell/Parser.ly
      test "$(find shipped -type f | wc -l)" = 12
      for generated in ${lib.concatStringsSep " " final.buildFeatures.generatedSources}; do
        test -s "shipped/$generated"
        test ! -f "$generated"
      done
      # Source distributions may contain outputs from their release builder.
      # None is allowed to replace a fresh compiler/library production step.
      find compiler libraries utils rts includes -type f \
        \( -name '*.o' -o -name '*.hi' -o -name '*.p_o' -o -name '*.p_hi' -o -name '*.a' -o -name '*.hc' \) -delete
      find . -type f \( -name config.cache -o -name config.status \) -delete
      rm -f compiler/main/Config.hs compiler/prelude/primops.txt compiler/primop-*.hs-incl \
        includes/DerivedConstants.h includes/GHCConstants.h includes/ghcautoconf.h \
        includes/ghcplatform.h rts/AutoApply*.cmm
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
      # Configure invokes config.sub through a literal shell, independently of
      # its own shebang. Bind the authored/release platform probes together.
      ${tools.sed}/bin/sed -i 's|`/bin/sh $srcdir/config.sub|`${final.runtime.shell}/bin/bash $srcdir/config.sub|g' configure.ac configure
      sha256sum configure.ac configure aclocal.m4 compiler/Makefile libraries/Makefile \
        libffi/Makefile driver/mangler/ghc-asm.lprl driver/split/ghc-split.lprl \
        libraries/process/System/Process/Internals.hs libraries/unix/include/execvpe.h \
        libraries/unix/cbits/execvpe.c rts/package.conf.in > configured-inputs.sha256
    '')
    (command "ghc.build-configuration" ''
      cat > mk/build.mk <<'BUILD'
      GhcUnregisterised = NO
      GhcWithNativeCodeGen = YES
      GhcWithInterpreter = ${yesNo (!profiledCompiler)}
      GhciWithDebugger = ${yesNo (!profiledCompiler)}
      GhcWithSMP = YES
      GhcThreaded = ${yesNo (!profiledCompiler)}
      GhcProfiled = ${yesNo profiledCompiler}
      SplitObjs = YES
      GhcLibWays = ${lib.concatStringsSep " " final.buildFeatures.libraryWays}
      GhcRTSWays = ${
        lib.concatStringsSep " " (
          builtins.filter (
            way: !(builtins.elem way final.buildFeatures.libraryWays)
          ) final.buildFeatures.runtimeWays
        )
      }
      GhcLibHcOpts = -O2 -XGenerics ${hcflags}
      GhcStage1HcOpts = ${hcflags}
      GhcStage2HcOpts = -O2 ${hcflags}
      BuildSharedLibs = NO
      SRC_CC_OPTS += ${cflags}
      SRC_HC_OPTS += ${hcflags} +RTS -K50M -RTS
      SRC_HSC2HS_OPTS += --cflag=-std=gnu89 --cflag=-fwrapv --cflag=-fno-strict-aliasing --cflag=-fno-pie --cflag=-D_GNU_SOURCE --lflag=-no-pie
      GhcLibsWithUnix = YES
      GhcRtsWithPapi = NO
      GhcRtsWithFrontPanel = NO
      HADDOCK_DOCS = YES
      HSCOLOUR_SRCS = NO
      BUILD_DOCBOOK_HTML = NO
      BUILD_DOCBOOK_PS = NO
      BUILD_DOCBOOK_PDF = NO
      XMLDocWays =
      SHELL = ${final.runtime.shell}/bin/bash
      BASH = ${final.runtime.shell}/bin/bash
      PERL = ${final.runtime.perl}/bin/perl
      BUILD
    '')
    (command "ghc.configure" ''
      export LC_ALL=C LANG=C TZ=UTC0
      export CONFIG_SHELL=${final.runtime.shell}/bin/bash SHELL=${final.runtime.shell}/bin/bash
      export TMPDIR="$PWD/compiler-tmp"
      export CC=${final.runtime.compiler}/bin/gcc
      export HappyCmd=${final.happy}/bin/happy AlexCmd=${final.alex}/bin/alex
      export CFLAGS='-O ${cflags}'
      export CPPFLAGS="${includeFlags}''${CPPFLAGS:+ $CPPFLAGS}"
      export LDFLAGS="-no-pie ${libraryFlags}''${LDFLAGS:+ $LDFLAGS}"
      ${final.runtime.shell}/bin/bash ./configure --prefix="$out" \
        --with-ghc=${final.bootGhc}/bin/ghc --with-gcc=${final.runtime.compiler}/bin/gcc \
        --host=x86_64-unknown-linux --build=x86_64-unknown-linux --target=x86_64-unknown-linux \
        --with-gmp-includes=${final.gmp}/include --with-gmp-libraries=${final.gmp}/lib \
        --with-curses-includes=${final.ncurses}/include --with-curses-libraries=${final.ncurses}/lib \
        --disable-shared --disable-dotnet
      ${tools.grep}/bin/grep -E '^HostArch_CPP[[:space:]]*=[[:space:]]*x86_64$' mk/config.mk
      ${tools.grep}/bin/grep -E '^HaveLibGmp[[:space:]]*=[[:space:]]*YES$' mk/config.mk
      ${tools.grep}/bin/grep -E '^LD_X[[:space:]]*=[[:space:]]*-x$' mk/config.mk
      ${tools.grep}/bin/grep -E '^HAPPY[[:space:]]*=[[:space:]]*${final.happy}/bin/happy$' mk/config.mk
      ${tools.grep}/bin/grep -E '^ALEX[[:space:]]*=[[:space:]]*${final.alex}/bin/alex$' mk/config.mk
      sha256sum mk/config.mk mk/config.h mk/build.mk >> configured-inputs.sha256
    '')
    (command "ghc.original-build" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      export CONFIG_SHELL=${final.runtime.shell}/bin/bash SHELL=${final.runtime.shell}/bin/bash
      export CFLAGS='-O ${cflags}'
      export CPPFLAGS="${includeFlags}''${CPPFLAGS:+ $CPPFLAGS}"
      export LDFLAGS="-no-pie ${libraryFlags}''${LDFLAGS:+ $LDFLAGS}"
      checked() {
        name=$1; shift
        set +e
        "$@" 2>&1 | tee "build-logs/$name.log"
        status=("''${PIPESTATUS[@]}")
        set -e
        test "''${status[0]}" = 0
        test "''${status[1]}" = 0
        if ${tools.grep}/bin/grep -nE '\*\*\* (\[|No rule)' "build-logs/$name.log"; then
          printf '%s\n' 'An original recursive Make step failed.' >&2
          exit 1
        fi
      }
      # GHC6.10's libraries/.NOTPARALLEL orders real package prerequisites;
      # each package's original submake and the compiler retain this budget.
      checked stage1 ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage1
      checked stage2 ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage2
      checked install ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage=2 install
      test -x "$out/${final.sourceLayout.nativeExecutable}"
      test -x "$out/${final.sourceLayout.nativePackageManager}"
      test -s "$out/${final.sourceLayout.packageDatabase}"
      ${if !profiledCompiler then ''test -x "$out/bin/ghci"'' else ""}
      test -x "$out/bin/haddock"
      test -s "$out/${final.sourceLayout.hsc2hsTemplate}"
      test -s "$out/${final.sourceLayout.haddockDataDirectory}/html/haddock.css"
      for way in ${lib.concatStringsSep " " final.buildFeatures.runtimeWays}; do
        test -s "$out/${final.sourceLayout.topDirectory}/libHSrts_$way.a"
      done
      for name in ${lib.concatStringsSep " " final.buildFeatures.enabledPackages}; do
        "$out/bin/ghc-pkg" --simple-output list "$name" | ${tools.grep}/bin/grep -E "(^| )$name-[0-9]" >&2
      done
      "$out/bin/ghc-pkg" --simple-output list base-3.0.3.1 | ${tools.grep}/bin/grep -F base-3.0.3.1 >&2
      install -d "$out/share/doc/ghc" "$out/share/licenses/ghc" \
        "$out/${final.sourceLayout.sourceComparisonDirectory}/shipped" \
        "$out/${final.sourceLayout.sourceComparisonDirectory}/regenerated"
      cp source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 \
        grammar-inputs.txt lexer-inputs.txt hsc-inputs.txt packages "$out/share/doc/ghc/"
      : > generated-inputs.sha256
      normalize_generated() {
        # Same narrow normalization as the pinned source comparison: stage
        # output paths in LINE markers and blank lines are not parser tokens.
        ${tools.grep}/bin/grep -v -E \
          -e '^[[:space:]]*$' \
          -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
          -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
      }
      for generated in ${lib.concatStringsSep " " final.buildFeatures.generatedSources}; do
        # Compiler Cabal writes into stage build dirs; hpc/genprimopcode have
        # their own component dirs. Resolve each source inside its owner only.
        case "$generated" in
          compiler/*) component=compiler ;;
          utils/hpc/*) component=utils/hpc ;;
          utils/genprimopcode/*) component=utils/genprimopcode ;;
          libraries/haskell-src/*) component=libraries/haskell-src ;;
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
        test -s "$actual"
        sha256sum "$actual" >> generated-inputs.sha256
        install -Dm644 "shipped/$generated" "$out/${final.sourceLayout.sourceComparisonDirectory}/shipped/$generated"
        install -Dm644 "$actual" "$out/${final.sourceLayout.sourceComparisonDirectory}/regenerated/$generated"
      done
      cp generated-inputs.sha256 "$out/share/doc/ghc/"
      cp bootstrap-reference/common/cmp-regenerated.sh "$out/${final.sourceLayout.sourceComparisonDirectory}/"
      cp -r build-logs "$out/share/doc/ghc/"
      cp mk/config.mk mk/build.mk "$out/share/doc/ghc/"
      cp bootstrap-reference/ghc610/default.nix "$out/share/doc/ghc/REFERENCE-ghc610.nix"
      cp -r docs "$out/share/doc/ghc/authored-manuals"
      cp LICENSE "$out/share/licenses/ghc/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc/Andrea-Bedini-BSD-3-Clause"
      find libraries -name LICENSE -type f | while IFS= read -r file; do
        install -Dm644 "$file" "$out/share/licenses/ghc/$file"
      done
    '')
    (steps.split "ghc.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      # Select upstream's installed text wrappers and metadata explicitly.
      # bin/lib/manuals also contain ELF, archives, interfaces and images.
      paths = [
        "bin/ghc-6.10.4"
        "bin/ghci-6.10.4"
        "bin/ghc-pkg-6.10.4"
        "bin/hsc2hs"
        "bin/runghc"
        "bin/haddock"
        "lib/ghc-6.10.4/package.conf"
        "share/doc/ghc/config.mk"
        "share/doc/ghc/build-logs"
      ];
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
          # These are upstream's installed defaults, carried by its normal
          # wrappers. Callers need no compiler/libdir/template overrides.
          # Cabal appendSubdirs retains a literal /. for --datasubdir=.; both
        # spellings identify exactly this installed GHC/data directory.
        ${tools.grep}/bin/grep -F \
          -e "-B$out/${final.sourceLayout.haddockDataDirectory} -l$out/${final.sourceLayout.haddockDataDirectory}" \
          -e "-B$out/${final.sourceLayout.haddockDataDirectory}/. -l$out/${final.sourceLayout.haddockDataDirectory}/." "$out/bin/haddock"
          ${tools.grep}/bin/grep -F -- "--template=$out/${final.sourceLayout.hsc2hsTemplate}" "$out/bin/hsc2hs"
          if ${tools.grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
            printf '%s\n' 'GHC output retains an internal artifact prefix.' >&2
            exit 1
          fi
      ''
    )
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
      "ghc.runtime-package-database"
      ''
        db="$out/${final.sourceLayout.packageDatabase}"
        pkg="$out/${final.sourceLayout.packageManager}"
        # This era already records GMP_LIB_DIRS; preserve those source-owned
        # entries and add only runtime linkage needed by installed consumers.
        ${lib.concatStringsSep "\n" (
          lib.mapAttrsToList (name: libraries: ''
            "$pkg" --global --global-conf="$db" describe ${name} > ${name}.original
            test "$(${tools.grep}/bin/grep -c '^ld-options:' ${name}.original)" = 1
            ${tools.sed}/bin/sed \
              's|^ld-options:[[:space:]]*|ld-options: ${
                lib.concatMapStrings (p: ''"-Wl,-rpath,${p}/lib" '') libraries
              }|' \
              ${name}.original > ${name}.bound
            "$pkg" --global --global-conf="$db" update ${name}.bound
          '') final.installedInterface.packageRuntimeLibraries
        )}
        "$pkg" --global --global-conf="$db" hide ghc-mtl
        rm -f "$db.old"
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
    description = "Native registered GHC6.10.4 with GHCi, complete compatible bundled libraries, DPH, Haddock and profiling/runtime profiles";
    homepage = "https://downloads.haskell.org/~ghc/6.10.4/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
