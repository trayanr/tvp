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
            "0002-slit-boxed-string-literals.patch"
            "0004-binary-portable-serialisation.patch"
            "0005-unique-portable-base62.patch"
            "0006-uniqsupply-haskell-gensym.patch"
            "0008-ctype-latin1-to-utf8.patch"
            "0009-drop-scc-annotations.patch"
            "0011-trailing-and-double-commas.patch"
            "0014-applicative-monad-instances.patch"
            "0015-space-around-composition-dot.patch"
            "0016-hide-semigroup-op.patch"
            "0017-foreign-import-syntax.patch"
            "0018-pprabsc-float-bit-casts.patch"
            "0019-simplmonad-portable-array-index.patch"
            "0020-bytecodeitbls-ptr-to-int.patch"
            "0021-panic-drop-typeable-instance.patch"
            "0023-systools-ghc-version-guard.patch"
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
            file = ./patches/reference-boot-interfaces.patch;
            reason = "Use the pinned static boot interfaces with the actual ModuleName newtype, replacing TVP's handwritten Python interface generator.";
          }
          {
            file = ./patches/host-runtime-flags.patch;
            reason = "Reject target GHC RTS controls that the MicroHs construction host cannot implement rather than accepting the reference stubs as successful operations.";
          }
          {
            file = ./patches/reference-io-provider-exports.patch;
            reason = "Reexport the declared MicroHs EOF/seek/file-size entities instead of duplicate reference helpers and stubs, preserving unambiguous IO/System.IO imports.";
          }
          {
            file = ./patches/authored-lexer-host-classes.patch;
            reason = "Port the pinned reference's Lexer P class and array-lookup adaptations to the authored Alex grammar, retaining source regeneration and the native compiler branch.";
          }
          {
            file = ./patches/microhs-binary-flush.patch;
            reason = "Preserve exact interface-file bytes with MicroHs handles by excluding the obsolete GHC hPutBuf flush workaround that appends a NUL byte.";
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
