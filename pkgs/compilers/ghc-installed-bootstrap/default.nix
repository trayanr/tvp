{ tvp, ... }:
let
  pname = "ghc-installed-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-6.2.2.nix;
        opts = {
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceHash = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
        };
        deps = {
          ghc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Run the original GHC6.2.2 build system with the qualified native compiler, real native ghc-pkg and bundled Parsec boot interface.";
          } tvp.packages.ghc-boot-bootstrap_6_2_2;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC6.2.2 Integer garbage collection requires GMP6.1.2's pre-lazy-zero limb ownership.";
          } tvp.packages.gmp_6_1_2;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Freshly generate every authored grammar using qualified Happy1.19.5 and the GHC6.2.2 target adaptation.";
          } tvp.packages.happy_1_19_5;
          alex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the authored original packed GHC Lexer.x with its qualified Alex2.1 custom-input interface.";
          } tvp.packages.alex_2_1_0;
          readline = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Build the original Haskell Readline binding against its contemporary, declared Readline4.3 C API rather than discovering a host library.";
          } tvp.packages.readline_4_3;
          terminals = tvp.packages.readline_4_3.tvp.declaredDependencies.ncurses;
        };
      };
      releases."6.2.2" = "a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://downloads.haskell.org/~ghc/${version}/ghc-${version}-src.tar.bz2";
      discovery = {
        type = "directory-index";
        url = "https://downloads.haskell.org/~ghc/";
        pattern = ''href="[0-9]+\.[0-9]+(\.[0-9]+)*/"'';
        normalise =
          raw:
          let
            match = builtins.match ''href="([0-9]+\.[0-9]+(\.[0-9]+)*)/"'' raw;
          in
          if match == null then null else builtins.head match;
        include =
          version:
          builtins.match "[0-9]+\\.[0-9]+(\\.[0-9]{1,7})?" version != null
          && (
            builtins.compareVersions version "5" < 0
            || builtins.match "[0-9]+\\.[0-9]*[02468](\\.[0-9]{1,7})?" version != null
          );
        scope = "Stable official GHC source-bundle releases; each original configure/build/install procedure and bootstrap/compiler ABI requires qualification.";
      };
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
