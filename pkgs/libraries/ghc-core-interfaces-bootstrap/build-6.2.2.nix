{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  hostTop = "${final.ghc}/${final.ghc.specification.sourceLayout.supportDirectory}";
in
{
  pname = "ghc-core-interfaces-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    sourceBundle = "ghc-6.2.2";
    topDirectory = "lib/ghc-core-interfaces-bootstrap";
    interface = "lib/ghc-core-interfaces-bootstrap/libraries/base/GHC/Base.hi";
    emittedC = "lib/ghc-core-interfaces-bootstrap/libraries/base/GHC/Base.hc";
    inventory = "share/doc/ghc-core-interfaces-bootstrap/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "target-core-interface-construction";
    target = "x86_64-linux-lp64-unregisterised";
    compiledModules = [ "GHC.Base" ];
    sourceBootInterfaces = [ "GHC.Err" ];
    compilerInterfaces = true;
    emittedC = true;
    nativeObjects = false;
    nativeLibraries = false;
    nativeRuntime = false;
    completeBaseLibrary = false;
    externalBinaryHaskellSeed = false;
    targetFacts = "declared-host-compiler-configured-headers";
  };
  environment = {
    tools = [ final.ghc ];
    libraries = [ ];
  };
  runtime.libraries = [ final.ghc ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "bzip2";
    })
    (command "ghc-core-interfaces-bootstrap.authored-inputs" ''
      test "$(cat ghc/VERSION)" = 'The Glasgow Haskell Compiler, version 6.2.2'
      sha256sum libraries/base/GHC/Base.lhs libraries/base/GHC/Err.hi-boot \
        libraries/base/LICENSE ghc/LICENSE > source-inputs.sha256
      mkdir -p core-top/libraries/base/GHC
      cp libraries/base/GHC/Base.lhs libraries/base/GHC/Err.hi-boot core-top/libraries/base/GHC/
      ln -s ${final.ghc}/include/ghc-bootstrap core-top/includes
      for name in unlit ghc-usage.txt ghci-usage.txt ghc-asm ghc-split; do
        ln -s "${hostTop}/$name" "core-top/$name"
      done
      # This record advertises interfaces only. No native RTS/archive or linker
      # dependency is claimed before those separate construction stages exist.
      cat > core-top/package.conf <<'EOF'
      [Package {
        name = "base",
        auto = True,
        import_dirs = [ "$libdir/libraries/base" ],
        source_dirs = [ "$libdir/libraries/base" ],
        library_dirs = [],
        hs_libraries = [],
        extra_libraries = [],
        include_dirs = [ "$libdir/includes" ],
        c_includes = [],
        package_deps = [],
        extra_ghc_opts = [],
        extra_cc_opts = [],
        extra_ld_opts = []
      }]
      EOF
    '')
    (command "ghc-core-interfaces-bootstrap.compile-core" ''
      top="$PWD/core-top"
      (
        cd core-top/libraries/base
        ${final.ghc}/bin/ghc-bootstrap -B"$top" -v1 -C \
          -package-name base -fglasgow-exts -fno-implicit-prelude -cpp \
          -I"$top/includes" -O GHC/Base.lhs -o GHC/Base.hc
      )
      test -s core-top/libraries/base/GHC/Base.hi
      test -s core-top/libraries/base/GHC/Base.hc
    '')
    (command "ghc-core-interfaces-bootstrap.install" ''
      install -d "$out/lib" "$out/share/doc/ghc-core-interfaces-bootstrap" \
        "$out/share/licenses/ghc-core-interfaces-bootstrap"
      cp -a core-top "$out/${final.sourceLayout.topDirectory}"
      cp source-inputs.sha256 "$out/${final.sourceLayout.inventory}"
      cp ${./README.md} "$out/share/doc/ghc-core-interfaces-bootstrap/TVP.md"
      cp libraries/base/LICENSE "$out/share/licenses/ghc-core-interfaces-bootstrap/base-LICENSE"
      cp ghc/LICENSE "$out/share/licenses/ghc-core-interfaces-bootstrap/GHC-LICENSE"
    '')
    (steps.split "ghc-core-interfaces-bootstrap.finalize")
    (outputs.copyArtifacts { })
    (outputs.checkPaths { paths = [ "lib" ]; })
  ];
  meta = {
    description = "Genuine GHC6.2.2 target core interfaces for source compiler construction";
    homepage = "https://downloads.haskell.org/~ghc/6.2.2/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
