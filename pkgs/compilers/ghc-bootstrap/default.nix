{ tvp, ... }:
let
  pname = "ghc-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-6.2.2.nix;
        opts = {
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceHash = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
          referencePatches = [
            "0001-unlit-trailing-space.patch"
            "0008-ctype-latin1-to-utf8.patch"
            "0011-trailing-and-double-commas.patch"
            "0014-applicative-monad-instances.patch"
            "0015-space-around-composition-dot.patch"
            "0016-hide-semigroup-op.patch"
            "0017-foreign-import-syntax.patch"
            "0020-bytecodeitbls-ptr-to-int.patch"
            "0025-srcloc-strict-fields.patch"
            "0026-runtime-wraps-and-driver-exit.patch"
          ];
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
        };
        patches = [
          {
            file = ./patches/tvp-target-configuration.patch;
            reason = "Keep the original configure and measured target probes while admitting the declared MicroHs host explicitly, without a fabricated GHC identity or intermediate-C bootstrap claim.";
          }
          {
            file = ./patches/tvp-reference-provider-integration.patch;
            reason = "Integrate real TVP byte-array, string, filesystem, binary and exception providers directly after the selected reference patches, avoiding superseded partial-provider transformations while preserving native branches and existing assertions.";
          }
          {
            file = ./patches/reference-boot-interfaces.patch;
            reason = "Use the pinned static boot interfaces with the actual ModuleName newtype, replacing TVP's handwritten Python interface generator.";
          }
          {
            file = ./patches/reference-io-providers.patch;
            reason = "Use upstream Haskell98 source facades over real TVP IO/time/process providers instead of rewriting compiler imports; preserve seeking, EOF, typed errors and historical cleanup types.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Host the real GHC compiler with qualified source-built MicroHs 0.17, without an external Haskell compiler executable or generated compiler C seed.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the source-built cpphs host frontend already qualified with MicroHs 0.17 and the authored GHC grammars.";
          } tvp.packages.cpphs_1_20_9;
          array = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the complete qualified MicroHs array source SDK, including IOUArray and ST arrays, before native GHC libraries exist.";
          } tvp.packages.array-mhs_0_5_8_1;
          containers = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Keep FastString interning and compiler graph structures on the qualified MicroHs containers source SDK.";
          } tvp.packages.containers-bootstrap_0_8_1;
          directory = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the complete source-hosted Directory module from the same GHC bundle and its checked native filesystem ABI.";
          } tvp.packages.ghc-directory-bootstrap_6_2_2;
          oldTime = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Share the exact source ClockTime type and native time provider selected by the qualified GHC Directory SDK.";
          } tvp.packages.old-time-bootstrap_1_1_1_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Share the qualified TimeLocale source provider used by the declared old-time SDK, avoiding mismatched module identities.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Generate original GHC6.2.2 monadic grammars with portable Happy tables through the qualified 1.19 series.";
          } tvp.packages.happy_1_19_5;
          alex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the original Lexer.x with the qualified Alex 2.1 custom-input and user-state contract.";
          } tvp.packages.alex_2_1_0;
          genprimopcode = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate GHC6.2.2 primitive declarations and metadata with the generator from that exact verified source era.";
          } tvp.packages.genprimopcode_6_2_2;
        };
      };
      # The construction compiler uses its verified official GHC source bundle.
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
        scope = "Stable GHC source-bundle versions, retaining pre-5 legacy numbering and excluding modern odd-minor development lines, date-stamped snapshots and labelled prereleases; component presence and build layout require qualification for each bundle.";
      };
    };
    tests = import ./tests/default.nix;
    testDeps.coreInterfaces = tvp.lib.packages.withConstraint {
      category = "construction";
      reason = "GHC6.2.2 unconditionally loads target GHC.Base declarations even with implicit Prelude imports disabled. Qualify the hosted frontend against the actual source-built core interface, without adding a target-library cycle to compiler production.";
    } tvp.packages.ghc-core-interfaces-bootstrap_6_2_2;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
