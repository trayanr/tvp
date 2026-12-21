# Complete GHC8.0.2 procedure adapted from Andrea Bedini's ghc80/default.nix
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
  # Nullable providers expose source-supported integrations without pretending
  # their missing native dependency work has already been fulfilled.
  libdw ? null,
  sphinx ? null,
  hscolour ? null,
  tex ? null,
  sourcePatches ? [
    ./patches/8.0.2/0001-native-provider-and-library-ways.patch
    ./patches/8.0.2/0002-stage1-rts-configuration.patch
    ./patches/8.0.2/0003-simplify-coercion-beta-substitution.patch
    ./patches/8.0.2/0004-imported-cost-centre-pic.patch
    ./patches/8.0.2/0005-independent-extra-libraries.patch
    ./patches/8.0.2/0006-vector-list-conversion-disambiguation.patch
    ./patches/8.0.2/0007-iserv-export-dynamic.patch
    ./patches/8.0.2/0008-profiled-constructor-info-tables.patch
    ./patches/8.0.2/0009-profiled-dynamic-iserv.patch
    ./patches/8.0.2/0010-remove-orphan-interface-self-dependency.patch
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
  cflags = "-std=gnu11 -fwrapv -fno-strict-aliasing -D_GNU_SOURCE -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
  hcflags = "-optc-std=gnu11 -optc-fwrapv -optc-fno-strict-aliasing -optc-D_GNU_SOURCE -optc-Wno-error=implicit-function-declaration -optc-Wno-error=implicit-int -optc-Wno-error=int-conversion -optc-Wno-error=incompatible-pointer-types";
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
    libdw
    sphinx
    hscolour
    tex
    profile
    integerLibrary
    unregisterised
    debuggedCompiler
    compilerAssertions
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-8.0.2";
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-8.0.2";
    rtsDirectory = "lib/ghc-8.0.2/rts";
    nativeExecutable = "lib/ghc-8.0.2/bin/ghc";
    nativePackageManager = "lib/ghc-8.0.2/bin/ghc-pkg";
    packageDatabase = "lib/ghc-8.0.2/package.conf.d";
    headerDirectory = "lib/ghc-8.0.2/include";
    hsc2hs = "bin/hsc2hs";
    hsc2hsTemplate = "lib/ghc-8.0.2/template-hsc.h";
    haddock = "bin/haddock";
    haddockDataDirectory = "lib/ghc-8.0.2";
    hpc = "bin/hpc";
    ghctags = "bin/ghctags";
    externalInterpreter = "lib/ghc-8.0.2/bin/ghc-iserv";
    externalInterpreterProfiling = "lib/ghc-8.0.2/bin/ghc-iserv-prof";
    externalInterpreterDynamic = "lib/ghc-8.0.2/bin/ghc-iserv-dyn";
    externalInterpreterProfilingDynamic = "lib/ghc-8.0.2/bin/ghc-iserv-prof-dyn";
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
    ghci = true;
    interpreter = true;
    externalInterpreter = true;
    externalInterpreterDefault = profiledCompiler;
    debugger = !profiledCompiler;
    templateHaskell = true;
    interpreterRestriction = "GHC8 external interpreter helpers execute vanilla, profiled, dynamic and combined profiled/dynamic code in all host profiles. Profiled compiler wrappers default to -fexternal-interpreter. Upstream external mode does not support the interactive debugger; static/dynamic ordinary hosts retain the internal debugger.";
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
    dynamicInterpreterRestriction = "Combined profiled/dynamic external interpretation uses an ABI-matched ghc-iserv-prof-dyn linked to profiled shared libraries; the other three target ways retain their separate helpers. Combined compiler hosting retains assertions; -debug is unavailable because upstream defines no debug_p_dyn RTS way.";
    parallelArrays = false;
    dataParallel = false;
    dataParallelHaskell = false;
    dataParallelRestriction = "Exact GHC8.0.2 DPH gitlink 33eb2fb7e178c18f2afd0d537d791d021ff75231 requires base4.8, template-haskell2.10, ghc-prim0.3 and ghc7.*, whereas GHC8 owns base4.9/TH2.11/ghc-prim0.5. The preserved source is incompatible; no bound relaxation or substitute revision is applied.";
    dphBackends = [ ];
    vector = true;
    vectorChecks = {
      bounds = true;
      unsafe = true;
      internal = true;
    };
    bundledLibffi = "3.2.1";
    bundledLibffiSource = "libffi-tarballs/libffi-3.2.1.tar.gz";
    bundledLibffiSHA256 = "d06ebb8e1d9a22d19e38d63fdb83954253f39bedc5d46232a05645685722ca37";
    ffiProviderChoice = "Upstream bundled libffi3.2.1 supplies shared SONAME6 and static Cffi ways from the verified GHC source archive. System libffi is an alternative provider of the same installed interface.";
    bfdDebugging = true;
    dwarfUnwinding = final.libdw != null;
    dwarfUnwindingRestriction = "GhcRtsWithLibdw requires native elfutils/libdw and dwfl_attach_state, tracked on #608; enable the nullable declared provider when qualified.";
    haddock = true;
    haddockVersion = "2.17.3";
    libraryDocumentation = true;
    sourceColouring = final.hscolour != null;
    sourceColouringRestriction = "HsColour source-rendered Haddock requires native HsColour, tracked on #582; ordinary Haddock and library HTML remain enabled.";
    renderedDocumentation = final.sphinx != null;
    documentationHTML = final.sphinx != null;
    documentationMan = final.sphinx != null;
    documentationPDF = final.sphinx != null && final.tex != null;
    renderedDocumentationRestriction = "Authored manuals and Haddock HTML are installed. Sphinx HTML/man requires native Sphinx (#606); XeLaTeX/makeindex PDF additionally requires native TeX (#516). Nullable providers are explicit build inputs.";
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
      "time"
      "directory"
      "process"
      "hpc"
      "pretty"
      "template-haskell"
      "ghc-boot-th"
      "ghc-boot"
      "ghci"
      "Cabal"
      "binary"
      "hoopl"
      "xhtml"
      "transformers"
      "terminfo"
      "haskeline"
      "ghc"
      "rts"
      "parallel"
      "stm"
      "random"
      "primitive"
      "vector"
    ];
    compatibilityPackages = [ ];
    outstandingPackages = [
      "dph-base"
      "dph-prim-interface"
      "dph-prim-seq"
      "dph-prim-par"
      "dph-lifted-base"
      "dph-lifted-boxed"
      "dph-lifted-copy"
      "dph-lifted-vseg"
    ];
    generatedSources = [
      "compiler/cmm/CmmLex.hs"
      "compiler/cmm/CmmParse.hs"
      "compiler/parser/Lexer.hs"
      "compiler/parser/Parser.hs"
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
      rts = [
        final.bfd
      ]
      ++ final.bfd.development.libraries
      ++ lib.optional (final.libdw != null) final.libdw;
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
      tools.python
    ]
    ++ builtins.filter (p: p != null) [
      final.sphinx
      final.hscolour
      final.tex
    ];
    libraries = [
      final.gmp
      final.ncurses
      final.bfd
    ]
    ++ final.bfd.development.libraries
    ++ lib.optional (final.libdw != null) final.libdw;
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
      ++ final.bfd.development.libraries
      ++ lib.optional (final.libdw != null) final.libdw;
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision;
    author = "Andrea Bedini";
    role = "GHC8.0 original configure/ghc.mk/install and authored parser regeneration procedure";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "xz";
    })
    (command "ghc.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0
      test -s compiler/parser/Parser.y.source
      test -s libraries/integer-simple/integer-simple.cabal
      printf '%s  %s\n' '${final.buildFeatures.bundledLibffiSHA256}' '${final.buildFeatures.bundledLibffiSource}' | sha256sum -c -
      # Optional repositories named by upstream packages are source inputs.
      # Reproduce boot's package makefiles without regenerating release configure.
      ${lib.concatMapStringsSep "\n" (extra: ''
        mkdir -p libraries/${extra.name}
        tar -xzf ${extra.src} --strip-components=1 -C libraries/${extra.name}
      '') final.extraSources}
      for relative in random primitive vector parallel stm; do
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
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir bootstrap-reference shipped compiler-tmp build-logs
      export TMPDIR="$PWD/compiler-tmp"
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc80/default.nix bootstrap-reference/common/regen-parsers.sh \
        bootstrap-reference/common/cmp-regenerated.sh bootstrap-reference/LICENSE > reference-inputs.sha256
      for patch in ${lib.concatMapStringsSep " " (p: "${p}") final.sourcePatches}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      ${tools.sed}/bin/sed -i 's|@TVP_BASH@|${final.runtime.shell}/bin/bash|g' \
        libraries/process/System/Process/Posix.hs libraries/unix/cbits/execvpe.c \
        libraries/Cabal/Cabal/Distribution/Simple/Program/Script.hs
      if ${tools.grep}/bin/grep -F '@TVP_BASH@' libraries/process/System/Process/Posix.hs \
        libraries/unix/cbits/execvpe.c libraries/Cabal/Cabal/Distribution/Simple/Program/Script.hs; then exit 1; fi
      # Source archives carry a precompiled ghc-pwd seed; rebuild from authored Haskell.
      rm -rf utils/ghc-pwd/dist-boot
      SHIPPED="$PWD/shipped" ${final.runtime.shell}/bin/bash bootstrap-reference/common/regen-parsers.sh
      # Haddock2.17 owns a handwritten parser; only the seven actual
      # compiler/hpc/genprimopcode grammar products are regenerated.
      test "$(find shipped -type f | wc -l)" = 7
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
      sha256sum configure.ac configure aclocal.m4 Makefile ghc.mk packages compiler/ghc.mk ghc/ghc.mk compiler/deSugar/Desugar.hs \
        libffi/ghc.mk rts/ghc.mk driver/split/ghc-split.lprl utils/ghctags/ghctags.wrapper \
        utils/hsc2hs/ghc.mk utils/haddock/ghc.mk utils/ghctags/ghc.mk \
        compiler/main/DynFlags.hs compiler/main/DriverPipeline.hs compiler/main/Packages.hs \
        compiler/nativeGen/X86/Ppr.hs compiler/cmm/CLabel.hs \
        compiler/simplCore/Simplify.hs compiler/types/TyCoRep.hs includes/Rts.h \
        libraries/vector/Data/Vector.hs libraries/process/System/Process/Posix.hs libraries/unix/include/execvpe.h \
        libraries/unix/cbits/execvpe.c libraries/unix/configure.ac libraries/unix/configure \
        rts/package.conf.in rules/build-package-way.mk rules/build-package.mk \
        rules/distdir-way-opts.mk iserv/ghc.mk compiler/ghci/GHCi.hs ghc/ghc.wrapper \
        libraries/Cabal/Cabal/Distribution/Simple/GHC.hs \
        libraries/Cabal/Cabal/Distribution/Simple/Program/Script.hs ghc/hschooks.c \
        compiler/ghci/Linker.hs compiler/ghci/ByteCodeLink.hs compiler/ghci/ByteCodeItbls.hs \
        libraries/ghci/GHCi/InfoTable.hsc libraries/ghci/GHCi/Message.hs libraries/ghci/GHCi/Run.hs \
        rules/cmm-suffix-rules.mk rts/Linker.c \
        rts/sm/Sweep.c rts/Trace.h rts/Capability.c rts/Schedule.c > configured-inputs.sha256
    '')
    (command "ghc.build-configuration" ''
      cat > mk/build.mk <<'BUILD'
      GhcUnregisterised = ${yesNo final.unregisterised}
      GhcWithNativeCodeGen = ${yesNo (!final.unregisterised)}
      GhcWithInterpreter = YES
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
      BUILD_EXTRA_PKGS = YES
      BUILD_DPH = NO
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
      SRC_HSC2HS_OPTS += --cflag=-std=gnu11 --cflag=-fwrapv --cflag=-fno-strict-aliasing --cflag=-D_GNU_SOURCE
      libraries/terminfo_CONFIGURE_OPTS += --configure-option=--with-curses-includes=${final.ncurses}/include --configure-option=--with-curses-libraries=${final.ncurses}/lib
      libraries/vector_CONFIGURE_OPTS += -fboundschecks -funsafechecks -finternalchecks
      ${lib.optionalString (!usesGmp) "libraries/base_CONFIGURE_OPTS += -finteger-simple"}
      ${lib.optionalString (!usesGmp) "libraries/bytestring_CONFIGURE_OPTS += -finteger-simple"}
      GhcRtsWithLibdw = ${yesNo (final.libdw != null)}
      HADDOCK_DOCS = YES
      HSCOLOUR_SRCS = ${yesNo (final.hscolour != null)}
      BUILD_SPHINX_HTML = ${yesNo (final.sphinx != null)}
      BUILD_SPHINX_PDF = ${yesNo (final.sphinx != null && final.tex != null)}
      BUILD_MAN = ${yesNo (final.sphinx != null)}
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
      # Private caller-local templates follow Happy's original GHC CPP setup.
      # Canonical MicroHs Happy templates and their outputs are unchanged.
      ${tools.python}/bin/python3 -B ${./native/prepare-happy-8.0.2.py} \
        ${final.happy} ${final.bootGhc}/bin/ghc "$PWD/compiler-tmp/happy-templates"
      cat > compiler-tmp/happy <<HAPPY
      #!${final.runtime.shell}/bin/bash
      unset GHCRTS
      exec ${final.happy}/bin/happy +RTS -K8M -RTS -t"$PWD/compiler-tmp/happy-templates" "\$@"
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
        --enable-bfd-debug ${lib.optionalString (final.libdw != null) "--enable-libdw"} \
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
      test -x "$out/${final.sourceLayout.externalInterpreter}"
      test -x "$out/${final.sourceLayout.externalInterpreterProfiling}"
      test -x "$out/${final.sourceLayout.externalInterpreterDynamic}"
      test -x "$out/${final.sourceLayout.externalInterpreterProfilingDynamic}"
      for way in ${lib.concatStringsSep " " final.buildFeatures.runtimeWays}; do
        case "$way" in
          v) suffix=.a ;;
          *dyn) prefix=''${way%_dyn}; test "$way" != dyn || prefix=; suffix="''${prefix:+_$prefix}-ghc${version}.so" ;;
          *) suffix="_$way.a" ;;
        esac
        test -s "$out/${final.sourceLayout.rtsDirectory}/libHSrts$suffix" || {
          printf 'ghc: missing installed RTS way %s at %s\n' "$way" "$out/${final.sourceLayout.rtsDirectory}/libHSrts$suffix" >&2
          exit 1
        }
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
          test -n "$(find "$out/${final.sourceLayout.topDirectory}" -name "lib''${library}_p-ghc8.0.2.so" -print -quit)"
        done
      done
      test -x "$out/bin/ghctags"
      for name in ${lib.concatStringsSep " " final.buildFeatures.enabledPackages}; do
        "$out/bin/ghc-pkg" --simple-output list "$name" | ${tools.grep}/bin/grep -E "(^| )$name-[0-9]" >&2 || {
          printf 'ghc: missing installed package %s\n' "$name" >&2
          exit 1
        }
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
        normalize_generated "shipped/$generated" > generated-reference.normalized
        normalize_generated "$actual" > generated-candidate.normalized
        cmp generated-reference.normalized generated-candidate.normalized
        while IFS= read -r candidate; do
          normalize_generated "$candidate" > generated-candidate.normalized
          cmp generated-reference.normalized generated-candidate.normalized
        done < generated-candidates.txt
        sha256sum "$actual" >> generated-inputs.sha256
        install -Dm644 "shipped/$generated" "$out/${final.sourceLayout.sourceComparisonDirectory}/shipped/$generated"
        install -Dm644 "$actual" "$out/${final.sourceLayout.sourceComparisonDirectory}/regenerated/$generated"
      done
      cp generated-inputs.sha256 "$out/share/doc/ghc/"
      cp compiler-tmp/happy-templates/tvp-preparation.json "$out/share/doc/ghc/happy-template-preparation.json"
      cp -r build-logs "$out/share/doc/ghc/"
      cp mk/config.mk mk/build.mk "$out/share/doc/ghc/"
      cp bootstrap-reference/ghc80/default.nix "$out/share/doc/ghc/REFERENCE-ghc80.nix"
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
        "bin/ghc-8.0.2"
        "bin/ghc-pkg-8.0.2"
        "bin/hpc"
        "bin/hsc2hs"
        "bin/runghc-8.0.2"
        "bin/ghctags"
        "bin/haddock-ghc-8.0.2"
        "lib/ghc-8.0.2/settings"
        "lib/ghc-8.0.2/platformConstants"
        "lib/ghc-8.0.2/package.conf.d"
        "share/doc/ghc/config.mk"
        "share/doc/ghc/build-logs"
      ]
      ++ lib.optional final.buildFeatures.ghci "bin/ghci-8.0.2";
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
        # This source era installs bundled libffi.so.6 alongside RTS in rts/.
        find "$out/lib" -type f -print0 | while IFS= read -r -d "" file; do
          case "$(head -c 4 "$file")" in
            $'\177ELF')
              if rpath=$(${tools.patchelf}/bin/patchelf --print-rpath "$file" 2>/dev/null); then
                ${tools.patchelf}/bin/patchelf --set-rpath "$selfPaths''${rpath:+:$rpath}" "$file"
              fi
              ;;
          esac
        done
        test -s "$out/${final.sourceLayout.rtsDirectory}/libffi.so.6"
        db="$out/${final.sourceLayout.packageDatabase}"
        pkg="$out/${final.sourceLayout.packageManager}"
        "$pkg" --global --global-package-db="$db" recache
        ${lib.concatStringsSep "\n" (
          lib.mapAttrsToList (name: libraries: ''
            "$pkg" --global --global-package-db="$db" describe ${name} > ${name}.original
            # GHC8 omits an empty ld-options field when rendering a package.
            # Restore that empty field before prepending declared providers;
            # read errors and duplicate fields must still fail validation.
            ldOptions=$(${tools.grep}/bin/grep -c '^ld-options:' ${name}.original) || {
              ldOptionsStatus=$?
              test "$ldOptionsStatus" = 1
              test "$ldOptions" = 0
            }
            if test "$ldOptions" = 0; then
              printf '\nld-options:\n' >> ${name}.original
            fi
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
    description = "Native source GHC8.0.2 with C/NCG/LLVM, external interpreter, compatible optional libraries and static/profiled/dynamic/combined Integer ABI profiles";
    homepage = "https://downloads.haskell.org/~ghc/8.0.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
