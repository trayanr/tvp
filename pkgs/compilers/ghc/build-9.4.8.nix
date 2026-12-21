{
  tvp,
  lib,
  base,
  src,
  version,
  bootGhc,
  alex,
  happy,
  gmp,
  ncurses,
  numactl,
  bfd,
  ffi,
  llvm,
  libdw ? null,
  sphinx ? null,
  tex ? null,
  backend ? "gmp",
  dynamicCompiler ? true,
  profiledCompiler ? false,
  unregisterised ? false,
  libffiAdjustors ? false,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  yesNo = x: if x then "YES" else "NO";
  withGmp = final.backend == "gmp";
  gmpArgs = lib.optionalString withGmp "--with-gmp-includes=${final.gmp}/include --with-gmp-libraries=${final.gmp}/lib";
  cFlags = "-std=gnu11 -fwrapv -fno-strict-aliasing -D_GNU_SOURCE";
  runtimeTools = [
    tools.gcc
    tools.binutils
    tools.perl
    tools.coreutils
    tools.gawk
    tools.grep
    tools.sed
    final.llvm
  ];
  runtimePath = lib.concatMapStringsSep ":" (tool: "${tool}/bin") runtimeTools;
  providers = [
    final.ncurses
    final.numactl
    final.bfd
    final.ffi
  ]
  ++ final.bfd.development.libraries
  ++ lib.optional withGmp final.gmp
  ++ lib.optional (final.libdw != null) final.libdw;
  includeFlags = lib.concatMapStringsSep " " (p: "-I${p}/include") providers;
  libraryFlags = lib.concatMapStringsSep " " (p: "-L${p}/lib -Wl,-rpath,${p}/lib") providers;
in
assert builtins.elem backend [
  "gmp"
  "native"
];
# This Make procedure supports separate profiling and dynamic compiler ways.
assert !(dynamicCompiler && profiledCompiler);
{
  pname = "ghc";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    bootGhc
    alex
    happy
    gmp
    ncurses
    numactl
    bfd
    ffi
    llvm
    libdw
    sphinx
    tex
    backend
    dynamicCompiler
    profiledCompiler
    unregisterised
    libffiAdjustors
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-${final.version}";
    packageDatabase = "${final.sourceLayout.topDirectory}/package.conf.d";
  };
  buildFeatures = {
    inherit (final)
      backend
      dynamicCompiler
      profiledCompiler
      unregisterised
      libffiAdjustors
      ;
    internalInterpreter = !final.profiledCompiler;
    nativeCodeGenerator = !final.unregisterised;
    llvmBackend = !final.unregisterised;
    splitSections = !final.unregisterised;
    smp = !final.unregisterised;
    numa = true;
    dwarfUnwinding = final.libdw != null;
    libraryDocumentation = true;
    htmlManual = final.sphinx != null;
    pdfManual = final.sphinx != null && final.tex != null;
  };
  environment = {
    tools =
      runtimeTools
      ++ [
        final.bootGhc
        final.alex
        final.happy
        tools.bash
        tools.gnumake
        tools.gnutar
        tools.xz
        tools.findutils
        tools.patch
        tools.diffutils
        tools.python
      ]
      ++ builtins.filter (p: p != null) [
        final.sphinx
        final.tex
      ];
    libraries = providers;
  };
  runtime = {
    shell = tools.bash;
    compiler = tools.gcc;
    binutils = tools.binutils;
    libraries = providers;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "xz";
    })
    (command "ghc.source-inputs" ''
      test "$(cat VERSION)" = '${final.version}'
      test "$(${final.bootGhc}/bin/ghc --numeric-version)" = 9.0.2
      # Make uses the generated Haskell from the release. Cabal still checks
      # the declared generator versions when configuring the packages.
      for grammar in compiler/GHC/Parser compiler/GHC/Parser/Lexer \
        compiler/GHC/Parser/HaddockLex compiler/GHC/Cmm/Parser compiler/GHC/Cmm/Lexer; do
        test -s "$grammar.hs"
      done
      patch --batch --fuzz=0 -p1 < ${./patches/9.4.8/0001-ghci-gnu-runtime-dso.patch}
      patch --batch --fuzz=0 -p1 < ${./patches/9.4.8/0002-visible-native-preprocessor-options.patch}
      patch --batch --fuzz=0 -p1 < ${./patches/9.0.2/0003-haddock-utf8-diagnostics.patch}
      # Make invokes the event-log header generator directly.
      sed -i '1c\#!${tools.python}/bin/python3' rts/gen_event_types.py
      find compiler libraries utils rts -type f \
        \( -name '*.o' -o -name '*.hi' -o -name '*.a' -o -name '*.dyn_o' -o -name '*.dyn_hi' \) -delete

      find . -type f -perm /111 -print0 | while IFS= read -r -d "" file; do
        first=$(head -c 128 "$file" | tr -d '\000' | head -n1)
        case "$first" in
          '#!/bin/sh'*|'#! /bin/sh'*) sed -i '1c\#!${tools.bash}/bin/bash' "$file" ;;
          '#!'*perl*) sed -i '1c\#!${tools.perl}/bin/perl' "$file" ;;
        esac
      done
      sed -i 's|/bin/sh|${tools.bash}/bin/bash|g' \
        libraries/process/System/Process/Posix.hs \
        libraries/unix/cbits/execvpe.c \
        libraries/Cabal/Cabal/src/Distribution/Simple/Program/Script.hs
      mkdir -p compiler-tmp
    '')
    (command "ghc.configure" ''
      export LC_ALL=C LANG=C TZ=UTC0
      export SHELL=${tools.bash}/bin/bash CONFIG_SHELL=${tools.bash}/bin/bash
      export TMPDIR="$PWD/compiler-tmp"
      export CC=${tools.gcc}/bin/gcc CXX=${tools.gcc}/bin/g++
      export CFLAGS='-O ${cFlags}'
      export CPPFLAGS='${includeFlags}' LDFLAGS='${libraryFlags}'
      export LIBS='-lsframe -lz -lzstd'
      ./configure --prefix="$out" \
        --build=x86_64-unknown-linux --host=x86_64-unknown-linux --target=x86_64-unknown-linux \
        GHC=${final.bootGhc}/bin/ghc GHC_PKG=${final.bootGhc}/bin/ghc-pkg \
        ALEX=${final.alex}/bin/alex HAPPY=${final.happy}/bin/happy \
        LLC=${final.llvm}/bin/llc OPT=${final.llvm}/bin/opt \
        AR=${tools.binutils}/bin/ar LD=${tools.binutils}/bin/ld RANLIB=${tools.binutils}/bin/ranlib \
        --enable-bfd-debug --enable-numa \
        --with-libnuma-includes=${final.numactl}/include --with-libnuma-libraries=${final.numactl}/lib \
        --with-system-libffi --with-ffi-includes=${final.ffi}/include --with-ffi-libraries=${final.ffi}/lib \
        ${
          lib.optionalString (final.libdw != null)
            "--enable-dwarf-unwind --with-libdw-includes=${final.libdw}/include --with-libdw-libraries=${final.libdw}/lib"
        } \
        ${lib.optionalString final.unregisterised "--enable-unregisterised"} \
        ${lib.optionalString final.libffiAdjustors "--enable-libffi-adjustors"} \
        ${gmpArgs}
      grep -Fx '#define HAVE_LIBNUMA 1' mk/config.h
      grep -Fx '#define HAVE_LIBBFD 1' mk/config.h
      cat > mk/build.mk <<'BUILD'
      SHELL = ${tools.bash}/bin/bash
      BASH = ${tools.bash}/bin/bash
      PERL = ${tools.perl}/bin/perl
      BIGNUM_BACKEND = ${final.backend}
      BUILD_EXTRA_PKGS = YES
      DYNAMIC_GHC_PROGRAMS = ${yesNo final.dynamicCompiler}
      GhcProfiled = ${yesNo final.profiledCompiler}
      GhciWithDebugger = ${yesNo final.buildFeatures.internalInterpreter}
      GhcLibWays = v p dyn
      SplitSections = ${yesNo final.buildFeatures.splitSections}
      SRC_CC_OPTS += ${cFlags}
      SRC_HC_OPTS += ${lib.concatMapStringsSep " " (f: "-optc${f}") (lib.splitString " " cFlags)}
      SRC_LD_OPTS += ${libraryFlags}
      rts_dist-install_debug_dyn_LD_OPTS += -lbfd -lsframe -liberty -lz -lzstd
      rts_dist-install_thr_debug_dyn_LD_OPTS += -lbfd -lsframe -liberty -lz -lzstd
      libraries/terminfo_CONFIGURE_OPTS += --configure-option=--with-curses-includes=${final.ncurses}/include --configure-option=--with-curses-libraries=${final.ncurses}/lib
      SettingsCCompilerCommand = ${tools.gcc}/bin/gcc
      SettingsCxxCompilerCommand = ${tools.gcc}/bin/g++
      SettingsHaskellCPPCommand = ${tools.gcc}/bin/gcc
      SettingsLdCommand = ${tools.binutils}/bin/ld
      SettingsArCommand = ${tools.binutils}/bin/ar
      SettingsRanlibCommand = ${tools.binutils}/bin/ranlib
      SettingsTouchCommand = ${tools.coreutils}/bin/touch
      SettingsLlcCommand = ${final.llvm}/bin/llc
      SettingsOptCommand = ${final.llvm}/bin/opt
      SettingsClangCommand = ${final.llvm}/bin/clang
      HADDOCK_DOCS = YES
      EXTRA_HADDOCK_OPTS += --hyperlinked-source
      BUILD_SPHINX_HTML = ${yesNo final.buildFeatures.htmlManual}
      BUILD_SPHINX_PDF = ${yesNo final.buildFeatures.pdfManual}
      BUILD_MAN = ${yesNo final.buildFeatures.htmlManual}
      BUILD
    '')
    (command "ghc.build-install" ''
      export LC_ALL=C LANG=C TZ=UTC0
      export SHELL=${tools.bash}/bin/bash CONFIG_SHELL=${tools.bash}/bin/bash
      export TMPDIR="$PWD/compiler-tmp"
      make -j"$NIX_BUILD_CORES" all
      # The hsc2hs template install writes directly to topdir. Create it
      # before Make runs independent install targets in parallel.
      install -d "$out/${final.sourceLayout.topDirectory}"
      make -j"$NIX_BUILD_CORES" install
      test -x "$out/bin/ghc"
      test -x "$out/bin/ghc-pkg"
      test -s "$out/${final.sourceLayout.topDirectory}/settings"
      db="$out/${final.sourceLayout.packageDatabase}"
      test -s "$db/package.cache"
      rm "$db/package.cache"
      install -Dm644 LICENSE "$out/share/licenses/ghc/LICENSE"
      find libraries -name LICENSE -type f | while IFS= read -r file; do
        install -Dm644 "$file" "$out/share/licenses/ghc/$file"
      done
    '')
    (steps.split "ghc.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "bin/ghc-${final.version}"
        "bin/ghc-pkg-${final.version}"
        "bin/ghci-${final.version}"
        "bin/runghc-${final.version}"
        "bin/haddock-ghc-${final.version}"
        "bin/hsc2hs"
        "bin/hpc"
        "bin/hp2ps"
        "${final.sourceLayout.topDirectory}/settings"
        final.sourceLayout.packageDatabase
      ];
    })
    (outputs.rpaths {
      paths = [
        "bin"
        "lib"
      ];
      libraries = providers;
      elfKinds = [ "runtime" ];
    })
    (steps.command
      {
        cwd = ".";
        environment = {
          tools = [
            tools.coreutils
            tools.findutils
            tools.grep
            tools.patchelf
          ];
          libraries = providers;
        };
      }
      "ghc.bind-installed-toolchain"
      ''
        for script in "$out/bin/"*; do
          test -f "$script" && test ! -L "$script" || continue
          case "$(head -c 128 "$script" | tr -d '\000' | head -n1)" in
            '#!${tools.bash}/bin/bash'*|'#!/bin/sh'*) ;;
            *) continue ;;
          esac
          {
            printf '%s\n' '#!${tools.bash}/bin/bash' 'export PATH="${runtimePath}"'
            tail -n+2 "$script"
          } > "$script.bound"
          chmod --reference="$script" "$script.bound"
          mv "$script.bound" "$script"
        done

        top="$out/${final.sourceLayout.topDirectory}"
        find "$top" -type f -name 'libHS*.so' -printf '%h\n' | sort -u > library-dirs
        test -s library-dirs
        selfPaths=$(paste -sd: library-dirs)
        find "$top" -type f -print0 | while IFS= read -r -d "" file; do
          case "$(head -c 4 "$file")" in
            $'\177ELF')
              if rpath=$(${tools.patchelf}/bin/patchelf --print-rpath "$file" 2>/dev/null); then
                ${tools.patchelf}/bin/patchelf --set-rpath "$selfPaths''${rpath:+:$rpath}" "$file"
              fi
              ;;
          esac
        done

        # The package registrations supply -l flags to native consumers.
        # Library directories resolve those flags at link time. Record the
        # corresponding search paths for the resulting ELF executables.
        db="$out/${final.sourceLayout.packageDatabase}"
        addRuntimeSearchPath() {
          local registration=$1 directory=$2
          if ! grep -q '^ld-options:' "$registration"; then
            printf '\nld-options:\n' >> "$registration"
          fi
          test "$(grep -c '^ld-options:' "$registration")" = 1
          ${tools.sed}/bin/sed -i \
            "s|^ld-options:[[:space:]]*|ld-options: \"-Wl,-rpath,$directory\" |" "$registration"
        }

        # Upstream lists -lnuma but omits its link-time directory.
        rtsConf="$db/rts.conf"
        test "$(grep -c '^library-dirs:' "$rtsConf")" = 1
        ${tools.sed}/bin/sed -i \
          -e 's|^library-dirs:[[:space:]]*|library-dirs: "${final.numactl}/lib" |' "$rtsConf"
        addRuntimeSearchPath "$rtsConf" '${final.numactl}/lib'
        addRuntimeSearchPath "$rtsConf" '${final.ffi}/lib'
        addRuntimeSearchPath "$db/terminfo-0.4.1.5.conf" '${final.ncurses}/lib'
        ${lib.optionalString withGmp ''
          addRuntimeSearchPath "$db/ghc-bignum-1.3.conf" '${final.gmp}/lib'
        ''}
        "$out/bin/ghc-pkg" --global recache
        "$out/bin/ghc-pkg" --global check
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
    description = "Source-built Glasgow Haskell Compiler with selectable bignum and code generation backends";
    homepage = "https://downloads.haskell.org/~ghc/${final.version}/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "ghc";
  };
}
