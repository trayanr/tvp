{ tvp, ... }:
let
  pname = "hsc2hs";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-0.65.nix;
        patches = [
          {
            file = ./patches/0001-microhs-0.65.patch;
            reason = "Use actual modern base/process/class interfaces and declared compiler metadata for the complete historical generator without Haskell98 shims or a fabricated GHC version.";
          }
          {
            file = ./patches/0002-inline-0.65.patch;
            reason = "Preserve the generator's GNU extern-inline header and separate C definition contract when the selected compiler defaults to ISO C inline semantics.";
          }
          {
            file = ./patches/0003-utf8-0.65.patch;
            reason = "Serialize the MicroHs profile's decoded Unicode source as UTF-8 octets in generated C string literals, preserving non-ASCII Haskell source through the generated program instead of emitting truncated historical bytes.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build historical hsc2hs through the source-built MicroHs 0.17 compiler and its actual HsFFI header and repaired process-status interfaces before native GHC is available.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the historical source with declared source-built cpphs1.20.9 and the actual MicroHs compiler selection.";
          } tvp.packages.cpphs_1_20_9;
        };
      };
      releases."0.65" = "a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    # This version is bundled with GHC, not published as a Hackage archive.
    source = tvp.lib.sources.archive {
      url =
        version:
        if version == "0.65" then
          "https://downloads.haskell.org/~ghc/6.2.2/ghc-6.2.2-src.tar.bz2"
        else
          "https://hackage.haskell.org/package/hsc2hs-${version}/hsc2hs-${version}.tar.gz";
      discovery = {
        type = "json-index";
        url = "https://hackage.haskell.org/package/hsc2hs.json";
        selector = "keys[]";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
        scope = "All standalone Hackage releases; the historical 0.65 tool is supplied by GHC 6.2.2 and is outside this listing.";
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
