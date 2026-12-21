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
  zstd,
  autoconf,
  automake,
  m4,
  localeData,
  bootstrapPlan ? ./hadrian/plan-bootstrap-9_4_8.json,
  bootstrapVersion ? "9.4.8",
  bignumRegistration ? "ghc-bignum-1.3",
  libdw ? null,
  sphinx ? null,
  tex ? null,
  backend ? "gmp",
  dynamicCompiler ? true,
  profiledCompiler ? false,
  unregisterised ? false,
  libffiAdjustors ? false,
  textSimdutf ? false,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  withGmp = final.backend == "gmp";
  gmpArgs = lib.optionalString withGmp "--with-gmp-includes=${final.gmp}/include --with-gmp-libraries=${final.gmp}/lib";
  cFlags = "-std=gnu11 -fwrapv -fno-strict-aliasing -D_GNU_SOURCE";
  stageHadrianSources = import ./hadrian/stage-sources.nix {
    inherit lib;
    plan = bootstrapPlan;
  };
  flavour =
    "release+ipe"
    + lib.optionalString (!withGmp) "+native_bignum"
    + lib.optionalString (!final.dynamicCompiler) "+no_dynamic_ghc"
    + lib.optionalString final.profiledCompiler "+profiled_ghc"
    + lib.optionalString final.unregisterised "+no_split_sections"
    + lib.optionalString final.textSimdutf "+text_simdutf";
  docFlags =
    if final.sphinx == null then
      "--docs=no-sphinx"
    else
      lib.optionalString (final.tex == null) "--docs=no-sphinx-pdfs";
  nativeEnvironment = ''
    export LOCPATH=${final.localeData}/lib/locale
    export LC_ALL=C.UTF-8 LANG=C.UTF-8 TZ=UTC0
    export HOME="$PWD/build-home" TMPDIR="$PWD/compiler-tmp"
    mkdir -p "$HOME" "$TMPDIR"
    unset GHC_ENVIRONMENT GHC_PACKAGE_PATH GHCRTS LD_LIBRARY_PATH
    export SHELL=${tools.bash}/bin/bash CONFIG_SHELL=${tools.bash}/bin/bash
    export CC=${tools.gcc}/bin/gcc CXX=${tools.gcc}/bin/g++
    export AR=${tools.binutils}/bin/ar LD=${tools.binutils}/bin/ld RANLIB=${tools.binutils}/bin/ranlib
    export LLC=${final.llvm}/bin/llc OPT=${final.llvm}/bin/opt LLVMAS=${final.llvm}/bin/clang
    export CPPFLAGS='${includeFlags}' LDFLAGS='${libraryFlags}'
  '';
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
    final.zstd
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
# Hadrian has separate profiling and dynamic compiler ways.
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
    zstd
    autoconf
    automake
    m4
    localeData
    libdw
    sphinx
    tex
    backend
    dynamicCompiler
    profiledCompiler
    unregisterised
    libffiAdjustors
    textSimdutf
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    executable = "bin/ghc";
    packageManager = "bin/ghc-pkg";
    topDirectory = "lib/ghc-${final.version}/lib";
    packageDatabase = "${final.sourceLayout.topDirectory}/package.conf.d";
  };
  buildFeatures = {
    inherit (final)
      backend
      dynamicCompiler
      profiledCompiler
      unregisterised
      libffiAdjustors
      textSimdutf
      ;
    externalInterpreter = true;
    profiledLibraries = true;
    sharedLibraries = true;
    ipeDataCompression = true;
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
        tools.gzip
        tools.pkg-config
        final.autoconf
        final.automake
        final.m4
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
      test "$(${final.bootGhc}/bin/ghc --numeric-version)" = '${bootstrapVersion}'
      ${
        lib.optionalString (bootstrapVersion == "9.4.8") ''
          # Apply the reference's narrow base-4.17 bootstrap adaptations.
          for file in configure configure.ac; do
            grep -Fx 'MinBootGhcVersion="9.6"' "$file"
            sed -i 's/^MinBootGhcVersion="9[.]6"$/MinBootGhcVersion="9.4"/' "$file"
          done
          patch --batch --fuzz=0 -p1 < ${./patches/9.12.4/th-liftA2-base-4.17.patch}
          patch --batch --fuzz=0 -p1 < ${./patches/9.12.4/parser-foldable1-base-4.17.patch}
        ''
      }patch --batch --fuzz=0 -p1 < ${./patches/9.12.4/ghci-gnu-runtime-dso.patch}
      patch --batch --fuzz=0 -p1 < ${./patches/9.12.4/hadrian-autoreconf-shebang.patch}
      patch --batch --fuzz=0 -p1 < ${./patches/9.0.2/0003-haddock-utf8-diagnostics.patch}
      # This Binutils provider ships a static libbfd. Keep its link
      # dependencies in the installed RTS registration as well as the probe.
      grep -Fx '         extra-libraries: bfd iberty' rts/rts.cabal
      sed -i 's/^         extra-libraries: bfd iberty$/         extra-libraries: bfd iberty sframe z zstd/' rts/rts.cabal

      # Restore the authored grammars and set aside the generated sources.
      find compiler utils/genprimopcode utils/hpc libraries/Cabal -type f \
        \( -name '*.x.source' -o -name '*.y.source' \) | sort > grammars.txt
      test "$(wc -l < grammars.txt)" = 10
      while IFS= read -r source; do
        grammar=''${source%.source}
        generated=''${grammar%.*}.hs
        test -s "$generated"
        mkdir -p "shipped/$(dirname "$generated")"
        mv "$generated" "shipped/$generated"
        mv "$source" "$grammar"
      done < grammars.txt

      find . -path ./shipped -prune -o -type f -perm /111 -print0 | while IFS= read -r -d "" file; do
        first=$(head -c 128 "$file" | tr -d '\000' | head -n1)
        case "$first" in
          '#!/bin/sh'*|'#! /bin/sh'*|'#!/usr/bin/env bash'*) sed -i '1c\#!${tools.bash}/bin/bash' "$file" ;;
          '#!'*perl*) sed -i '1c\#!${tools.perl}/bin/perl' "$file" ;;
          '#!/usr/bin/env python'*) sed -i '1c\#!${tools.python}/bin/python3' "$file" ;;
        esac
      done
      sed -i 's|/bin/sh|${tools.bash}/bin/bash|g' \
        libraries/process/System/Process/Posix.hs \
        libraries/unix/cbits/execvpe.c \
        libraries/Cabal/Cabal/src/Distribution/Simple/Program/Script.hs
    '')
    (command "ghc.configure" (
      nativeEnvironment
      + ''
        ./configure --prefix="$out" \
          --build=x86_64-unknown-linux --host=x86_64-unknown-linux --target=x86_64-unknown-linux \
          GHC=${final.bootGhc}/bin/ghc GHC_PKG=${final.bootGhc}/bin/ghc-pkg \
          ALEX=${final.alex}/bin/alex HAPPY=${final.happy}/bin/happy \
          --enable-bfd-debug --enable-numa \
          --with-libnuma-includes=${final.numactl}/include --with-libnuma-libraries=${final.numactl}/lib \
          --with-system-libffi --with-ffi-includes=${final.ffi}/include --with-ffi-libraries=${final.ffi}/lib \
          --with-curses-includes=${final.ncurses}/include --with-curses-libraries=${final.ncurses}/lib \
          --enable-ipe-data-compression \
          --with-libzstd-includes=${final.zstd}/include --with-libzstd-libraries=${final.zstd}/lib \
          ${gmpArgs} \
          ${lib.optionalString final.unregisterised "--enable-unregisterised"} \
          ${lib.optionalString final.libffiAdjustors "--enable-libffi-adjustors"} \
          ${lib.optionalString (final.libdw != null)
            "--enable-dwarf-unwind --with-libdw-includes=${final.libdw}/include --with-libdw-libraries=${final.libdw}/lib"
          }
      ''
    ))
    (command "ghc.bootstrap-hadrian" (
      nativeEnvironment
      + ''
        ${stageHadrianSources}
        (
          cd hadrian
          ${tools.python}/bin/python3 -B bootstrap/bootstrap.py \
            --with-compiler ${final.bootGhc}/bin/ghc \
            --bootstrap-sources ../hadrian-bootstrap-sources.tar.gz --no-archive
        )
        test -x hadrian/_build/bin/hadrian
      ''
    ))
    (command "ghc.build-install" (
      nativeEnvironment
      + ''
        LIBS='-lsframe -lz -lzstd' hadrian/_build/bin/hadrian -j"$NIX_BUILD_CORES" --flavour='${flavour}' \
          'stage1.rts.cabal.configure.opts+=--extra-include-dirs=${final.bfd}/include' \
          'stage1.rts.cabal.configure.opts+=--extra-lib-dirs=${final.bfd}/lib' \
          ${
            lib.concatMapStringsSep " " (
              p: "'stage1.rts.cabal.configure.opts+=--extra-lib-dirs=${p}/lib'"
            ) final.bfd.development.libraries
          } \
          ${docFlags} binary-dist-dir
          (
            cd _build/bindist/ghc-${final.version}-*
            # Hadrian generates this script after the source shebang pass.
            "$CONFIG_SHELL" ./configure --prefix="$out"
            make -j"$NIX_BUILD_CORES" install
          )
          test -x "$out/bin/ghc"
          test -x "$out/bin/ghc-pkg"
          test -s "$out/${final.sourceLayout.topDirectory}/settings"
          rm "$out/${final.sourceLayout.packageDatabase}/package.cache"
          install -Dm644 LICENSE "$out/share/licenses/ghc/LICENSE"
          find libraries -name LICENSE -type f | while IFS= read -r file; do
            install -Dm644 "$file" "$out/share/licenses/ghc/$file"
          done
          ${lib.optionalString final.textSimdutf ''
            for file in libraries/text/simdutf/LICENSE-APACHE libraries/text/simdutf/LICENSE-MIT; do
              install -Dm644 "$file" "$out/share/licenses/ghc/$file"
            done
          ''}install -Dm644 ${../../../bootstrap/haskell/COPYING.ghc-bootstrap} \
            "$out/share/licenses/ghc/COPYING.ghc-bootstrap"
          install -Dm644 ${bootstrapPlan} "$out/share/doc/ghc/hadrian-bootstrap-plan.json"
      ''
    ))
    (steps.split "ghc.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "bin"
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
        find "$out/lib" -type f -print0 | while IFS= read -r -d "" file; do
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

        rts=( "$db"/rts-*.conf )
        test "''${#rts[@]}" = 1
        for directory in '${final.numactl}/lib' '${final.ffi}/lib' '${final.bfd}/lib' \
          ${lib.concatMapStringsSep " " (p: "'${p}/lib'") final.bfd.development.libraries}; do
          addRuntimeSearchPath "''${rts[0]}" "$directory"
        done
        terminfo=( "$db"/terminfo-0.4.1.7*.conf )
        test "''${#terminfo[@]}" = 1
        addRuntimeSearchPath "''${terminfo[0]}" '${final.ncurses}/lib'
        ${lib.optionalString withGmp ''
          bignum=( "$db"/${bignumRegistration}*.conf )
          test "''${#bignum[@]}" = 1
          addRuntimeSearchPath "''${bignum[0]}" '${final.gmp}/lib'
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
