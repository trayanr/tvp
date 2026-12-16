# Complete GHC7.8.4 procedure adapted from Andrea Bedini's ghc78/default.nix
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
  llvm,
  extraSources,
  referenceSource,
  referenceRevision,
  sourcePatches ? [
    ./patches/7.8.4/0001-modern-gnu-toolchain.patch
    ./patches/7.8.4/0002-declared-process-shell.patch
    ./patches/7.8.4/0003-recursive-make-and-registration.patch
    ./patches/7.8.4/0004-declared-bfd-debugging.patch
    ./patches/7.8.4/0005-shared-provider-linkage.patch
    ./patches/7.8.4/0006-cmm-way-suffixes.patch
    ./patches/7.8.4/0007-modern-assembler-got-relocations.patch
    ./patches/7.8.4/0008-profiled-dynamic-way.patch
    ./patches/7.8.4/0009-unix-libc-first-dlopen.patch
    ./patches/7.8.4/0010-optional-dph-profile-and-ordering.patch
    ./patches/7.8.4/0011-elf-data-sizes.patch
  ],
  profile ? "dynamic-compiler",
  integerLibrary ? "integer-gmp",
  unregisterised ? false,
  debuggedCompiler ? profile != "profiled-dynamic-compiler",
  compilerAssertions ? true,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  profiledCompiler = builtins.elem final.profile [
    "profiled-compiler"
    "profiled-dynamic-compiler"
  ];
  dynamicCompiler = builtins.elem final.profile [
    "dynamic-compiler"
    "profiled-dynamic-compiler"
  ];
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
      final.llvm
    ]
  );
