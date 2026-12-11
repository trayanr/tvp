# Procedure adapted from Andrea Bedini's pinned ghc622/nix/inst.nix.
# Attribution and the reference BSD-3-Clause license are retained in
# bootstrap/haskell and the installed output.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  gmp,
  happy,
  alex,
  readline,
  terminals,
  referenceSource,
  referenceRevision,
  referenceHash,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  cflags = "-std=gnu89 -fwrapv -fno-strict-aliasing -fno-pie -D_GNU_SOURCE -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
  hcflags = "-optc-std=gnu89 -optc-fwrapv -optc-fno-strict-aliasing -optc-fno-pie -optc-D_GNU_SOURCE -optc-Wno-error=implicit-function-declaration -optc-Wno-error=implicit-int -optc-Wno-error=int-conversion -optc-Wno-error=incompatible-pointer-types -optl-no-pie";
  runtimePath = lib.concatStringsSep ":" (
    map (p: "${p}/bin") [
      final.runtime.coreutils
      final.runtime.binutils
      final.runtime.compiler
      final.runtime.perl
      final.runtime.gawk
      final.runtime.grep
      final.runtime.sed
      final.runtime.diffutils
    ]
  );
in
{
  pname = "ghc-installed-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    gmp
    happy
    alex
    readline
    terminals
    referenceSource
    referenceRevision
    referenceHash
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-6.2.2";
    packageDatabase = "lib/ghc-6.2.2/package.conf";
    nativeExecutable = "lib/ghc-6.2.2/ghc-6.2.2";
    nativePackageManager = "lib/ghc-6.2.2/ghc-pkg.bin";
    headerDirectory = "lib/ghc-6.2.2/include";
    hsc2hs = "bin/hsc2hs";
    buildLogs = "share/doc/ghc-installed-bootstrap/build-logs";
  };
  buildFeatures = {
    profile = "original-configure-installed-unregisterised";
    originalConfigureInstallation = true;
    nativeCompilerStages = 2;
    sourceGrammarsRegenerated = 6;
    sourceLexersRegenerated = 1;
    originalPrimitiveAndRuntimeGenerators = true;
    viaCBackend = true;
    unregisterised = true;
    nativeCodeGenerator = false;
    ghci = false;
    templateHaskell = false;
    readline = true;
    terminalLibrary = final.terminals.specification.installedInterface.libName;
    unix = true;
    network = true;
    haskellSourceParser = true;
    quickCheck = true;
    legacyCompatibilityLibraries = true;
    libraryWays = [
      "p"
      "t"
    ];
    granSim = false;
    granSimRestriction = "GHC6.2.2 GRAN scheduler, collector and linker interfaces conflict in the official source; verified by CI429, tracked on #491";
    runtimeWays = [
      "thr"
      "thr_p"
      "debug"
      "debug_p"
      "thr_debug"
      "thr_debug_p"
    ];
    smp = false;
    pvmParallel = false;
    graphics = false;
    haddock = false;
    externalBinaryHaskellSeed = false;
    gmpCompatibility = "6.1.2-pre-lazy-zero-limbs";
  };
  environment = {
    tools = [
      final.ghc
      final.happy
      final.alex
      tools.perl
      tools.gnumake
      tools.gawk
      tools.gnutar
      tools.gzip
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
      final.terminals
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
      final.terminals
    ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision referenceHash;
    author = "Andrea Bedini";
    role = "Original GHC6.2.2 configure/build/install procedure, RTS compatibility and measured C-type probes";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-installed-bootstrap.authored-inputs" ''
      test "$(cat ghc/VERSION)" = 'The Glasgow Haskell Compiler, version 6.2.2'
      find . -type f ! -path ./source-inputs.sha256 -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir bootstrap-reference
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc622/nix/inst.nix bootstrap-reference/ghc622/tools/gen-htypes.c \
        bootstrap-reference/ghc622/tools/fix-generated-parsers.sh bootstrap-reference/ghc622/rts/patches/*.patch \
        bootstrap-reference/LICENSE > reference-inputs.sha256
      for patch in bootstrap-reference/ghc622/rts/patches/*.patch; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      # Preserve profiling and parallel builds: repair the conflicting counter
      # linkage and the base prerequisites omitted by the old import scan.
      ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./patches/0002-ghc622-original-build.patch} > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
      cat patch.log >&2
      if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      # Ticky enables eager blackholing; its table must name the actual entry.
      ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./patches/0004-ghc622-ticky-blackhole.patch} > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
      cat patch.log >&2
      if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      # Bind the original process provider before any native base Cbits build.
      test "$(${tools.grep}/bin/grep -c -F 'execl("/bin/sh", "sh", "-c", cmd, NULL);' libraries/base/cbits/system.c)" = 1
      ${tools.sed}/bin/sed -i 's@execl("/bin/sh", "sh", "-c", cmd, NULL);@execl("${final.runtime.shell}/bin/bash", "sh", "-c", cmd, NULL);@' libraries/base/cbits/system.c
      # This generated script is executed throughout the original build.
      test "$(${tools.grep}/bin/grep -o -F '#!/bin/sh' ghc/compiler/Makefile | wc -l)" = 1
      ${tools.sed}/bin/sed -i 's@#!/bin/sh@#!${tools.bash}/bin/bash@' ghc/compiler/Makefile
      # Modern glibc owns execvpe with its actual const-qualified declaration.
      test "$(${tools.grep}/bin/grep -c -F 'extern int execvpe(char *name, char **argv, char **envp);' libraries/unix/include/HsUnix.h)" = 1
      ${tools.sed}/bin/sed -i '/^extern int execvpe(char \*name, char \*\*argv, char \*\*envp);$/d' libraries/unix/include/HsUnix.h
      ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./patches/0003-ghc622-glibc-execvpe.patch} > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
      cat patch.log >&2
      if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      ${tools.grep}/bin/grep -F -x 'void pPrPr_disableITimers (void)' libraries/unix/cbits/execvpe.c
      test "$(${tools.grep}/bin/grep -c -F 'extern int  execvpe(char *, char **, char **);' hslibs/posix/cbits/HsPosix.h)" = 1
      ${tools.sed}/bin/sed -i '/^extern int  execvpe(char \*, char \*\*, char \*\*);$/d' hslibs/posix/cbits/HsPosix.h
      if ${tools.grep}/bin/grep execvpe libraries/unix/include/HsUnix.h hslibs/posix/cbits/HsPosix.h; then exit 1; fi
      # Use the terminal library this provider actually installs. Keep the
      # authored probe and release configure in sync, including its cache key.
      for input in configure.ac configure; do
        test "$(${tools.grep}/bin/grep -o -F 'LibTermcap=ncurses' "$input" | wc -l)" = 1
        ${tools.sed}/bin/sed -i \
          -e 's/AC_CHECK_LIB(ncurses, tputs,/AC_CHECK_LIB(${final.buildFeatures.terminalLibrary}, tputs,/' \
          -e 's/LibTermcap=ncurses/LibTermcap=${final.buildFeatures.terminalLibrary}/g' \
          -e 's/ac_cv_lib_ncurses_tputs/ac_cv_lib_${final.buildFeatures.terminalLibrary}_tputs/g' \
          -e 's/-lncurses\>/-l${final.buildFeatures.terminalLibrary}/g' "$input"
        ${tools.grep}/bin/grep -F 'LibTermcap=${final.buildFeatures.terminalLibrary}' "$input"
      done
      # This custom probe omits CFLAGS. Give it a real ANSI C definition
      # instead of letting GCC16 reject implicit int before ld is tested.
      for input in aclocal.m4 configure; do
        test "$(${tools.grep}/bin/grep -o -F "echo 'foo() {}' > conftest.c" "$input" | wc -l)" = 1
        ${tools.sed}/bin/sed -i "s@echo 'foo() {}' > conftest.c@echo 'int foo(void) { return 0; }' > conftest.c@" "$input"
        ${tools.grep}/bin/grep -F "echo 'int foo(void) { return 0; }' > conftest.c" "$input"
      done
      cp ${final.gmp}/include/gmp.h ghc/rts/gmp/gmp.h
      cp ${final.gmp}/include/gmp.h ghc/includes/gmp.h
      # Native artifacts must come from this compiler, not archive contents.
      find ghc libraries hslibs glafp-utils -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' \) -delete
      # RTS .hc files are preferred, hand-authored sources, unlike compiler C.
      find ghc/compiler libraries hslibs -type f -name '*.hc' -delete
      test -s ghc/rts/PrimOps.hc
      test -s ghc/rts/HeapStackCheck.hc
      test -s ghc/rts/StgMiscClosures.hc
      find ghc libraries hslibs glafp-utils -type f -print0 | while IFS= read -r -d "" file; do
        first=$(head -c 128 "$file" | tr -d '\000' | head -n1)
        case "$first" in
          '#!/bin/sh'*) ${tools.sed}/bin/sed -i '1c\#!${tools.bash}/bin/bash' "$file" ;;
          '#!'*perl*) ${tools.sed}/bin/sed -i '1c\#!${final.runtime.perl}/bin/perl' "$file" ;;
        esac
      done
      sha256sum configure.ac configure aclocal.m4 ghc/compiler/Makefile ghc/rts/Profiling.c ghc/rts/StgMiscClosures.hc libraries/base/Makefile libraries/base/cbits/system.c libraries/unix/include/HsUnix.h \
        libraries/unix/cbits/execvpe.c hslibs/posix/cbits/HsPosix.h ghc/rts/gmp/gmp.h > configured-inputs.sha256
    '')
    (command "ghc-installed-bootstrap.generator-interface" ''
      mkdir build-bin compiler-tmp build-logs
      # Keep the qualified generator unchanged; adapt only this old target.
      cat > build-bin/happy <<'EOF'
      #!${tools.bash}/bin/bash
      set -euo pipefail
      source_root=$(cd -- "''${BASH_SOURCE[0]%/*}/.." && pwd)
      ${final.happy}/bin/happy "$@"
      grammar= out=
      for argument in "$@"; do
        case "$argument" in
          -o?*) out=''${argument#-o} ;;
          *.y|*.ly) grammar=$argument ;;
        esac
      done
      if [[ -n "$grammar" ]]; then
        if [[ -z "$out" ]]; then out=''${grammar%.*}.hs; fi
        ${tools.bash}/bin/bash "$source_root/bootstrap-reference/ghc622/tools/fix-generated-parsers.sh" "$out"
        case "$grammar" in
          */ParsePkgConfLite.y|ParsePkgConfLite.y)
            test "$(${tools.grep}/bin/grep -c -x 'instance Applicative HappyIdentity where' "$out")" = 1
            (cd "$source_root" && ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./patches/0001-ghc622-happy-identity.patch})
            ${tools.grep}/bin/grep -F -x '    return = HappyIdentity' "$out" >&2
            ;;
        esac
      fi
      EOF
      chmod +x build-bin/happy
      find ghc libraries hslibs -type f \( -name '*.y' -o -name '*.ly' \) | sort > grammar-inputs.txt
      test "$(wc -l < grammar-inputs.txt)" = 6
      while IFS= read -r grammar; do
        rm -f "''${grammar%.*}.hs"
        build-bin/happy -o"''${grammar%.*}.hs" "$grammar"
      done < grammar-inputs.txt
      find ghc libraries hslibs -type f -name '*.x' | sort > lexer-inputs.txt
      test "$(wc -l < lexer-inputs.txt)" = 1
      while IFS= read -r lexer; do
        rm -f "''${lexer%.*}.hs"
        ${final.alex}/bin/alex --ghc --outfile="''${lexer%.*}.hs" "$lexer"
      done < lexer-inputs.txt
      : > generated-inputs.sha256
      while IFS= read -r grammar; do sha256sum "''${grammar%.*}.hs" >> generated-inputs.sha256; done < grammar-inputs.txt
      while IFS= read -r lexer; do sha256sum "''${lexer%.*}.hs" >> generated-inputs.sha256; done < lexer-inputs.txt
      rm -f ghc/compiler/main/Config.hs ghc/compiler/prelude/primops.txt ghc/compiler/primop-*.hs-incl \
        ghc/rts/AutoApply.hc ghc/includes/config.h ghc/includes/DerivedConstants.h ghc/includes/NativeDefs.h \
        ghc/utils/ghc-pkg/Version.hs ghc/utils/hsc2hs/Config.hs libraries/base/GHC/PrimopWrappers.hs
      find ghc libraries hslibs -type f -name '*.hsc' | sort > hsc-inputs.txt
      while IFS= read -r hsc; do
        stem=''${hsc%.hsc}
        rm -f "$stem.hs" "''${stem}_hsc.c" "''${stem}_hsc.h"
      done < hsc-inputs.txt
      cat > mk/build.mk <<EOF
      GhcUnregisterised = YES
      GhcWithNativeCodeGen = NO
      GhcWithInterpreter = NO
      GhcLibWays = p t
      GhcRTSWays = ${lib.concatStringsSep " " final.buildFeatures.runtimeWays}
      SplitObjs = NO
      GhcLibsWithReadline = YES
      GhcLibsWithUnix = YES
      GhcLibsWithOpenGL = NO
      GhcLibsWithGLUT = NO
      GhcLibsWithObjectIO = NO
      SGMLDocWays =
      XMLDocWays =
      NO_HADDOCK_DOCS = YES
      GHC_HAPPY_OPTS =
      SRC_HAPPY_OPTS =
      SRC_CC_OPTS += ${cflags}
      SRC_HC_OPTS += ${hcflags} +RTS -K50M -RTS
      SRC_HSC2HS_OPTS += --cflag=-std=gnu89 --cflag=-D_GNU_SOURCE --cflag=-fno-pie --lflag=-no-pie
      ReadlineIncludePath = ${final.readline}/include
      SHELL = ${tools.bash}/bin/bash
      BASH = ${tools.bash}/bin/bash
      PERL = ${final.runtime.perl}/bin/perl
      EOF
    '')
    (command "ghc-installed-bootstrap.configure" ''
      export CONFIG_SHELL=${tools.bash}/bin/bash SHELL=${tools.bash}/bin/bash
      export PATH="$PWD/build-bin:$PATH" TMPDIR="$PWD/compiler-tmp"
      export CC=${final.runtime.compiler}/bin/gcc
      export CFLAGS='-O ${cflags}'
      export CPPFLAGS="-I${final.gmp}/include -I${final.readline}/include -I${final.terminals}/include"
      export LDFLAGS="-no-pie -L${final.gmp}/lib -L${final.readline}/lib -L${final.terminals}/lib -Wl,-rpath,${final.gmp}/lib -Wl,-rpath,${final.readline}/lib -Wl,-rpath,${final.terminals}/lib"
      ${tools.bash}/bin/bash ./configure --prefix="$out" --with-ghc=${final.ghc}/bin/ghc \
        --with-gcc=${final.runtime.compiler}/bin/gcc --host=x86_64-unknown-linux \
        --build=x86_64-unknown-linux --target=x86_64-unknown-linux
      ${tools.grep}/bin/grep -E '^HostArch_CPP[[:space:]]*=[[:space:]]*x86_64$' mk/config.mk
      ${tools.grep}/bin/grep -E '^HaveLibGmp[[:space:]]*=[[:space:]]*YES$' mk/config.mk
      ${tools.grep}/bin/grep -E '^GhcLibsWithUnix[[:space:]]*=[[:space:]]*YES$' mk/config.mk
      ${tools.grep}/bin/grep -E '^GhcLibsWithReadline[[:space:]]*=[[:space:]]*YES$' mk/config.mk
      ${tools.grep}/bin/grep -E '^LibsReadline[[:space:]]*=[[:space:]]*readline ${final.buildFeatures.terminalLibrary}$' mk/config.mk
      for macro in HAVE_READLINE_HEADERS HAVE_READLINE_LIBS HAVE_READLINE_4 HAVE_READLINE_4_2; do
        ${tools.grep}/bin/grep -F -x "#define $macro 1" mk/config.h
      done
      ${tools.grep}/bin/grep -E '^LD_X[[:space:]]*=[[:space:]]*-x$' mk/config.mk
      test "$(${tools.grep}/bin/grep -c -F "$PWD/build-bin/happy" mk/config.mk)" -ge 1
      # Repeat the original type measurements with the declared C ABI provider.
      ${final.runtime.compiler}/bin/gcc -O ${cflags} bootstrap-reference/ghc622/tools/gen-htypes.c -o gen-htypes
      ./gen-htypes >> mk/config.h
      ${tools.grep}/bin/grep -F '#define HTYPE_INT Int32' mk/config.h
      # Every installed C consumer inherits compatible flags and native providers.
      ${tools.sed}/bin/sed -i 's@extra_cc_opts  = \[\],@extra_cc_opts  = [ "-std=gnu89", "-fwrapv", "-fno-strict-aliasing", "-fno-pie", "-D_GNU_SOURCE", "-Wno-error=implicit-function-declaration", "-Wno-error=implicit-int", "-Wno-error=int-conversion", "-Wno-error=incompatible-pointer-types" ],@' ghc/rts/package.conf.in
      ${tools.sed}/bin/sed -i '/^[[:space:]]*extra_ld_opts[[:space:]]*=/ { n; s@\[@[ "-no-pie", "-L${final.gmp}/lib", "-Wl,-rpath,${final.gmp}/lib", "-L${final.readline}/lib", "-Wl,-rpath,${final.readline}/lib", "-L${final.terminals}/lib", "-Wl,-rpath,${final.terminals}/lib", @; }' ghc/rts/package.conf.in
      ${tools.grep}/bin/grep -F '"-std=gnu89"' ghc/rts/package.conf.in
      ${tools.grep}/bin/grep -F '"-no-pie"' ghc/rts/package.conf.in
      # Its installed HsReadline.h includes the declared provider's C headers.
      ${tools.sed}/bin/sed -i 's@include_dirs\([[:space:]]*=[[:space:]]*\)\[\],@include_dirs\1[ "${final.readline}/include", "${final.terminals}/include" ],@' libraries/readline/package.conf.in
      ${tools.grep}/bin/grep -F '${final.readline}/include' libraries/readline/package.conf.in
      sha256sum mk/config.mk mk/config.h mk/build.mk ghc/rts/package.conf.in libraries/readline/package.conf.in >> configured-inputs.sha256
    '')
    (command "ghc-installed-bootstrap.original-build" ''
      export PATH="$PWD/build-bin:$PATH" TMPDIR="$PWD/compiler-tmp"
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
      checked boot ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" boot
      # The original all target lists stage1/stage2 as independent prerequisites.
      # Sequence these stage boundaries; preserve parallelism within each stage.
      checked stage1 ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage1
      checked stage2 ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage2
      checked install ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" stage=2 install
      test -x "$out/${final.sourceLayout.nativeExecutable}"
      test -x "$out/${final.sourceLayout.nativePackageManager}"
      test -s "$out/${final.sourceLayout.packageDatabase}"
      for way in p t thr thr_p debug debug_p thr_debug thr_debug_p; do
        test -s "$out/${final.sourceLayout.topDirectory}/libHSrts_$way.a"
      done
      test -s "$out/${final.sourceLayout.topDirectory}/libHSbase_p.a"
      install -d "$out/share/doc/ghc-installed-bootstrap" "$out/share/licenses/ghc-installed-bootstrap"
      cp source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 generated-inputs.sha256 \
        grammar-inputs.txt lexer-inputs.txt hsc-inputs.txt "$out/share/doc/ghc-installed-bootstrap/"
      cp -r build-logs "$out/share/doc/ghc-installed-bootstrap/"
      cp mk/config.mk mk/build.mk "$out/share/doc/ghc-installed-bootstrap/"
      cp ${./README.md} "$out/share/doc/ghc-installed-bootstrap/TVP.md"
      cp bootstrap-reference/ghc622/nix/inst.nix "$out/share/doc/ghc-installed-bootstrap/REFERENCE-inst.nix"
      cp ghc/LICENSE "$out/share/licenses/ghc-installed-bootstrap/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc-installed-bootstrap/Andrea-Bedini-BSD-3-Clause"
      find libraries hslibs -name LICENSE -type f | while IFS= read -r file; do
        destination="$out/share/licenses/ghc-installed-bootstrap/''${file%/LICENSE}"
        install -D "$file" "$destination/LICENSE"
      done
    '')
    (steps.split "ghc-installed-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "bin/ghc-6.2.2"
        "bin/ghc-pkg-6.2.2"
        "bin/ghci-6.2.2"
        "bin/hsc2hs"
        "bin/ghcprof"
        "lib/ghc-6.2.2/package.conf"
        "share/doc/ghc-installed-bootstrap"
      ];
    })
    (steps.command
      {
        environment = {
          tools = [
            final.runtime.coreutils
            tools.sed
            tools.grep
          ];
          libraries = final.runtime.libraries;
        };
        cwd = ".";
      }
      "ghc-installed-bootstrap.runtime-drivers"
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
        # No x86_64 loader exists in this source era; do not advertise a dead GHCi.
        rm -f "$out/bin/ghci" "$out/bin/ghci-6.2.2"
        if ${tools.grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
          printf '%s\n' 'Installed output retains an internal artifact prefix.' >&2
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
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
      elfKinds = [ "runtime" ];
    })
  ];
  meta = {
    description = "Original self-hosted GHC6.2.2 configure/build/install with native libraries and supported runtime ways";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
