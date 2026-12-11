# Adapted from Andrea Bedini's ghc622/nix/base.nix at the pinned reference;
# bootstrap/haskell/COPYING.ghc-bootstrap retains the BSD-3-Clause license.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  rts,
  gmp,
  genprimopcode,
  hsc2hs,
  cpphs,
  referenceSource,
  referenceRevision,
  referenceHash,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  hostTop = "${final.ghc}/${final.ghc.specification.sourceLayout.supportDirectory}";
  rtsHeaders = "${final.rts}/${final.rts.specification.sourceLayout.headerDirectory}";
  hscTemplate = "${final.hsc2hs}/${final.hsc2hs.specification.sourceLayout.templateDirectory}/template-hsc.h";
  # GHC6.2.2's actual numeric macro is602 (ProjectVersionInt omits patchlevel).
  # These C89 source-era options also preserve its machine arithmetic and ABI.
  cflags = "-std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=602 -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
in
{
  pname = "ghc-base-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    rts
    gmp
    genprimopcode
    hsc2hs
    cpphs
    referenceSource
    referenceRevision
    referenceHash
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    topDirectory = "lib/ghc-base-bootstrap";
    moduleDirectory = "lib/ghc-base-bootstrap/libraries/base";
    headerDirectory = "lib/ghc-base-bootstrap/libraries/base/include";
    objectDirectory = "lib/ghc-base-bootstrap/libraries/base/objects";
    archive = "lib/ghc-base-bootstrap/libraries/base/libHSbase.a";
    cbitsArchive = "lib/ghc-base-bootstrap/libraries/base/cbits/libHSbase_cbits.a";
    moduleOrder = "share/doc/ghc-base-bootstrap/base-order.txt";
    linkOptions = "share/ghc-base-bootstrap/rts-link-options.txt";
    sourceInventory = "share/doc/ghc-base-bootstrap/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "vanilla-unregisterised-construction";
    target = "x86_64-linux-lp64";
    bootstrapProcedure = "andreabedini/ghc-bootstrap:ghc622/base";
    compiledModules = 147;
    hostedCompilerMaxJobs = 8;
    moduleScheduling = "GHC-M-interface-dependencies-and-Make";
    regeneratedHscModules = 4;
    primitiveWrappers = true;
    compilerInterfaces = true;
    emittedC = true;
    nativeObjects = true;
    nativeLibraries = true;
    completeBaseLibrary = true;
    nativeRuntime = true;
    gmpCompatibility = "6.1.2-pre-lazy-zero-limbs";
    integerArithmetic = true;
    filesystemAndIO = true;
    systemShell = "declared-bash-as-sh";
    exceptionsAndWeakPointers = true;
    greenThreadConcurrency = true;
    posixSignals = true;
    posixRegex = "declared-libc";
    cpuAndCalendarTime = true;
    nativeGhcFixedPoint = false;
    profilingWay = false;
    threadedWay = false;
    debugWay = false;
    tickyWay = false;
    pvmParallelWay = false;
    granSimWay = false;
    ghci = false;
    templateHaskell = false;
    externalBinaryHaskellSeed = false;
  };
  environment = {
    tools = [
      final.ghc
      final.genprimopcode
      final.hsc2hs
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
      final.rts
      final.gmp
    ];
  };
  runtime = {
    compiler = tools.gcc;
    shell = tools.bash;
    libraries = [
      final.ghc
      final.rts
      final.gmp
    ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision referenceHash;
    author = "Andrea Bedini";
    role = "GHC6.2.2 complete target base procedure and source-owned module order";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-base-bootstrap.authored-inputs" ''
      test "$(cat ghc/VERSION)" = 'The Glasgow Haskell Compiler, version 6.2.2'
      find libraries/base -type f -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      sha256sum ghc/compiler/prelude/primops.txt.pp ghc/rts/package.conf.in ghc/LICENSE >> source-inputs.sha256
      mkdir bootstrap-reference
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc622/nix/base.nix \
        bootstrap-reference/build/mk/gen-deps.py \
        bootstrap-reference/build/ghc622-mhs/base-order.txt \
        bootstrap-reference/ghc622/base/after-hsc2hs.txt \
        bootstrap-reference/ghc622/base/topdir/package.conf \
        bootstrap-reference/LICENSE > reference-inputs.sha256
      sha256sum ${rtsHeaders}/config.h ${rtsHeaders}/DerivedConstants.h \
        ${rtsHeaders}/NativeDefs.h ${rtsHeaders}/gmp.h > configured-inputs.sha256
      ${tools.diffutils}/bin/cmp ${final.gmp}/include/gmp.h ${rtsHeaders}/gmp.h
      if ${tools.grep}/bin/grep -E '^[[:space:]]*#[[:space:]]*define[[:space:]]+LEADING_UNDERSCORE([[:space:]]|$)' ${rtsHeaders}/config.h; then
        printf '%s\n' 'The ELF RTS root selection requires symbols without a leading underscore.' >&2
        exit 1
      fi
      # Bind the original process provider before compiling its Cbits object.
      # Keep argv0="sh", the original fork/wait logic and POSIX shell semantics.
      system_call='execl("/bin/sh", "sh", "-c", cmd, NULL);'
      bound_system_call='execl("${final.runtime.shell}/bin/bash", "sh", "-c", cmd, NULL);'
      test "$(${tools.grep}/bin/grep -o -F "$system_call" libraries/base/cbits/system.c | wc -l)" = 1
      ${tools.sed}/bin/sed -i \
        's@execl("/bin/sh", "sh", "-c", cmd, NULL);@execl("${final.runtime.shell}/bin/bash", "sh", "-c", cmd, NULL);@' \
        libraries/base/cbits/system.c
      if ${tools.grep}/bin/grep -F "$system_call" libraries/base/cbits/system.c; then
        printf '%s\n' 'System.system still refers to an ambient shell.' >&2
        exit 1
      fi
      test "$(${tools.grep}/bin/grep -o -F "$bound_system_call" libraries/base/cbits/system.c | wc -l)" = 1
      sha256sum libraries/base/cbits/system.c >> configured-inputs.sha256
      # Only authored boot interfaces survive: generated interfaces, C and
      # native objects must come from this compiler and these target headers.
      find libraries/base -type f \( -name '*.hi' -o -name '*.hc' -o -name '*.o' \) -delete
      rm -f libraries/base/GHC/PrimopWrappers.hs ghc/compiler/prelude/primops.txt \
        libraries/base/Control/Concurrent_stub.c libraries/base/Control/Concurrent_stub.h
      for module in System/CPUTime System/Time System/Posix/Signals Text/Regex/Posix; do
        rm -f "libraries/base/$module.hs" "libraries/base/''${module}_hsc.c" \
          "libraries/base/''${module}_hsc.h" "libraries/base/''${module}_hsc_make.c"
      done
      # The reference's static order has143 pre-HSC modules. Its three importers
      # move after the four fresh HSC modules, exactly as after-hsc2hs requests.
      test "$(wc -l < bootstrap-reference/build/ghc622-mhs/base-order.txt)" = 143
      ${tools.grep}/bin/grep -vxF -e System.Directory -e System.Random -e Text.Regex \
        bootstrap-reference/build/ghc622-mhs/base-order.txt > base-order.txt
      cat bootstrap-reference/ghc622/base/after-hsc2hs.txt >> base-order.txt
      test "$(wc -l < base-order.txt)" = 147
      test "$(sort -u base-order.txt | wc -l)" = 147
      # Use the original x86_64/ELF RTS roots: the runtime refers back into base.
      # Keep the source list rather than duplicating32 symbols in this recipe.
      ${tools.sed}/bin/sed -n '/"GHCziBase_Izh_static_info"/,/"__stginit_Prelude"/p' ghc/rts/package.conf.in \
        | ${tools.sed}/bin/sed -n 's/^.*"-u", "\([^"]*\)".*$/-Wl,-u,\1/p' > rts-link-options.txt
      test "$(wc -l < rts-link-options.txt)" = 32
      test "$(sort -u rts-link-options.txt | wc -l)" = 32
      if ${tools.grep}/bin/grep -Ev '^-Wl,-u,[A-Za-z_][A-Za-z0-9_]*$' rts-link-options.txt; then
        printf '%s\n' 'Invalid original RTS link root.' >&2
        exit 1
      fi
    '')
    (command "ghc-base-bootstrap.target-topdir" ''
      mkdir base-top
      ln -s ../libraries base-top/libraries
      ln -s ${rtsHeaders} base-top/includes
      ln -s ${final.rts}/lib base-top/rts
      for name in unlit ghc-usage.txt ghci-usage.txt; do
        ln -s "${hostTop}/$name" "base-top/$name"
      done
      cat > base-top/package.conf <<'EOF'
      [Package {
        name = "rts", auto = False,
        import_dirs = [], source_dirs = [],
        library_dirs = [ "$libdir/rts", "${final.gmp}/lib" ],
        hs_libraries = [ "HSrts" ], extra_libraries = [ "m", "gmp", "dl" ],
        include_dirs = [ "$libdir/includes" ], c_includes = [ "Stg.h" ],
        package_deps = [], extra_ghc_opts = [],
        extra_cc_opts = [ "-std=gnu89", "-fwrapv", "-fno-strict-aliasing", "-fno-pie", "-DNO_REGS", "-DUSE_MINIINTERPRETER" ],
        extra_ld_opts = [ "-no-pie", "-Wl,-rpath,${final.gmp}/lib"
      EOF
      while IFS= read -r option; do printf ', "%s"\n' "$option" >> base-top/package.conf; done < rts-link-options.txt
      cat >> base-top/package.conf <<'EOF'
        ]
      }, Package {
        name = "base", auto = True,
        import_dirs = [ "$libdir/libraries/base" ], source_dirs = [ "$libdir/libraries/base" ],
        library_dirs = [ "$libdir/libraries/base", "$libdir/libraries/base/cbits" ],
        hs_libraries = [ "HSbase" ], extra_libraries = [ "HSbase_cbits" ],
        include_dirs = [ "$libdir/libraries/base/include" ], c_includes = [ "HsBase.h" ],
        package_deps = [ "rts" ], extra_ghc_opts = [], extra_cc_opts = [], extra_ld_opts = []
      }]
      EOF
    '')
    (command "ghc-base-bootstrap.fresh-generated-modules" ''
      ${final.cpphs}/bin/cpphs --noline --strip -DNO_REGS=1 -DUSE_MINIINTERPRETER=1 \
        -I${rtsHeaders} ghc/compiler/prelude/primops.txt.pp -Oghc/compiler/prelude/primops.txt
      ${final.genprimopcode}/bin/genprimopcode --make-haskell-wrappers \
        < ghc/compiler/prelude/primops.txt > libraries/base/GHC/PrimopWrappers.hs
      (
        cd libraries/base
        for module in System/CPUTime System/Time System/Posix/Signals Text/Regex/Posix; do
          ${final.hsc2hs}/bin/hsc2hs --template=${hscTemplate} \
            --cc=${final.runtime.compiler}/bin/gcc --ld=${final.runtime.compiler}/bin/gcc \
            --cflag=-std=gnu89 --cflag=-D__GLASGOW_HASKELL__=602 \
            -I${rtsHeaders} -Iinclude -I. "$module.hsc"
          test -s "$module.hs"
        done
      )
      sha256sum ghc/compiler/prelude/primops.txt libraries/base/GHC/PrimopWrappers.hs \
        libraries/base/System/CPUTime.hs libraries/base/System/Time.hs \
        libraries/base/System/Posix/Signals.hs libraries/base/Text/Regex/Posix.hs > generated-inputs.sha256
      # Prove the pinned order covers this bundle's actual module set, including
      # fresh generators, rather than accepting a count with substituted names.
      printf '.\n' > base-directories.txt
      ${tools.sed}/bin/sed -n '/^ALL_DIRS = \\/,/^$/p' libraries/base/Makefile \
        | ${tools.sed}/bin/sed '1d;s/\\//g;s/[[:space:]]//g;/^$/d' >> base-directories.txt
      (
        cd libraries/base
        while IFS= read -r directory; do
          test -d "$directory"
          for source in "$directory"/*.hs "$directory"/*.lhs; do
            test -f "$source" || continue
            module=''${source%.hs}; module=''${module%.lhs}; module=''${module#./}
            printf '%s\n' "$module" | tr / .
          done
        done < ../../base-directories.txt
      ) | sort > base-source-modules.txt
      sort base-order.txt > base-ordered-modules.txt
      ${tools.diffutils}/bin/cmp base-source-modules.txt base-ordered-modules.txt
    '')
    (command "ghc-base-bootstrap.compile-modules" ''
      top="$PWD/base-top"
      mkdir compiler-logs compiler-tmp
      cat > compile-base-module.sh <<'EOF'
      set -euo pipefail
      module=$1
      source=$2
      top="$(cd ../.. && pwd)/base-top"
      stem=''${source%.*}
      module_started=$SECONDS
      export TMPDIR="$top/../compiler-tmp/$module"
      mkdir -p "$TMPDIR"
      log="../../compiler-logs/$module.log"
      printf 'base %s: compiling\n' "$module"
      if ! ${final.ghc}/bin/ghc-bootstrap -B"$top" -v1 -C \
        -fglasgow-exts -cpp -Iinclude '-#include' HsBase.h \
        -funbox-strict-fields -package-name base -O "$source" > "$log" 2>&1; then
        cat "$log" >&2
        exit 1
      fi
      test -s "$stem.hi"
      test -s "$stem.hc"
      if ! ${final.ghc}/bin/ghc-bootstrap -B"$top" --show-iface "$stem.hi" >> "$log" 2>&1; then
        cat "$log" >&2
        exit 1
      fi
      printf 'base %s: interface and emitted C produced (%ss elapsed)\n' \
        "$module" "$((SECONDS - module_started))" | tee -a "$log"
      EOF
      (
        cd libraries/base
        sources=()
        printf 'SHELL := %s\n.DELETE_ON_ERROR:\n.PHONY: all\nall:' '${tools.bash}/bin/bash' > ../../base-modules.mk
        while IFS= read -r module; do
          stem=$(printf '%s' "$module" | tr . /)
          if test -f "$stem.lhs"; then source="$stem.lhs"; else source="$stem.hs"; fi
          test -s "$source"
          sources+=("$source")
          printf ' %s.hi' "$stem" >> ../../base-modules.mk
        done < ../../base-order.txt
        printf '\n\n' >> ../../base-modules.mk
        while IFS= read -r module; do
          stem=$(printf '%s' "$module" | tr . /)
          if test -f "$stem.lhs"; then source="$stem.lhs"; else source="$stem.hs"; fi
          # Dependants wait for the recipe, including interface decoding,
          # rather than observing a partially written interface file.
          printf '%s.hi: %s\n\t%s ../../compile-base-module.sh %s %s\n\n' \
            "$stem" "$source" '${tools.bash}/bin/bash' "$module" "$source" >> ../../base-modules.mk
          # This historical -M scans explicit imports only. Match the pinned
          # reference's base_deps rule for the implicit home-package Prelude.
          if test "$module" != Prelude && ! ${tools.grep}/bin/grep -Fq -- '-fno-implicit-prelude' "$source"; then
            printf '%s.hi: Prelude.hi\n\n' "$stem" >> ../../base-modules.mk
          fi
          # RnEnv.ubiquitousNames loads GHC.Base even with implicit Prelude
          # disabled. The explicit-import scan cannot see this dependency.
          if test "$module" != GHC.Base; then
            printf '%s.hi: GHC/Base.hi\n\n' "$stem" >> ../../base-modules.mk
          fi
        done < ../../base-order.txt
        export TMPDIR="$top/../compiler-tmp/dependencies"
        mkdir -p "$TMPDIR"
        ${final.ghc}/bin/ghc-bootstrap -B"$top" -M -osuf hi \
          -fglasgow-exts -cpp -i. -Iinclude '-#include' HsBase.h \
          -funbox-strict-fields -package-name base -O \
          -optdep-f -optdep../../base-modules.mk "''${sources[@]}"
        jobs=$NIX_BUILD_CORES
        if (( jobs == 0 || jobs > ${toString final.buildFeatures.hostedCompilerMaxJobs} )); then
          jobs=${toString final.buildFeatures.hostedCompilerMaxJobs}
        fi
        printf 'base: dependency-aware compilation with %s workers\n' "$jobs"
        # RnIfaces.implicitClassGates loads Integer/Double for numeric
        # defaulting, without an explicit import. Finish their core first.
        ${tools.gnumake}/bin/make -rR -f ../../base-modules.mk -j"$jobs" GHC/Float.hi
        ${tools.gnumake}/bin/make -rR -f ../../base-modules.mk -j"$jobs" all
        test -s Control/Concurrent_stub.c
      )
    '')
    (command "ghc-base-bootstrap.native-archives" ''
      (
        cd libraries/base
        mkdir objects cbits/objects
        printf 'all: libHSbase.a cbits/libHSbase_cbits.a\n\n' > base-build.mk
        : > module-objects.list
        while IFS= read -r module; do
          stem=$(printf '%s' "$module" | tr . /)
          object="objects/$(printf '%s' "$module" | tr . _).o"
          printf '%s\n' "$object" >> module-objects.list
          printf '%s: %s\n\t%s %s -I%s -Iinclude -I. -include %s/Stg.h -c -x c %s -o %s\n\n' \
            "$object" "$stem.hc" '${final.runtime.compiler}/bin/gcc' '${cflags}' \
            '${rtsHeaders}' '${rtsHeaders}' "$stem.hc" "$object" >> base-build.mk
        done < ../../base-order.txt
        : > cbits-objects.list
        for source in cbits/*.c; do
          name=''${source##*/}; name=''${name%.c}
          # Original cbits/Makefile: ILX is a different backend, consUtils is
          # Windows-only, and Linux uses its declared libc POSIX regex provider.
          case "$name" in ilxstubs|consUtils) continue ;; esac
          object="cbits/objects/$name.o"
          printf '%s\n' "$object" >> cbits-objects.list
          printf '%s: %s\n\t%s %s -DCOMPILING_STDLIB -I%s -I../../ghc/rts -Iinclude -I. -c %s -o %s\n\n' \
            "$object" "$source" '${final.runtime.compiler}/bin/gcc' '${cflags}' \
            '${rtsHeaders}' "$source" "$object" >> base-build.mk
        done
        printf 'objects/Control_Concurrent_stub.o: Control/Concurrent_stub.c\n\t%s %s -DCOMPILING_STDLIB -I%s -I../../ghc/rts -Iinclude -I. -c $< -o $@\n\n' \
          '${final.runtime.compiler}/bin/gcc' '${cflags}' '${rtsHeaders}' >> base-build.mk
        printf 'libHSbase.a: objects/Control_Concurrent_stub.o' >> base-build.mk
        while IFS= read -r object; do printf ' %s' "$object" >> base-build.mk; done < module-objects.list
        printf '\n\t%s rcsD $@ $^\n\n' '${tools.binutils}/bin/ar' >> base-build.mk
        printf 'cbits/libHSbase_cbits.a:' >> base-build.mk
        while IFS= read -r object; do printf ' %s' "$object" >> base-build.mk; done < cbits-objects.list
        printf '\n\t%s rcsD $@ $^\n' '${tools.binutils}/bin/ar' >> base-build.mk
        ${tools.gnumake}/bin/make -f base-build.mk -j"$NIX_BUILD_CORES" all
        test "$(wc -l < module-objects.list)" = 147
        test -s libHSbase.a
        test -s cbits/libHSbase_cbits.a
      )
    '')
    (command "ghc-base-bootstrap.install" ''
      install -d "$out/${final.sourceLayout.topDirectory}/libraries" \
        "$out/share/doc/ghc-base-bootstrap" "$out/share/ghc-base-bootstrap" \
        "$out/share/licenses/ghc-base-bootstrap"
      cp -r libraries/base "$out/${final.sourceLayout.moduleDirectory}"
      cp base-top/package.conf "$out/${final.sourceLayout.topDirectory}/package.conf"
      for name in includes rts unlit ghc-usage.txt ghci-usage.txt; do
        cp -a "base-top/$name" "$out/${final.sourceLayout.topDirectory}/$name"
      done
      cp base-modules.mk base-order.txt base-directories.txt base-source-modules.txt source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 \
        generated-inputs.sha256 "$out/share/doc/ghc-base-bootstrap/"
      cp -r compiler-logs "$out/share/doc/ghc-base-bootstrap/"
      cp rts-link-options.txt "$out/share/ghc-base-bootstrap/"
      cp ghc/compiler/prelude/primops.txt.pp ghc/compiler/prelude/primops.txt \
        "$out/share/ghc-base-bootstrap/"
      cp ghc/rts/package.conf.in "$out/share/doc/ghc-base-bootstrap/RTS-package.conf.in"
      cp ${./README.md} "$out/share/doc/ghc-base-bootstrap/TVP.md"
      cp bootstrap-reference/ghc622/nix/base.nix "$out/share/doc/ghc-base-bootstrap/REFERENCE-base.nix"
      cp bootstrap-reference/build/ghc622-mhs/base-order.txt "$out/share/doc/ghc-base-bootstrap/reference-base-order.txt"
      cp bootstrap-reference/ghc622/base/after-hsc2hs.txt "$out/share/doc/ghc-base-bootstrap/"
      cp libraries/base/LICENSE "$out/share/licenses/ghc-base-bootstrap/base-LICENSE"
      cp ghc/LICENSE "$out/share/licenses/ghc-base-bootstrap/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc-base-bootstrap/Andrea-Bedini-BSD-3-Clause"
    '')
    (steps.split "ghc-base-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      # Validate retained relocatable objects, then audit runtime ELF paths.
      elfKinds = [ "runtime" ];
      paths = [
        "lib"
        "share/ghc-base-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Complete GHC6.2.2 vanilla unregisterised target base library built through the source-hosted compiler";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
