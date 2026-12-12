# Adapted from Andrea Bedini's ghc622/nix/stage2.nix Haskell98 stage at the
# pinned reference; bootstrap/haskell/COPYING.ghc-bootstrap retains BSD-3-Clause.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  targetBase,
  rts,
  gmp,
  referenceSource,
  referenceRevision,
  referenceHash,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  baseTop = "${final.targetBase}/${final.targetBase.specification.sourceLayout.topDirectory}";
  baseModules = "${final.targetBase}/${final.targetBase.specification.sourceLayout.moduleDirectory}";
  baseHeaders = "${final.targetBase}/${final.targetBase.specification.sourceLayout.headerDirectory}";
  rtsHeaders = "${final.rts}/${final.rts.specification.sourceLayout.headerDirectory}";
  cflags = "-std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie -DNO_REGS -DUSE_MINIINTERPRETER -D__GLASGOW_HASKELL__=602 -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types";
in
{
  pname = "ghc-haskell98-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    targetBase
    rts
    gmp
    referenceSource
    referenceRevision
    referenceHash
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    topDirectory = "lib/ghc-haskell98-bootstrap";
    moduleDirectory = "lib/ghc-haskell98-bootstrap/libraries/haskell98";
    archive = "lib/ghc-haskell98-bootstrap/libraries/haskell98/libHShaskell98.a";
    moduleOrder = "share/doc/ghc-haskell98-bootstrap/module-order.txt";
    sourceInventory = "share/doc/ghc-haskell98-bootstrap/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "vanilla-unregisterised-construction";
    target = "x86_64-linux-lp64";
    bootstrapProcedure = "andreabedini/ghc-bootstrap:ghc622/stage2/haskell98";
    compiledModules = 30;
    completeCompatibilityLibrary = true;
    originalSourceFacades = true;
    compilerInterfaces = true;
    emittedC = true;
    nativeObjects = true;
    nativeArchive = true;
    arraysAndCollections = true;
    legacyCInterop = true;
    filesystemAndIO = true;
    cpuAndCalendarTime = true;
    numericAndBitOperations = true;
    gmpCompatibility = "6.1.2-pre-lazy-zero-limbs";
    haddockDocumentation = false;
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
      tools.gnumake
      tools.gnutar
      tools.gzip
      tools.binutils
      tools.diffutils
      tools.sed
      tools.findutils
    ];
    libraries = [
      final.targetBase
      final.rts
      final.gmp
    ];
  };
  runtime = {
    compiler = tools.gcc;
    libraries = [
      final.ghc
      final.targetBase
      final.rts
      final.gmp
    ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision referenceHash;
    author = "Andrea Bedini";
    role = "GHC6.2.2 complete Haskell98 target compatibility-library procedure";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-haskell98-bootstrap.authored-inputs" ''
      test "$(cat ghc/VERSION)" = 'The Glasgow Haskell Compiler, version 6.2.2'
      find libraries/haskell98 -type f -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      sha256sum ghc/LICENSE >> source-inputs.sha256
      mkdir bootstrap-reference
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc622/nix/stage2.nix \
        bootstrap-reference/build/mk/compile-h98.sh \
        bootstrap-reference/LICENSE > reference-inputs.sha256
      sha256sum ${rtsHeaders}/config.h ${rtsHeaders}/DerivedConstants.h \
        ${rtsHeaders}/NativeDefs.h ${rtsHeaders}/gmp.h > configured-inputs.sha256
      ${tools.diffutils}/bin/cmp ${final.gmp}/include/gmp.h ${rtsHeaders}/gmp.h
      # All30 original facades are authored Haskell. No shipped interface,
      # generated C or native object can substitute for this compilation.
      find libraries/haskell98 -type f \( -name '*.hi' -o -name '*.hc' -o -name '*.o' \) -delete
      # The dependency order is the literal Haskell98 loop in the pinned
      # stage2.nix procedure. Array's original sibling import requires Ix first.
      printf '%s\n' Ix Array Bits CError CForeign CPUTime CString CTypes Char Complex \
        Directory ForeignPtr IO Int List Locale MarshalAlloc MarshalArray \
        MarshalError MarshalUtils Maybe Monad Ptr Random Ratio StablePtr \
        Storable System Time Word > module-order.txt
      test "$(wc -l < module-order.txt)" = 30
      test "$(sort -u module-order.txt | wc -l)" = 30
      find libraries/haskell98 -maxdepth 1 -type f -name '*.hs' -printf '%f\n' \
        | ${tools.sed}/bin/sed 's/\.hs$//' | sort > source-modules.txt
      sort module-order.txt > ordered-modules.txt
      ${tools.diffutils}/bin/cmp source-modules.txt ordered-modules.txt
    '')
    (command "ghc-haskell98-bootstrap.target-topdir" ''
      mkdir -p h98-top/libraries
      ln -s ../../libraries/haskell98 h98-top/libraries/haskell98
      ln -s ${baseModules} h98-top/libraries/base
      for name in includes rts unlit ghc-usage.txt ghci-usage.txt; do
        ln -s "${baseTop}/$name" "h98-top/$name"
      done
      # Preserve the already-qualified base/RTS package records and original
      # linker roots. Their $libdir-relative layout is recreated truthfully.
      test "$(tail -n1 ${baseTop}/package.conf)" = '}]'
      ${tools.sed}/bin/sed '$s/}]$/},/' ${baseTop}/package.conf > h98-top/package.conf
      cat >> h98-top/package.conf <<'EOF'
      Package {
        name = "haskell98", auto = True,
        import_dirs = [ "$libdir/libraries/haskell98" ],
        source_dirs = [ "$libdir/libraries/haskell98" ],
        library_dirs = [ "$libdir/libraries/haskell98" ],
        hs_libraries = [ "HShaskell98" ], extra_libraries = [],
        include_dirs = [], c_includes = [], package_deps = [ "base" ],
        extra_ghc_opts = [], extra_cc_opts = [], extra_ld_opts = []
      }]
      EOF
    '')
    (command "ghc-haskell98-bootstrap.compile-modules" ''
      top="$PWD/h98-top"
      mkdir compiler-logs compiler-tmp
      (
        cd libraries/haskell98
        # Interface dependencies impose this order; independent emitted C
        # compilation below follows Make's Nix concurrency budget.
        while IFS= read -r module; do
          export TMPDIR="$top/../compiler-tmp/$module"
          mkdir -p "$TMPDIR"
          log="../../compiler-logs/$module.log"
          if ! ${final.ghc}/bin/ghc-bootstrap -B"$top" -v1 -C -O \
            -package-name haskell98 -package base "$module.hs" > "$log" 2>&1; then
            cat "$log" >&2
            exit 1
          fi
          test -s "$module.hi"
          test -s "$module.hc"
          if ! ${final.ghc}/bin/ghc-bootstrap -B"$top" --show-iface "$module.hi" >> "$log" 2>&1; then
            cat "$log" >&2
            exit 1
          fi
          printf 'haskell98 %s: interface and emitted C produced\n' "$module"
        done < ../../module-order.txt
      )
    '')
    (command "ghc-haskell98-bootstrap.native-archive" ''
      (
        cd libraries/haskell98
        printf 'all: libHShaskell98.a\n\n' > haskell98-build.mk
        while IFS= read -r module; do
          printf '%s.o: %s.hc\n\t%s %s -I%s -I%s -include %s/Stg.h -c -x c $< -o $@\n\n' \
            "$module" "$module" '${final.runtime.compiler}/bin/gcc' '${cflags}' \
            '${rtsHeaders}' '${baseHeaders}' '${rtsHeaders}' >> haskell98-build.mk
        done < ../../module-order.txt
        printf 'libHShaskell98.a:' >> haskell98-build.mk
        while IFS= read -r module; do printf ' %s.o' "$module" >> haskell98-build.mk; done < ../../module-order.txt
        printf '\n\t%s rcsD $@ $^\n' '${tools.binutils}/bin/ar' >> haskell98-build.mk
        ${tools.gnumake}/bin/make -f haskell98-build.mk -j"$NIX_BUILD_CORES" all
        test -s libHShaskell98.a
      )
    '')
    (command "ghc-haskell98-bootstrap.install" ''
      install -d "$out/${final.sourceLayout.topDirectory}/libraries" \
        "$out/share/doc/ghc-haskell98-bootstrap" "$out/share/licenses/ghc-haskell98-bootstrap"
      cp -r libraries/haskell98 "$out/${final.sourceLayout.moduleDirectory}"
      cp h98-top/package.conf "$out/${final.sourceLayout.topDirectory}/package.conf"
      cp -a h98-top/libraries/base "$out/${final.sourceLayout.topDirectory}/libraries/base"
      for name in includes rts unlit ghc-usage.txt ghci-usage.txt; do
        cp -a "h98-top/$name" "$out/${final.sourceLayout.topDirectory}/$name"
      done
      cp module-order.txt source-modules.txt source-inputs.sha256 reference-inputs.sha256 \
        configured-inputs.sha256 "$out/share/doc/ghc-haskell98-bootstrap/"
      cp ${./README.md} "$out/share/doc/ghc-haskell98-bootstrap/TVP.md"
      cp bootstrap-reference/ghc622/nix/stage2.nix "$out/share/doc/ghc-haskell98-bootstrap/REFERENCE-stage2.nix"
      cp bootstrap-reference/build/mk/compile-h98.sh "$out/share/doc/ghc-haskell98-bootstrap/REFERENCE-compile-h98.sh"
      cp ghc/LICENSE "$out/share/licenses/ghc-haskell98-bootstrap/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc-haskell98-bootstrap/Andrea-Bedini-BSD-3-Clause"
    '')
    (steps.split "ghc-haskell98-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      elfKinds = [ "runtime" ];
      paths = [ "lib" ];
    })
  ];
  meta = {
    description = "Complete original GHC6.2.2 Haskell98 compatibility library for the vanilla unregisterised source bootstrap";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