in
assert builtins.elem profile [
  "registered"
  "profiled-compiler"
  "dynamic-compiler"
  "profiled-dynamic-compiler"
];
assert builtins.elem integerLibrary [
  "integer-gmp"
  "integer-simple"
];
assert !(profile == "profiled-dynamic-compiler" && debuggedCompiler);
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
    llvm
    extraSources
    referenceSource
    referenceRevision
    sourcePatches
    profile
    integerLibrary
    unregisterised
    debuggedCompiler
    compilerAssertions
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-7.8.4";
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-7.8.4";
    nativeExecutable = "lib/ghc-7.8.4/bin/ghc";
    nativePackageManager = "lib/ghc-7.8.4/bin/ghc-pkg";
    packageDatabase = "lib/ghc-7.8.4/package.conf.d";
    headerDirectory = "lib/ghc-7.8.4/include";
    hsc2hs = "bin/hsc2hs";
    hsc2hsTemplate = "lib/ghc-7.8.4/template-hsc.h";
    haddock = "bin/haddock";
    haddockDataDirectory = "lib/ghc-7.8.4";
    hpc = "bin/hpc";
    ghctags = "bin/ghctags";
    buildLogs = "share/doc/ghc/build-logs";
    sourceComparisonDirectory = "share/doc/ghc/source-comparison";
  };
  buildFeatures = {
    inherit (final) profile integerLibrary;
    registered = !final.unregisterised;
    inherit (final) unregisterised debuggedCompiler compilerAssertions;
    originalConfigureInstallation = true;
    nativeCompilerStages = 2;
    viaCBackend = final.unregisterised;
    llvmBackend = true;
    nativeCodeGenerator = !final.unregisterised;
    ghci = !profiledCompiler;
    interpreter = !profiledCompiler;
    debugger = !profiledCompiler;
    templateHaskell = !profiledCompiler;
    interpreterRestriction = "Profiled compiler hosts: compiler/ghci/ByteCodeItbls.lhs constructs normal info tables without the StgProfInfo fields required by includes/rts/storage/InfoTables.h under PROFILING. GHCi, Template Haskell execution and the interactive debugger remain available in the default dynamic compiler and the static compiler profiles.";
    smp = !final.unregisterised;
    splitObjects = !final.unregisterised;
    unix = true;
    haskeline = true;
    terminalLibrary = final.ncurses.specification.installedInterface.libName;
    installedHelperLibraries = true;
    ghctags = true;
    hiddenHelperLibraries = [ ];
    profiling = true;
    threadedProfiling = true;
    threadedProfilingSmp = !final.unregisterised;
    unregisterisedRestriction = "mk/config.mk.in and rts/ghc.mk: native code generation, SMP and split objects require registration. Threaded RTS/compiler ways remain enabled with upstream NOSMP; C/LLVM and non-adjacent GHCi info tables remain available.";
    debug = true;
    ticky = true;
    tickyRestriction = "DynFlags.hs makes -ticky imply the debug RTS way; those ways supply the counters, rather than the earlier separate t/debug_t ways.";
    libraryWays = [
      "v"
      "p"
      "dyn"
      "p_dyn"
    ];
    runtimeWays = [
      "v"
      "p"
      "dyn"
      "p_dyn"
      "l"
      "l_dyn"
      "debug"
      "debug_p"
      "thr"
      "thr_p"
      "thr_l"
      "thr_l_dyn"
      "thr_debug"
      "thr_debug_p"
      "debug_dyn"
      "thr_dyn"
      "thr_p_dyn"
      "thr_debug_dyn"
    ];
    rtsWays = final.buildFeatures.runtimeWays;
    compilerProfiling = profiledCompiler;
    compilerThreading = true;
    compilerDynamic = dynamicCompiler;
    dynamicHaskellLibraries = true;
    sharedLibraries = true;
    eventlog = true;
    eventLogging = true;
    dynamicInterpreterRestriction = "Profiled compiler hosts cannot execute bytecode/TH because the source-era info-table writer lacks profiled fields; ordinary dynamic hosts use upstream dynamic GHCi loading. Combined p_dyn compiler hosting retains assertions but cannot use -debug: no debug_p_dyn RTS way exists upstream.";
    parallelArrays = true;
    dataParallel = !profiledCompiler;
    dataParallelHaskell = !profiledCompiler;
    dataParallelRestriction = "The eight DPH packages require stage2 Template Haskell and cannot run in the profiled compiler host ABI. Independent random/primitive libraries remain available in all profiles.";
    dphBackends = lib.optionals (!profiledCompiler) [
      "sequential"
      "parallel"
      "lifted-boxed"
      "lifted-copy"
      "lifted-vseg"
    ];
    vector = !profiledCompiler;
    vectorRestriction = "Pinned vector 0.10.9.1 evaluates ANN type SPEC ForceSpecConstr in Data.Vector.Fusion.Stream.Monadic. TcAnnotations requires GHCi, which the profiled compiler host ABI cannot provide. Its source annotation is preserved; ordinary/dynamic hosts retain vector in every library way.";
    vectorChecks = lib.optionalAttrs (!profiledCompiler) {
      bounds = true;
      unsafe = true;
      internal = true;
    };
    dphDTrace = false;
    dphDTraceRestriction = "Pinned upstream DPH DTrace Cabal flag is unwired; its tracing Makefile builds only a Darwin dylib with install_name_tool, and Linux trace callbacks are not supplied. Ordinary vectorised/parallel interfaces remain enabled.";
    bundledLibffi = "3.0.11";
    bfdDebugging = true;
    haddock = true;
    haddockVersion = "2.14.3";
    libraryDocumentation = true;
    sourceColouring = false;
    sourceColouringRestriction = "HsColour source-rendered Haddock requires native HsColour, tracked on #582; ordinary Haddock and library HTML remain enabled.";
    papi = false;
    papiRestriction = "GhcRtsWithPapi requires the native PAPI provider tracked on #581.";
    gtk2FrontPanel = false;
    gtk2FrontPanelRestriction = "GHC7.8 no longer ships the legacy FrontPanel.c/Vis interface. The historical GTK2/Glade source-era restoration remains tracked on #579; there is no supported GHC7.8 frontend build option.";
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
      "deepseq"
      "containers"
      "unix"
      "old-locale"
      "old-time"
      "time"
      "directory"
      "process"
      "haskell98"
      "haskell2010"
      "hpc"
      "pretty"
      "template-haskell"
      "Cabal"
      "binary"
      "bin-package-db"
      "hoopl"
      "xhtml"
      "transformers"
      "terminfo"
      "haskeline"
      "ghc"
      "rts"
    ]
    ++ [
      "parallel"
      "stm"
      "random"
      "primitive"
    ]
    ++ lib.optionals (!profiledCompiler) [
      "vector"
      "dph-base"
      "dph-prim-interface"
      "dph-prim-seq"
      "dph-prim-par"
      "dph-lifted-base"
      "dph-lifted-boxed"
      "dph-lifted-copy"
      "dph-lifted-vseg"
    ];
    compatibilityPackages = [ ];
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
      final.llvm
      tools.perl
      tools.gnumake
      tools.gawk
      tools.gnutar
      tools.gzip
      tools.xz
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
    role = "GHC7.8 original configure/ghc.mk/install and authored parser regeneration procedure";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "xz";
    })
    (command "ghc.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      test -s compiler/parser/Parser.y.pp.source
      test -s libraries/integer-simple/integer-simple.cabal
      # Optional repositories named by upstream packages are source inputs.
      # Reproduce boot's package makefiles without regenerating release configure.
      ${lib.concatMapStringsSep "\n" (extra: ''
        mkdir -p libraries/${extra.name}
        tar -xzf ${extra.src} --strip-components=1 -C libraries/${extra.name}
      '') final.extraSources}
      for relative in random primitive vector parallel stm $(sed -n '/[^[:space:]]/s|^|dph/|p' libraries/dph/ghc-packages); do
        directory="libraries/$relative"
        test -d "$directory"
        cabals=("$directory/"*.cabal)
        test "''${#cabals[@]}" = 1
        test -s "''${cabals[0]}"
        name=''${cabals[0]##*/}; name=''${name%.cabal}
        relative=''${directory#libraries/}
        {
          printf '%s_PACKAGE = %s\n' "$directory" "$name"
          printf '%s_dist-install_GROUP = libraries\n' "$directory"
          printf '$(if $(filter %s,$(PACKAGES_STAGE0)),$(eval $(call build-package,%s,dist-boot,0)))\n' "$relative" "$directory"
          printf '$(if $(filter %s,$(PACKAGES_STAGE1)),$(eval $(call build-package,%s,dist-install,1)))\n' "$relative" "$directory"
          printf '$(if $(filter %s,$(PACKAGES_STAGE2)),$(eval $(call build-package,%s,dist-install,2)))\n' "$relative" "$directory"
        } > "$directory/ghc.mk"
        top=../..
        case "$relative" in */*) top=../../.. ;; esac
        printf 'dir = %s\nTOP = %s\ninclude $(TOP)/mk/sub-makefile.mk\nFAST_MAKE_OPTS += stage=0\n' "$directory" "$top" > "$directory/GNUmakefile"
      done
      test -s libraries/dph/ghc.mk
      test -s libraries/dph/dph-lifted-vseg/dph-lifted-vseg.cabal
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir bootstrap-reference shipped compiler-tmp build-logs
      export TMPDIR="$PWD/compiler-tmp"
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc78/default.nix bootstrap-reference/common/regen-parsers.sh \
        bootstrap-reference/common/cmp-regenerated.sh bootstrap-reference/LICENSE > reference-inputs.sha256
      for patch in ${lib.concatMapStringsSep " " (p: "${p}") final.sourcePatches}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      ${tools.sed}/bin/sed -i 's|@TVP_BASH@|${final.runtime.shell}/bin/bash|g' \
        libraries/process/System/Process/Internals.hs libraries/unix/cbits/execvpe.c \
        libraries/Cabal/Cabal/Distribution/Simple/Program/Script.hs
      if ${tools.grep}/bin/grep -F '@TVP_BASH@' libraries/process/System/Process/Internals.hs \
        libraries/unix/cbits/execvpe.c libraries/Cabal/Cabal/Distribution/Simple/Program/Script.hs; then exit 1; fi
      # Source archives carry a precompiled ghc-pwd seed; rebuild from authored Haskell.
      rm -rf utils/ghc-pwd/dist-boot
      SHIPPED="$PWD/shipped" ${final.runtime.shell}/bin/bash bootstrap-reference/common/regen-parsers.sh
      # Haddock2.14 owns a handwritten parser; only the eight actual
      # compiler/hpc/genprimopcode grammar products are regenerated.
      test "$(find shipped -type f | wc -l)" = 8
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
        libffi/ghc.mk rts/ghc.mk driver/split/ghc-split.lprl utils/ghctags/ghctags.wrapper \
        utils/hsc2hs/ghc.mk utils/haddock/ghc.mk \
        compiler/main/DynFlags.hs compiler/main/DriverPipeline.hs compiler/main/Packages.lhs \
        compiler/nativeGen/X86/Ppr.hs includes/Rts.h \
        libraries/process/System/Process/Internals.hs libraries/unix/include/execvpe.h \
        libraries/unix/cbits/execvpe.c libraries/unix/configure.ac libraries/unix/configure \
        rts/package.conf.in rules/build-package-way.mk rules/build-package.mk \
        rules/distdir-way-opts.mk libraries/dph/ghc.mk \
        libraries/Cabal/Cabal/Distribution/Simple/GHC.hs rts/Linker.c > configured-inputs.sha256
    '')
    (command "ghc.build-configuration" ''
      cat > mk/build.mk <<'BUILD'
      GhcUnregisterised = ${yesNo final.unregisterised}
      GhcWithNativeCodeGen = ${yesNo (!final.unregisterised)}
      GhcWithInterpreter = ${yesNo (!profiledCompiler)}
      GhciWithDebugger = ${yesNo (!profiledCompiler)}
      GhcWithSMP = ${yesNo (!final.unregisterised)}
      GhcThreaded = YES
      GhcProfiled = ${yesNo profiledCompiler}
      GhcDynamic = ${yesNo dynamicCompiler}
      DYNAMIC_GHC_PROGRAMS = ${yesNo dynamicCompiler}
      DYNAMIC_TOO = YES
      GhcDebugged = ${yesNo final.debuggedCompiler}
      INTEGER_LIBRARY = ${final.integerLibrary}
      UseSystemLibFFI = NO
      InstallExtraPackages = YES
      SplitObjs = ${yesNo (!final.unregisterised)}
      GhcLibWays = ${lib.concatStringsSep " " final.buildFeatures.libraryWays}
      GhcRTSWays = ${
        lib.concatStringsSep " " (
          builtins.filter (
            way: !(builtins.elem way final.buildFeatures.libraryWays)
          ) final.buildFeatures.runtimeWays
        )
      }
      BuildSharedLibs = YES
      GhcLibHcOpts = -O2 ${hcflags}
      GhcStage1HcOpts = -O ${hcflags} ${lib.optionalString final.compilerAssertions "-DDEBUG"}
      GhcStage2HcOpts = -O2 ${hcflags} ${lib.optionalString final.compilerAssertions "-DDEBUG"}
      SRC_CC_OPTS += ${cflags}
      # Each package owns its language extensions. In particular, XHTML's
      # infix attribute operator must retain its Haskell98 parsing rules.
      SRC_HC_OPTS += ${hcflags}
      # Bootstrap ghc-cabal bypasses package-config.mk's RTS option policy.
      utils/ghc-cabal_dist_EXTRA_HC_OPTS += -rtsopts
      SRC_LD_OPTS += ${libraryFlags}
      # The build-only launcher isolates Happy from compiler RTS settings.
      HAPPY = $(TOP)/compiler-tmp/happy
      compiler_ALEX_OPTS += --latin1
      rts_dist_debug_dyn_LD_OPTS += -lbfd -lsframe -liberty -lz -lzstd
      rts_dist_thr_debug_dyn_LD_OPTS += -lbfd -lsframe -liberty -lz -lzstd
      SRC_HSC2HS_OPTS += --cflag=-std=gnu89 --cflag=-fwrapv --cflag=-fno-strict-aliasing --cflag=-D_GNU_SOURCE
      libraries/terminfo_CONFIGURE_OPTS += --configure-option=--with-curses-includes=${final.ncurses}/include --configure-option=--with-curses-libraries=${final.ncurses}/lib
      libraries/vector_CONFIGURE_OPTS += -fboundschecks -funsafechecks -finternalchecks
      ${lib.optionalString (!usesGmp) "libraries/base_CONFIGURE_OPTS += -finteger-simple"}
      ${lib.optionalString (!usesGmp) "libraries/bytestring_CONFIGURE_OPTS += -finteger-simple"}
      GhcRtsWithPapi = NO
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
      # Happy retains its upstream safe-only RTS policy. The compiler's
      # GHCRTS stack budget must not leak into this external generator.
      cat > compiler-tmp/happy <<'HAPPY'
      #!${final.runtime.shell}/bin/bash
      unset GHCRTS
      exec ${final.happy}/bin/happy "$@"
      HAPPY
      chmod +x compiler-tmp/happy
      export HappyCmd=${final.happy}/bin/happy AlexCmd=${final.alex}/bin/alex
      export CFLAGS='-O ${cflags}'
      export CPPFLAGS="${includeFlags}''${CPPFLAGS:+ $CPPFLAGS}"
      export LDFLAGS="${libraryFlags}''${LDFLAGS:+ $LDFLAGS}"
      export LIBS='-lsframe -lz -lzstd'
      # Installed settings are executable provider metadata, including touch.
      ${tools.sed}/bin/sed -i \
        -e 's|@SettingsCCompilerCommand@|${final.runtime.compiler}/bin/gcc|g' \
        -e 's|@SettingsArCommand@|${final.runtime.binutils}/bin/ar|g' \
        -e 's|@SettingsPerlCommand@|${final.runtime.perl}/bin/perl|g' \
        -e 's|@SettingsTouchCommand@|${final.runtime.coreutils}/bin/touch|g' \
        -e 's|@SettingsDllWrapCommand@|${final.runtime.coreutils}/bin/false|g' \
        -e 's|@SettingsWindresCommand@|${final.runtime.coreutils}/bin/false|g' \
        -e 's|@SettingsLlcCommand@|${final.llvm}/bin/llc|g' \
        -e 's|@SettingsOptCommand@|${final.llvm}/bin/opt|g' settings.in
      ${final.runtime.shell}/bin/bash ./configure --prefix="$out" \
        --with-ghc=${final.bootGhc}/bin/ghc --with-gcc=${final.runtime.compiler}/bin/gcc \
        --host=x86_64-unknown-linux --build=x86_64-unknown-linux --target=x86_64-unknown-linux \
        ${lib.optionalString final.unregisterised "--enable-unregisterised"} \
        --with-gmp-includes=${final.gmp}/include --with-gmp-libraries=${final.gmp}/lib
      # Platform assignments moved to project.mk in the ghc.mk source era.
      # GMP discovery belongs to integer-gmp's later Cabal configure phase.
      ${tools.grep}/bin/grep -E '^HostArch_CPP[[:space:]]*=[[:space:]]*x86_64$' mk/project.mk
      ${tools.grep}/bin/grep -F -x 'GMP_INCLUDE_DIRS = ${final.gmp}/include' mk/config.mk
      ${tools.grep}/bin/grep -F -x 'GMP_LIB_DIRS = ${final.gmp}/lib' mk/config.mk
      # This era records GNU linker capability, not the retired LD_X flag.
      ${tools.grep}/bin/grep -E '^LdIsGNULd[[:space:]]*=[[:space:]]*YES$' mk/config.mk
      ${tools.grep}/bin/grep -F -x ' ("Unregisterised", "${yesNo final.unregisterised}"),' settings
      ${tools.grep}/bin/grep -E '^#define HAVE_LIBBFD 1$' mk/config.h
      ${tools.grep}/bin/grep -E '^#define HAVE_LIBIBERTY 1$' mk/config.h
      ${tools.grep}/bin/grep -E '^#define HAVE_BFD_H 1$' mk/config.h
      ${tools.grep}/bin/grep -E '^HAPPY[[:space:]]*=[[:space:]]*${final.happy}/bin/happy$' mk/config.mk
      ${tools.grep}/bin/grep -E '^ALEX[[:space:]]*=[[:space:]]*${final.alex}/bin/alex$' mk/config.mk
      sha256sum mk/config.mk mk/config.h mk/project.mk mk/build.mk settings.in settings compiler-tmp/happy >> configured-inputs.sha256
    '')
    (command "ghc.original-build" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
      export CONFIG_SHELL=${final.runtime.shell}/bin/bash SHELL=${final.runtime.shell}/bin/bash
      # Runtime stack limits belong to the invoked tools, not HC options:
      # rules/haddock.mk forwards HC options to Haddock's GHC API parser.
      # The boot compiler supports GHCRTS; package-config.mk enables RTS
      # options for ordinary tools, and mk/build.mk covers bootstrap ghc-cabal.
      export GHCRTS=-K50M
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
      test -s "$out/${final.sourceLayout.haddockDataDirectory}/html/Ocean.std-theme/ocean.css"
      for way in ${lib.concatStringsSep " " final.buildFeatures.runtimeWays}; do
        case "$way" in
          v) suffix=.a ;;
          *dyn) prefix=''${way%_dyn}; test "$way" != dyn || prefix=; suffix="''${prefix:+_$prefix}-ghc${version}.so" ;;
          *) suffix="_$way.a" ;;
        esac
        test -s "$out/${final.sourceLayout.topDirectory}/rts-1.0/libHSrts$suffix"
      done
      # Cabal's original install does not know the new combined p_dyn way.
      # Its source-owned extension must install both module interfaces and DSOs.
      for name in base ${final.integerLibrary} ghc; do
        "$out/bin/ghc-pkg" field "$name" import-dirs --simple-output > import-directories.txt
        found=0
        for directory in $(cat import-directories.txt); do
          if test -d "$directory" && test -n "$(find "$directory" -name '*.p_dyn_hi' -print -quit)"; then
            found=1
          fi
        done
        test "$found" = 1
        for library in $("$out/bin/ghc-pkg" field "$name" hs-libraries --simple-output); do
          test -n "$(find "$out/${final.sourceLayout.topDirectory}" -name "lib''${library}_p-ghc7.8.4.so" -print -quit)"
        done
      done
      test -x "$out/bin/ghctags"
      for name in ${lib.concatStringsSep " " final.buildFeatures.enabledPackages}; do
        "$out/bin/ghc-pkg" --simple-output list "$name" | ${tools.grep}/bin/grep -E "(^| )$name-[0-9]" >&2
      done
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
      cp bootstrap-reference/ghc78/default.nix "$out/share/doc/ghc/REFERENCE-ghc78.nix"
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
        "bin/ghc-7.8.4"
        "bin/ghc-pkg-7.8.4"
        "bin/hpc"
        "bin/hsc2hs"
        "bin/runghc-7.8.4"
        "bin/ghctags"
        "bin/haddock-ghc-7.8.4"
        "lib/ghc-7.8.4/settings"
        "lib/ghc-7.8.4/package.conf.d"
        "share/doc/ghc/config.mk"
        "share/doc/ghc/build-logs"
      ]
      ++ lib.optional final.buildFeatures.ghci "bin/ghci-7.8.4";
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
            tools.findutils
            tools.patchelf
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
        # GHC's dynamic package SONAMEs live in versioned package directories.
        # Bind the complete installed provider set for dynamic hosts and GHCi.
        selfPaths="$out/${final.sourceLayout.topDirectory}"
        find "$out/${final.sourceLayout.topDirectory}" -type f -name 'libHS*.so' -printf '%h\n' | sort -u > haskell-library-directories.txt
        test -s haskell-library-directories.txt
        while IFS= read -r directory; do
          test "$directory" = "$out/${final.sourceLayout.topDirectory}" || selfPaths="$selfPaths:$directory"
        done < haskell-library-directories.txt
        # Bundled libffi.so.6 is installed alongside RTS, inside rts-1.0.
        find "$out/lib" -type f -print0 | while IFS= read -r -d "" file; do
          case "$(head -c 4 "$file")" in
            $'\177ELF')
              if rpath=$(${tools.patchelf}/bin/patchelf --print-rpath "$file" 2>/dev/null); then
                ${tools.patchelf}/bin/patchelf --set-rpath "$selfPaths''${rpath:+:$rpath}" "$file"
              fi
              ;;
          esac
        done
        test -s "$out/${final.sourceLayout.topDirectory}/rts-1.0/libffi.so.6"
        db="$out/${final.sourceLayout.packageDatabase}"
        pkg="$out/${final.sourceLayout.packageManager}"
        "$pkg" --global --global-package-db="$db" recache
        ${lib.concatStringsSep "\n" (
          lib.mapAttrsToList (name: libraries: ''
            "$pkg" --global --global-package-db="$db" describe ${name} > ${name}.original
            test "$(${tools.grep}/bin/grep -c '^ld-options:' ${name}.original)" = 1
            test "$(${tools.grep}/bin/grep -c '^library-dirs:' ${name}.original)" = 1
            ${tools.sed}/bin/sed -e 's|^library-dirs:[[:space:]]*|library-dirs: ${
              lib.concatMapStrings (p: ''"${p}/lib" '') libraries
            }|' -e 's|^ld-options:[[:space:]]*|ld-options: ${
              lib.concatMapStrings (p: ''"-Wl,-rpath,${p}/lib" '') libraries
            }|' \
              ${name}.original > ${name}.bound
            "$pkg" --global --global-package-db="$db" update ${name}.bound
          '') final.installedInterface.packageRuntimeLibraries
        )}
        "$pkg" --global --global-package-db="$db" check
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
    description = "Native source GHC7.8.4 with C/NCG/LLVM, dynamic GHCi, full optional libraries and static/profiled/dynamic/combined Integer ABI profiles";
    homepage = "https://downloads.haskell.org/~ghc/7.8.4/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
