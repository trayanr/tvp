# Adapted from Andrea Bedini's ghc622/nix/rts.nix at the pinned reference
# revision below; bootstrap/haskell/COPYING.ghc-bootstrap retains BSD-3-Clause.
{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  genapply,
  gmp,
  referenceSource,
  referenceRevision,
  referenceHash,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  cflags = "-std=gnu89 -O -fwrapv -fno-strict-aliasing -fno-pie -DNO_REGS -DUSE_MINIINTERPRETER -DCOMPILING_RTS -D__GLASGOW_HASKELL__=622 -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types -Ighc/includes -Ighc/rts -Ighc/rts/parallel";
in
{
  pname = "ghc-rts-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    genapply
    gmp
    referenceSource
    referenceRevision
    referenceHash
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    archive = "lib/libHSrts.a";
    headerDirectory = "include/ghc-rts-bootstrap";
    generatedSource = "share/ghc-rts-bootstrap/AutoApply.hc";
    objectInventory = "share/ghc-rts-bootstrap/objects.list";
    sourceInventory = "share/doc/ghc-rts-bootstrap/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "vanilla-unregisterised-construction";
    target = "x86_64-linux-lp64";
    bootstrapProcedure = "andreabedini/ghc-bootstrap:ghc622/rts";
    sourceObjects = 78;
    generatedApplyCode = true;
    nativeRuntimeArchive = true;
    noRegs = true;
    miniInterpreter = true;
    heapWindowGiB = 64;
    wrappingArithmetic = true;
    gmpCompatibility = "6.1.2-pre-lazy-zero-limbs";
    completeBaseLibrary = false;
    nativeGhcFixedPoint = false;
    ghci = false;
    templateHaskell = false;
    nativeCodeGenerator = false;
    profilingWay = false;
    threadedWay = false;
    debugWay = false;
    tickyWay = false;
    pvmParallelWay = false;
    gtkFrontPanel = false;
    externalBinaryHaskellSeed = false;
  };
  environment = {
    tools = [
      final.genapply
      tools.gnumake
      tools.gnutar
      tools.gzip
      tools.binutils
      tools.patch
      tools.grep
      tools.findutils
    ];
    libraries = [ final.gmp ];
  };
  runtime = {
    compiler = tools.gcc;
    libraries = [ final.gmp ];
  };
  tvp.referenceSource = {
    inherit (final) referenceRevision referenceHash;
    author = "Andrea Bedini";
    role = "GHC6.2.2 native runtime procedure and three compatibility patches";
    importsNixpkgs = false;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-rts-bootstrap.authored-inputs" ''
      test "$(cat ghc/VERSION)" = 'The Glasgow Haskell Compiler, version 6.2.2'
      find ghc/rts ghc/includes -type f -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      mkdir bootstrap-reference
      tar -xzf ${final.referenceSource} --strip-components=1 -C bootstrap-reference
      sha256sum bootstrap-reference/ghc622/nix/rts.nix bootstrap-reference/ghc622/rts/patches/*.patch \
        bootstrap-reference/LICENSE > reference-inputs.sha256
      # Use the original configured target facts, not a second fabricated config.
      cp -r ${final.ghc}/include/ghc-bootstrap/. ghc/includes/
      chmod -R u+w ghc/includes
      sha256sum ghc/includes/config.h ghc/includes/DerivedConstants.h ghc/includes/NativeDefs.h \
        ghc/includes/gmp.h > host-configured-inputs.sha256
      # Stg.h includes gmp.h by quote. Replace the bundle's historical copy with
      # the actual declared ABI provider used to compile and link this runtime.
      cp ${final.gmp}/include/gmp.h ghc/includes/gmp.h
      sha256sum ghc/includes/config.h ghc/includes/DerivedConstants.h ghc/includes/NativeDefs.h \
        ghc/includes/gmp.h > configured-inputs.sha256
      rm -f ghc/rts/AutoApply.hc
    '')
    (command "ghc-rts-bootstrap.reference-patches" ''
      for patch in bootstrap-reference/ghc622/rts/patches/*.patch; do
        if ! ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < "$patch" > patch.log 2>&1; then
          cat patch.log >&2
          exit 1
        fi
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then
          printf '%s\n' "Inexact runtime patch: $patch" >&2
          exit 1
        fi
      done
    '')
    (command "ghc-rts-bootstrap.fresh-apply-code" ''
      ${final.genapply}/bin/genapply > AutoApply.hc
      test -s AutoApply.hc
      sha256sum AutoApply.hc > generated-inputs.sha256
    '')
    (command "ghc-rts-bootstrap.compile-runtime" ''
      mkdir obj
      printf 'all: libHSrts.a\n\n' > rts-build.mk
      : > objects.list
      for source in ghc/rts/*.c ghc/rts/hooks/*.c ghc/rts/parallel/*.c; do
        name=''${source##*/}; name=''${name%.c}
        case "$name" in RtsDllMain|SysMan|Vis*) continue ;; esac
        object="obj/$name.o"
        printf '%s\n' "$name.o" >> objects.list
        printf '%s: %s\n\t%s %s -c %s -o %s\n\n' \
          "$object" "$source" '${final.runtime.compiler}/bin/gcc' '${cflags}' "$source" "$object" >> rts-build.mk
      done
      for source in ghc/rts/*.hc ghc/rts/parallel/*.hc AutoApply.hc; do
        name=''${source##*/}; name=''${name%.hc}
        object="obj/$name.o"
        printf '%s\n' "$name.o" >> objects.list
        printf '%s: %s\n\t%s %s -c -x c -include ghc/includes/Stg.h %s -o %s\n\n' \
          "$object" "$source" '${final.runtime.compiler}/bin/gcc' '${cflags}' "$source" "$object" >> rts-build.mk
      done
      sort -o objects.list objects.list
      test "$(wc -l < objects.list)" = 78
      test "$(sort -u objects.list | wc -l)" = 78
      printf 'libHSrts.a:' >> rts-build.mk
      while IFS= read -r object; do printf ' obj/%s' "$object" >> rts-build.mk; done < objects.list
      printf '\n\t%s rcsD $@ $^\n' '${tools.binutils}/bin/ar' >> rts-build.mk
      ${tools.gnumake}/bin/make -f rts-build.mk -j"$NIX_BUILD_CORES" all
      test -s libHSrts.a
    '')
    (command "ghc-rts-bootstrap.install" ''
      install -Dm644 libHSrts.a "$out/${final.sourceLayout.archive}"
      install -d "$out/${final.sourceLayout.headerDirectory}" "$out/share/ghc-rts-bootstrap" \
        "$out/share/doc/ghc-rts-bootstrap/source" "$out/share/licenses/ghc-rts-bootstrap"
      cp -r ghc/includes/. "$out/${final.sourceLayout.headerDirectory}/"
      cp AutoApply.hc objects.list "$out/share/ghc-rts-bootstrap/"
      cp source-inputs.sha256 reference-inputs.sha256 host-configured-inputs.sha256 configured-inputs.sha256 generated-inputs.sha256 \
        rts-build.mk "$out/share/doc/ghc-rts-bootstrap/"
      cp -r ghc/rts "$out/share/doc/ghc-rts-bootstrap/source/"
      cp ${./README.md} "$out/share/doc/ghc-rts-bootstrap/TVP.md"
      cp bootstrap-reference/ghc622/nix/rts.nix "$out/share/doc/ghc-rts-bootstrap/REFERENCE-rts.nix"
      cp -r bootstrap-reference/ghc622/rts/patches "$out/share/doc/ghc-rts-bootstrap/reference-patches"
      cp ghc/LICENSE "$out/share/licenses/ghc-rts-bootstrap/GHC-LICENSE"
      cp bootstrap-reference/LICENSE "$out/share/licenses/ghc-rts-bootstrap/Andrea-Bedini-BSD-3-Clause"
    '')
    (steps.split "ghc-rts-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths {
      paths = [
        "lib"
        "include"
        "share/ghc-rts-bootstrap"
      ];
    })
  ];
  meta = {
    description = "Source-built GHC6.2.2 vanilla unregisterised native runtime construction archive";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
