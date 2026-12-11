# Complete GHC6.6 procedure adapted from Andrea Bedini's ghc66/ghc.nix,
# revision 5ae701d7bc208637aee225dfd11d606718cf218c. Attribution/license:
# bootstrap/haskell. TVP owns provider choices, full compatible features,
# explicit source repairs and the artifact/finalization boundary.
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
  readline,
  ncurses,
  libx11,
  libxext,
  libsm,
  libice,
  xorgproto,
  extralibsSource,
  referenceSource,
  referenceRevision,
  sourcePatches ? [ ],
  profile ? "registered",
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  registered = final.profile == "registered";
  yesNo = value: if value then "YES" else "NO";
  cflags = "-std=gnu89 -fwrapv -fno-strict-aliasing -fno-pie -D_GNU_SOURCE -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
  hcflags = "-optc-std=gnu89 -optc-fwrapv -optc-fno-strict-aliasing -optc-fno-pie -optc-D_GNU_SOURCE -optc-Wno-error=implicit-function-declaration -optc-Wno-error=implicit-int -optc-Wno-error=int-conversion -optc-Wno-error=incompatible-pointer-types -optl-no-pie";
  includeFlags = lib.concatStringsSep " " (map (p: "-I${p}/include") final.environment.libraries);
  libraryFlags = lib.concatStringsSep " " (
    map (p: "-L${p}/lib -Wl,-rpath,${p}/lib") final.runtime.libraries
  );
  x11Headers = map (p: "-I${p}/include") [
    final.libx11
    final.libxext
    final.libsm
    final.libice
    final.xorgproto
  ];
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
in
assert builtins.elem profile [
  "registered"
  "unregisterised"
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
    readline
    ncurses
    libx11
    libxext
    libsm
    libice
    xorgproto
    extralibsSource
    referenceSource
    referenceRevision
    sourcePatches
    profile
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.6";
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-6.6";
    nativeExecutable = "lib/ghc-6.6/ghc-6.6";
    nativePackageManager = "lib/ghc-6.6/ghc-pkg.bin";
    packageDatabase = "lib/ghc-6.6/package.conf";
    headerDirectory = "lib/ghc-6.6/include";
    hsc2hs = "bin/hsc2hs";
    buildLogs = "share/doc/ghc/build-logs";
    sourceComparisonDirectory = "share/doc/ghc/source-comparison";
  };
  buildFeatures = {
    inherit (final) profile;
    inherit registered;
    unregisterised = !registered;
    originalConfigureInstallation = true;
    nativeCompilerStages = 2;
    viaCBackend = true;
    nativeCodeGenerator = registered;
    ghci = true;
    interpreter = true;
    templateHaskell = true;
    smp = registered;
    splitObjects = registered;
    readline = true;
    terminalLibrary = final.ncurses.specification.installedInterface.libName;
    unix = true;
    network = true;
    x11 = true;
    hgl = true;
    profiling = true;
    ticky = false;
    tickyRestriction = "GHC6.6 CgTicky allocation routines explicitly panic with ToDo, and StgMiscClosures passes an argument to the zero-arity TICK_ENT_PERM_IND macro. A compiler/RTS source port remains outstanding on #491; neither ABI has qualified ticky support.";
    debug = true;
    libraryWays = [
      "p"
    ];
    runtimeWays = [
      "p"
      "thr"
      "thr_p"
      "debug"
      "debug_p"
      "thr_debug"
      "thr_debug_p"
    ];
    rtsWays = final.buildFeatures.runtimeWays;
    threadedProfiling = false;
    threadedProfilingRestriction = "GHC6.6 StaticFlags.allowed_combination rejects WayThreaded with WayProf, including the debug combination, despite the supported RTS archive rules; source-driver repair remains outstanding on #491.";
    compilerProfiling = false;
    compilerProfilingRestriction = "The original compiler Makefile.ghcbin adds -threaded, so GhcCompilerWays=p hits the same verified GHC6.6 driver rejection; profiling the compiler itself remains outstanding on #491.";
    dynamicHaskellLibraries = false;
    dynamicHaskellLibrariesRestriction = "GHC6.6's Unix Haskell dynamic-library interface is documented unfinished; x86_64 PIC reaches initializePicBase's panic because only Darwin, PowerPC Linux and i386 Linux branches exist. A matching PIC/RTS/shared-link port remains on #491; this is not a restriction on later eras.";
    granSim = false;
    granSimRestriction = "GHC6.6 Schedule passes evac to markSparkQueue(void), whose implementation still uses MarkRoot; driver also names an absent concurrent package. Collector/scheduler port remains on #491.";
    pvmParallel = false;
    pvmRestriction = "GHC6.6 PAR source interfaces conflict and PVM provider is missing; exact source/provider work remains on #491.";
    parallelArrays = false;
    parallelArraysRestriction = "Official GHC6.6 release notes explicitly state -fparr is broken.";
    graphics = true;
    openGL = false;
    glut = false;
    openAL = false;
    alut = false;
    objectIO = false;
    renderedDocumentation = false;
    haddock = false;
    externalBinaryHaskellSeed = false;
    enabledPackages = [
      "base"
      "haskell98"
      "template-haskell"
      "readline"
      "regex-base"
      "regex-posix"
      "regex-compat"
      "parsec"
      "Cabal"
      "unix"
      "haskell-src"
      "html"
      "network"
      "QuickCheck"
      "HUnit"
      "mtl"
      "fgl"
      "X11"
      "time"
      "HGL"
      "stm"
      "xhtml"
      "cgi"
      "arrows"
      "ghc"
      "rts"
    ];
    outstandingPackages = [
      "OpenGL"
      "GLUT"
      "OpenAL"
      "ALUT"
      "ObjectIO"
    ];
    generatedSources = [
      "compiler/parser/Parser.y"
      "compiler/parser/Parser.hs"
      "compiler/parser/ParserCore.hs"
      "compiler/parser/Lexer.hs"
      "compiler/cmm/CmmParse.hs"
      "compiler/cmm/CmmLex.hs"
      "compiler/main/ParsePkgConf.hs"
      "libraries/haskell-src/Language/Haskell/Parser.hs"
    ];
  };
  installedInterface = {
    compilerLibrary = true;
    developmentInterfaces = true;
    inherit (final.buildFeatures) enabledPackages;
    packageRuntimeLibraries = {
      rts = [ final.gmp ];
      readline = [
        final.readline
        final.ncurses
      ];
      X11 = [ final.libx11 ];
    };
    packageLinkLibraries.X11 = final.libx11.specification.runtime.libraries;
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
      final.readline
      final.ncurses
      final.libx11
      final.libxext
      final.libsm
      final.libice
      final.xorgproto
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
      final.readline
      final.ncurses
      final.libx11
      final.libxext
      final.libsm
      final.libice
    ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision;
    author = "Andrea Bedini";
    role = "GHC6.6 native configure/Make/install and authored generator source comparison procedure";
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
      test -s compiler/parser/Parser.y.pp
      test -s libraries/arrows/arrows.cabal
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir bootstrap-reference shipped compiler-tmp build-logs
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc66/ghc.nix bootstrap-reference/ghc66/ghc-6.6-by-622.patch \
        bootstrap-reference/ghc66/cmp-generated.sh bootstrap-reference/LICENSE > reference-inputs.sha256
      for generated in ${lib.concatStringsSep " " final.buildFeatures.generatedSources}; do
        test -s "$generated"
        mkdir -p "shipped/''${generated%/*}"
        mv "$generated" "shipped/$generated"
      done
      for patch in ${lib.concatMapStringsSep " " (p: "${p}") final.sourcePatches}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      test "$(${tools.grep}/bin/grep -c -F '@TVP_BASH@' libraries/base/System/Process/Internals.hs)" = 1
      ${tools.sed}/bin/sed -i 's|@TVP_BASH@|${final.runtime.shell}/bin/bash|g' \
        libraries/base/System/Process/Internals.hs libraries/base/cbits/execvpe.c
      if ${tools.grep}/bin/grep -F '@TVP_BASH@' libraries/base/System/Process/Internals.hs libraries/base/cbits/execvpe.c; then exit 1; fi
      # Upstream creates this script from a literal rather than SHELL.
      test "$(${tools.grep}/bin/grep -c -F "echo '#!/bin/sh'" compiler/Makefile)" = 1
      ${tools.sed}/bin/sed -i 's|#!/bin/sh|#!${final.runtime.shell}/bin/bash|' compiler/Makefile
      # The extra archive includes arrows but the top Makefile omits it.
      test "$(${tools.grep}/bin/grep -c -F 'SUBDIRS += $(wildcard mtl)' libraries/Makefile)" = 1
      ${tools.sed}/bin/sed -i '/^SUBDIRS += $(wildcard mtl)$/a\SUBDIRS += $(wildcard arrows)' libraries/Makefile
      cp ${final.gmp}/include/gmp.h rts/gmp/gmp.h
      cp ${final.gmp}/include/gmp.h includes/gmp.h
      # The official extralibs archive also ships HGL profiling objects and
      # interfaces referring to the previous X11 package. Rebuild both ways.
      find compiler libraries compat utils rts includes -type f \
        \( -name '*.o' -o -name '*.hi' -o -name '*.p_o' -o -name '*.p_hi' -o -name '*.a' \) -delete
      find compiler libraries -type f -name '*.hc' -delete
      find . -type f \( -name config.cache -o -name config.status \) -delete
      rm -f compiler/main/Config.hs compiler/prelude/primops.txt compiler/primop-*.hs-incl \
        libraries/base/GHC/PrimopWrappers.hs includes/DerivedConstants.h includes/GHCConstants.h \
        includes/ghcautoconf.h includes/ghcplatform.h rts/AutoApply*.cmm
      find compiler libraries -type f -name '*.hsc' | sort > hsc-inputs.txt
      while IFS= read -r hsc; do
        stem=''${hsc%.hsc}
        rm -f "$stem.hs" "''${stem}_hsc.c" "''${stem}_hsc.h"
      done < hsc-inputs.txt
      find compiler libraries -type f \( -name '*.y' -o -name '*.ly' -o -name '*.y.pp' \) | sort > grammar-inputs.txt
      find compiler libraries -type f -name '*.x' | sort > lexer-inputs.txt
      find compiler libraries compat utils rts driver -type f -print0 | while IFS= read -r -d "" file; do
        first=$(head -c 128 "$file" | tr -d '\000' | head -n1)
        case "$first" in
          '#!/bin/sh'*) ${tools.sed}/bin/sed -i '1c\#!${final.runtime.shell}/bin/bash' "$file" ;;
          '#!'*perl*) ${tools.sed}/bin/sed -i '1c\#!${final.runtime.perl}/bin/perl' "$file" ;;
        esac
      done
      sha256sum configure.ac configure aclocal.m4 compiler/Makefile libraries/Makefile \
        driver/mangler/ghc-asm.lprl driver/split/ghc-split.lprl \
        libraries/base/System/Process/Internals.hs libraries/base/include/HsBase.h \
        libraries/base/cbits/execvpe.c libraries/readline/configure.ac libraries/readline/configure \
        libraries/arrows/Makefile rts/package.conf.in > configured-inputs.sha256
    '')
    (command "ghc.build-configuration" ''
      cat > mk/build.mk <<'BUILD'
      GhcUnregisterised = ${yesNo (!registered)}
      GhcWithNativeCodeGen = ${yesNo registered}
      GhcWithInterpreter = YES
      GhcWithSMP = ${yesNo registered}
      SplitObjs = ${yesNo registered}
      GhcLibWays = ${lib.concatStringsSep " " final.buildFeatures.libraryWays}
      GhcRTSWays = ${
        lib.concatStringsSep " " (
          builtins.filter (
            way: !(builtins.elem way final.buildFeatures.libraryWays)
          ) final.buildFeatures.runtimeWays
        )
      }
      GhcLibHcOpts = -O -fgenerics ${hcflags}
      GhcStage1HcOpts = ${hcflags}
      GhcStage2HcOpts = ${hcflags}
      GhcCompilerWays =
      GhcBuildDylibs = NO
      SRC_CC_OPTS += ${cflags}
      SRC_HC_OPTS += ${hcflags} +RTS -K50M -RTS
      SRC_HSC2HS_OPTS += --cflag=-std=gnu89 --cflag=-fwrapv --cflag=-fno-strict-aliasing --cflag=-fno-pie --cflag=-D_GNU_SOURCE --lflag=-no-pie
      GhcLibsWithUnix = YES
      GhcLibsWithObjectIO = NO
      XMLDocWays =
      NO_HADDOCK_DOCS = YES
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
      export CPPFLAGS="${includeFlags} ''${CPPFLAGS:-}"
      export LDFLAGS="-no-pie ${libraryFlags} ''${LDFLAGS:-}"
      ${final.runtime.shell}/bin/bash ./configure --prefix="$out" \
        --with-ghc=${final.bootGhc}/bin/ghc --with-gcc=${final.runtime.compiler}/bin/gcc \
        --host=x86_64-unknown-linux --build=x86_64-unknown-linux --target=x86_64-unknown-linux \
        --with-readline-includes=${final.readline}/include --with-readline-libraries=${final.readline}/lib \
        --x-includes=${final.libx11}/include --x-libraries=${final.libx11}/lib \
        --enable-readline --enable-x11 --enable-hgl --disable-objectio --disable-dotnet \
        --disable-opengl --disable-glut --disable-openal --disable-alut
      ${tools.grep}/bin/grep -E '^HostArch_CPP[[:space:]]*=[[:space:]]*x86_64$' mk/config.mk
      ${tools.grep}/bin/grep -E '^HaveLibGmp[[:space:]]*=[[:space:]]*YES$' mk/config.mk
      ${tools.grep}/bin/grep -E '^LD_X[[:space:]]*=[[:space:]]*-x$' mk/config.mk
      ${tools.grep}/bin/grep -E '^READLINE_BUILD_PACKAGE[[:space:]]*=[[:space:]]*yes$' libraries/readline/config.mk
      ${tools.grep}/bin/grep -E '^READLINE_LIBS[[:space:]]*=[[:space:]]*readline ${final.buildFeatures.terminalLibrary}$' libraries/readline/config.mk
      # The terminal library is a separate declared provider. Preserve its
      # directory in installed package metadata, not just configure LDFLAGS.
      test "$(${tools.grep}/bin/grep -c '^READLINE_LIB_DIRS=' libraries/readline/config.mk)" = 1
      ${tools.sed}/bin/sed -i 's|^READLINE_LIB_DIRS=.*|READLINE_LIB_DIRS=${final.readline}/lib ${final.ncurses}/lib|' libraries/readline/config.mk
      ${tools.grep}/bin/grep -E '^X11_BUILD_PACKAGE[[:space:]]*=[[:space:]]*yes$' libraries/X11/config.mk
      ${tools.grep}/bin/grep -E '^HGL_BUILD_PACKAGE[[:space:]]*=[[:space:]]*yes$' libraries/HGL/config.mk
      ${tools.grep}/bin/grep -E '^PLATFORM[[:space:]]*=[[:space:]]*X11$' libraries/HGL/config.mk
      # AC_PATH_XTRA has one include-directory option; the separate Xorg
      # protocol headers must also remain in the installed package metadata.
      test "$(${tools.grep}/bin/grep -c '^X_CFLAGS=' libraries/X11/config.mk)" = 1
      test "$(${tools.grep}/bin/grep -c '^#define X_CFLAGS ' libraries/X11/include/HsX11Config.h)" = 1
      test "$(${tools.grep}/bin/grep -c '^cc-options:' libraries/X11/X11.buildinfo)" = 1
      ${tools.sed}/bin/sed -i 's|^X_CFLAGS=.*|X_CFLAGS=${lib.concatStringsSep " " x11Headers}|' libraries/X11/config.mk
      ${tools.sed}/bin/sed -i 's|^#define X_CFLAGS .*|#define X_CFLAGS ${
        lib.concatMapStringsSep ", " (flag: ''"${flag}"'') x11Headers
      }|' libraries/X11/include/HsX11Config.h
      ${tools.sed}/bin/sed -i 's|^cc-options:.*|cc-options: ${lib.concatStringsSep " " x11Headers}|' libraries/X11/X11.buildinfo
      ${tools.grep}/bin/grep -E '^HAPPY[[:space:]]*=[[:space:]]*${final.happy}/bin/happy$' mk/config.mk
      ${tools.grep}/bin/grep -E '^ALEX[[:space:]]*=[[:space:]]*${final.alex}/bin/alex$' mk/config.mk
      sha256sum mk/config.mk mk/config.h mk/build.mk libraries/readline/config.mk \
        libraries/X11/config.mk libraries/X11/include/HsX11Config.h libraries/X11/X11.buildinfo \
        libraries/HGL/config.mk >> configured-inputs.sha256
    '')
    (command "ghc.original-build" ''
      export LC_ALL=C LANG=C TZ=UTC0 TMPDIR="$PWD/compiler-tmp"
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
      # Upstream stage1 builds the host compiler, RTS and selected libraries;
      # stage2 is the real same-version compiler/GHCi/development package.
      checked stage1 ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage1
      checked stage2 ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage2
      checked install ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage=2 install
      test -x "$out/${final.sourceLayout.nativeExecutable}"
      test -x "$out/${final.sourceLayout.nativePackageManager}"
      test -s "$out/${final.sourceLayout.packageDatabase}"
      test -x "$out/bin/ghci"
      for way in ${lib.concatStringsSep " " final.buildFeatures.runtimeWays}; do
        test -s "$out/${final.sourceLayout.topDirectory}/libHSrts_$way.a"
      done
      test -s "$out/${final.sourceLayout.topDirectory}/libHSbase_p.a"
      ${
        if final.buildFeatures.ticky then
          ''test -s "$out/${final.sourceLayout.topDirectory}/libHSbase_t.a"''
        else
          ""
      }
      install -d "$out/share/doc/ghc" "$out/share/licenses/ghc" \
        "$out/${final.sourceLayout.sourceComparisonDirectory}/shipped" \
        "$out/${final.sourceLayout.sourceComparisonDirectory}/regenerated"
      cp source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 \
        grammar-inputs.txt lexer-inputs.txt hsc-inputs.txt "$out/share/doc/ghc/"
      : > generated-inputs.sha256
      for generated in ${lib.concatStringsSep " " final.buildFeatures.generatedSources}; do
        test -s "$generated"
        sha256sum "$generated" >> generated-inputs.sha256
        install -Dm644 "shipped/$generated" "$out/${final.sourceLayout.sourceComparisonDirectory}/shipped/$generated"
        install -Dm644 "$generated" "$out/${final.sourceLayout.sourceComparisonDirectory}/regenerated/$generated"
      done
      cp generated-inputs.sha256 "$out/share/doc/ghc/"
      cp bootstrap-reference/ghc66/cmp-generated.sh "$out/${final.sourceLayout.sourceComparisonDirectory}/"
      cp -r build-logs "$out/share/doc/ghc/"
      cp mk/config.mk mk/build.mk "$out/share/doc/ghc/"
      cp bootstrap-reference/ghc66/ghc.nix "$out/share/doc/ghc/REFERENCE-ghc.nix"
      cp LICENSE "$out/share/licenses/ghc/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc/Andrea-Bedini-BSD-3-Clause"
      find libraries -name LICENSE -type f | while IFS= read -r file; do
        install -Dm644 "$file" "$out/share/licenses/ghc/$file"
      done
    '')
    (steps.split "ghc.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "bin/ghc-6.6"
        "bin/ghc-pkg-6.6"
        "bin/ghci-6.6"
        "bin/hsc2hs"
        "bin/ghcprof"
        "lib/ghc-6.6/package.conf"
        "share/doc/ghc"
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
        # Interpreter/TH support exists in this source era and is retained.
        test -x "$out/bin/ghci"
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
        "$pkg" --global --global-conf="$db" describe rts > rts.original
        test "$(${tools.grep}/bin/grep -c '^library-dirs:' rts.original)" = 1
        # Preserve GHC's own library directory first: the driver also uses
        # that entry to locate Main.dll_o. Other bundled packages already
        # register their external library directories during configure/install.
        ${tools.sed}/bin/sed \
          -e '/^library-dirs:/s|$|, "${final.gmp}/lib"|' \
          rts.original > rts.bound
        "$pkg" --global --global-conf="$db" update rts.bound
        # GHC6.6 turns package library-dirs into -L options only. Each owning
        # package must also bind its external providers for installed consumers.
        ${lib.concatStringsSep "\n" (
          lib.mapAttrsToList (name: libraries: ''
            "$pkg" --global --global-conf="$db" describe ${name} > ${name}.original
            test "$(${tools.grep}/bin/grep -c '^ld-options:' ${name}.original)" = 1
            ${tools.sed}/bin/sed \
              's|^ld-options:[[:space:]]*|ld-options: ${
                lib.concatMapStrings (p: ''"-Wl,-rpath,${p}/lib" '') libraries
              }${
                lib.concatMapStrings (p: ''"-Wl,-rpath-link,${p}/lib" '') (
                  final.installedInterface.packageLinkLibraries.${name} or [ ]
                )
              }|' \
              ${name}.original > ${name}.bound
            "$pkg" --global --global-conf="$db" update ${name}.bound
          '') final.installedInterface.packageRuntimeLibraries
        )}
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
    description = "Native registered GHC6.6 with interpreter, compiler API, complete compatible bundled libraries and runtime ways";
    homepage = "https://downloads.haskell.org/~ghc/6.6/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
