{
  tvp,
  lib,
  base,
  src,
  version,
  ghc,
  gmp,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  compilerVersion = final.ghc.version;
  compilerTop = "${final.ghc}/${final.ghc.specification.sourceLayout.topDirectory}";
in
{
  pname = "quickcheck";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    ghc
    gmp
    ;
  inherit (tools) bash coreutils;
  sourceLayout = {
    packageDatabase = "lib/ghc-${compilerVersion}/package.conf.d";
    libraryDirectory = "lib/ghc-${compilerVersion}/QuickCheck-${final.version}";
    documentationDirectory = "share/doc/quickcheck";
    htmlDirectory = "share/doc/quickcheck/html";
    sourceManifest = "share/doc/quickcheck/source-inputs.sha256";
  };
  buildFeatures = {
    profile = "native-ghc74-cabal-library";
    inherit compilerVersion;
    integerLibrary = final.ghc.specification.buildFeatures.integerLibrary;
    base4 = true;
    base3 = false;
    base3Restriction = "Upstream's base3/pre-base3 flags choose mutually exclusive historical base APIs. This provider uses the actual GHC7.4 base4 ABI; no earlier base implementation is installed in that compiler.";
    outstandingProfiles = [
      "legacy-base3"
      "legacy-pre-base3"
    ];
    outstandingProfilesIssue = "#593";
    templateHaskell = true;
    functionGenerators = true;
    monadicProperties = true;
    shrinking = true;
    exposedModuleCount = 12;
    hiddenModuleCount = 1;
    libraryWays = [
      "v"
      "p"
      "dyn"
    ];
    ghciLibrary = true;
    haddockHTML = true;
    hoogleDatabase = true;
    hyperlinkedSource = false;
    hyperlinkedSourceRestriction = "Cabal1.14 --hyperlink-source needs native HsColour, tracked on #582. All modules, Haddock HTML/interfaces and Hoogle text remain enabled.";
  };
  installedInterface = {
    haskellPackage = "QuickCheck";
    packageId = "QuickCheck-${final.version}";
    packageDatabaseFlag = "-package-conf";
    constructionCompiler = "${final.ghc}";
  };
  environment = {
    tools = [
      final.ghc
      tools.grep
      tools.sed
      tools.findutils
    ];
    libraries = [ final.gmp ];
  };
  # The registered library and its shared objects use this exact compiler ABI.
  runtime.libraries = [
    final.ghc
    final.gmp
  ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "quickcheck.authored-inputs" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
      mkdir -p "$HOME" "$TMPDIR"
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
      test -f Setup.lhs
      test -f QuickCheck.cabal
      find Test -type f -name '*.hs' | sort > modules.list
      test "$(wc -l < modules.list)" = 13
      test -z "$(find . -type f \( -name '*.o' -o -name '*.hi' -o -name '*.a' -o -name '*.so' \) -print)"
      sha256sum Setup.lhs QuickCheck.cabal LICENSE README > source-inputs.sha256
      while IFS= read -r source; do sha256sum "$source"; done < modules.list >> source-inputs.sha256
      # Use the release's real Setup/Cabal procedure and bundled base/random/TH.
      ${final.ghc}/bin/ghc +RTS -K50M -RTS --make -rtsopts -package Cabal Setup.lhs -o Setup
    '')
    (command "quickcheck.configure-build" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp" GHCRTS=-K50M
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT LD_LIBRARY_PATH
      ./Setup configure --global \
        --with-compiler=${final.ghc}/bin/ghc --with-hc-pkg=${final.ghc}/bin/ghc-pkg \
        --with-haddock=${final.ghc}/bin/haddock \
        --prefix="$out" --libdir="$out/lib/ghc-${compilerVersion}" \
        --libsubdir="QuickCheck-${final.version}" \
        --docdir="$out/${final.sourceLayout.documentationDirectory}" \
        --htmldir="$out/${final.sourceLayout.htmlDirectory}" \
        --haddockdir="$out/${final.sourceLayout.htmlDirectory}" \
        --flags='base4 -base3 templateHaskell' \
        --enable-library-vanilla --enable-library-profiling --enable-shared --enable-library-for-ghci
      # Cabal1.14/GHC7.4 --make has no parallel module-build option. No fixed
      # worker count or reduced NIX_BUILD_CORES budget is introduced here.
      ./Setup build
      ./Setup haddock --html --hoogle
    '')
    (command "quickcheck.install-artifact" ''
      export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" GHCRTS=-K50M
      unset GHC_PACKAGE_PATH GHC_ENVIRONMENT LD_LIBRARY_PATH
      ./Setup copy
      # Generate the original Cabal registration without mutating any compiler DB.
      mkdir -p "$out/${final.sourceLayout.packageDatabase}"
      ./Setup register --gen-pkg-config="$out/${final.sourceLayout.packageDatabase}/QuickCheck-${final.version}.conf"
      install -d "$out/${final.sourceLayout.documentationDirectory}" "$out/share/licenses/quickcheck"
      cp Setup.lhs QuickCheck.cabal README modules.list source-inputs.sha256 "$out/${final.sourceLayout.documentationDirectory}/"
      cp ${./README.md} "$out/${final.sourceLayout.documentationDirectory}/TVP.md"
      cp LICENSE "$out/share/licenses/quickcheck/"
      printf '%s\n' '${final.ghc}' > "$out/${final.sourceLayout.documentationDirectory}/compiler"
      test -s "$out/${final.sourceLayout.htmlDirectory}/QuickCheck.haddock"
      test -s "$out/${final.sourceLayout.htmlDirectory}/QuickCheck.txt"
      test -s "$out/${final.sourceLayout.htmlDirectory}/Test-QuickCheck-All.html"
    '')
    (steps.split "quickcheck.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      # Only Cabal registration contains the artifact prefix. Haddock's binary
      # interface and image assets must remain outside a text transformation.
      paths = [ final.sourceLayout.packageDatabase ];
    })
    (outputs.rpaths {
      paths = [ "lib" ];
      libraries = final.runtime.libraries;
      elfKinds = [ "runtime" ];
    })
    (steps.command
      {
        cwd = ".";
        environment.tools = [
          final.ghc
          tools.coreutils
          tools.findutils
          tools.grep
          tools.patchelf
        ];
      }
      "quickcheck.runtime-registration"
      ''
        export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home"
        mkdir -p "$HOME"
        unset GHC_PACKAGE_PATH GHC_ENVIRONMENT GHCRTS LD_LIBRARY_PATH
        # GHC stores shared Haskell providers in versioned package directories.
        find '${compilerTop}' -type f -name 'libHS*.so' -printf '%h\n' | sort -u > provider-directories.txt
        test -s provider-directories.txt
        providerPaths=$(paste -sd: provider-directories.txt)
        find "$out/${final.sourceLayout.libraryDirectory}" -type f -name '*.so' -print0 | while IFS= read -r -d "" file; do
          rpath=$(${tools.patchelf}/bin/patchelf --print-rpath "$file")
          ${tools.patchelf}/bin/patchelf --set-rpath "$providerPaths''${rpath:+:$rpath}" "$file"
        done
        db="$out/${final.sourceLayout.packageDatabase}"
        ${final.ghc}/bin/ghc-pkg --no-user-package-conf --package-conf="$db" recache
        ${final.ghc}/bin/ghc-pkg --no-user-package-conf --package-conf="$db" check
        if grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out/${final.sourceLayout.packageDatabase}" "$out/${final.sourceLayout.documentationDirectory}"; then
          printf '%s\n' 'QuickCheck registration or documentation retains the internal artifact prefix.' >&2
          exit 1
        fi
      ''
    )
    (outputs.checkPaths {
      paths = [ "lib" ];
      elfKinds = [ "runtime" ];
    })
  ];
  meta = {
    description = "Native QuickCheck property testing, generators, shrinking and Template Haskell for GHC7.4";
    homepage = "https://hackage.haskell.org/package/QuickCheck";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
